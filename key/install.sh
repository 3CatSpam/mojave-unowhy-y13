#!/bin/sh
# Mojave installer for the Unowhy Y13, run from the Recovery on the USB key:
#     sh /Volumes/Y13MOJAVE/install/install.sh
# Recovery has no tee, open, shasum or dirname: plain sh and the tools below only.
# Log: install/install.log on the key.
#
# What it does, in order (it stops at the first error and says why):
#   1. checks the key, the installer image and the target disk
#   2. erases the target (whole disk for single boot, the MOJAVE partition for dual boot)
#   3. extracts Core.pkg (the whole system) onto it
#   4. puts back the Core receipt, builds the kext and dyld caches, updates Preboot
#   5. copies OpenCore to the internal EFI partition, sets the startup disk
#   6. installs the first-boot script, cleans up
#
# STATUS: draft. Steps 3 and 4 are the ones used to install the author's Y13 (by hand, in separate
# scripts); this file has not yet been run end to end on a blank disk.

K=/Volumes/Y13MOJAVE
I=$K/install
T=/Volumes/Mojave
E=/Volumes/y13esd
LOG=$I/install.log
MODE=$(cat "$I/mode" 2>/dev/null)      # single or dual, written by make_key.sh
say() { echo "$@"; echo "$@" >> "$LOG"; sync; }
die() { say "ERROR: $*"; say "Nothing after this step was done. Send install/install.log with your report."; exit 1; }
: > "$LOG"

# The 10.14.0 installer certificates expired: the clock must be set back, or package checks fail.
date 0701150019 >/dev/null
pmset -a sleep 0 displaysleep 0 disksleep 0 >/dev/null 2>&1
say "=== Y13 Mojave installer, mode: ${MODE:-unknown} ==="

# ---- 1. checks ---------------------------------------------------------------------------------
[ "$MODE" = single ] || [ "$MODE" = dual ] || die "install/mode is missing on the key (run make_key.sh again)"
[ -d "$K/EFI/OC" ] || die "no EFI/OC on the key"
ls "$I"/InstallESD.part_* >/dev/null 2>&1 || die "no InstallESD parts in install/"
WANT=$(cat "$I/InstallESD.size" 2>/dev/null)
[ -n "$WANT" ] || die "install/InstallESD.size missing"

# internal disk: the only non-removable, internal, physical disk
DISK=""
for d in $(diskutil list internal physical | awk '/^\/dev\/disk/{print $1}'); do
  diskutil info "$d" | grep -q "Removable Media: *Fixed" && DISK=$d && break
done
[ -n "$DISK" ] || die "no internal disk found"
say "internal disk: $DISK ($(diskutil info "$DISK" | awk -F': *' '/Disk Size/{print $2}' | cut -d'(' -f1))"

# ---- 2. target ---------------------------------------------------------------------------------
if [ "$MODE" = single ]; then
  say ""
  say "SINGLE BOOT: everything on $DISK will be erased (Windows, files, everything)."
  printf "Type ERASE to continue: "; read A
  [ "$A" = ERASE ] || die "cancelled, nothing was changed"
  diskutil eraseDisk APFS Mojave GPT "$DISK" >> "$LOG" 2>&1 || die "eraseDisk failed"
else
  P=$(diskutil list "$DISK" | awk '/ MOJAVE /{print $NF}' | head -1)
  [ -n "$P" ] || die "dual boot: no partition named MOJAVE on $DISK (create it from Windows first, see README)"
  say ""
  say "DUAL BOOT: the partition MOJAVE ($P) will be erased. Windows is not touched."
  printf "Type ERASE to continue: "; read A
  [ "$A" = ERASE ] || die "cancelled, nothing was changed"
  diskutil eraseVolume APFS Mojave "$P" >> "$LOG" 2>&1 || die "eraseVolume failed (the partition must be at least 30 GB)"
fi
[ -d "$T" ] || die "volume Mojave did not mount"

# ---- 3. system ---------------------------------------------------------------------------------
W=$T/.y13
mkdir -p "$W" || die "cannot write to $T"
say "[1/5] copying the installer image from the key (about 10 minutes)"
for F in "$I"/InstallESD.part_*; do cat "$F" >> "$W/InstallESD.dmg" || die "copy of $F failed"; done
[ "$(stat -f %z "$W/InstallESD.dmg")" = "$WANT" ] || die "InstallESD.dmg has the wrong size (key damaged?)"
hdiutil attach "$W/InstallESD.dmg" -nobrowse -noverify -mountpoint "$E" >> "$LOG" 2>&1 || die "cannot mount InstallESD.dmg"
[ -f "$E/Packages/Core.pkg" ] || die "no Core.pkg in InstallESD.dmg"

say "[2/5] extracting the system (30 to 60 minutes). The used space should grow:"
pkgutil --expand-full "$E/Packages/Core.pkg" "$W/core" >> "$LOG" 2>&1 &
PID=$!
while kill -0 $PID 2>/dev/null; do say "   $(date +%H:%M)  used: $(df -h "$T" | tail -1 | awk '{print $3}')"; sleep 60; done
wait $PID
[ -d "$W/core/Payload/System/Library/CoreServices" ] || die "Core.pkg extraction incomplete"
cd "$W/core/Payload" || die "no Payload"
for F in $(ls -A); do
  if [ -e "$T/$F" ] || [ -L "$T/$F" ]; then ditto "$F" "$T/$F" >> "$LOG" 2>&1 || die "merge of $F failed"
  else mv "$F" "$T/$F" || die "move of $F failed"; fi
done
cd /
[ -f "$T/System/Library/CoreServices/SystemVersion.plist" ] || die "no SystemVersion.plist after extraction"

# update_dyld_shared_cache reads its library list from the package receipts; pkgutil --expand-full never writes them.
mkdir -p "$T/System/Library/Receipts"
( cd "$W" && xar -xf "$E/Packages/Core.pkg" Bom ) && cp "$W/Bom" "$T/System/Library/Receipts/com.apple.pkg.Core.bom" \
  || die "cannot restore the Core receipt"
# A leftover hard-link folder with flags set makes rootless_apply fail on first boot (Apple services then refuse to start).
chflags -R 0 "$T/.HFS+ Private Directory Data"* 2>/dev/null

# ---- 4. caches ---------------------------------------------------------------------------------
say "[3/5] caches (15 to 25 minutes)"
kextcache -i "$T" >> "$LOG" 2>&1; say "   kextcache: $?"
update_dyld_shared_cache -root "$T" -force >> "$LOG" 2>&1; say "   dyld cache: $?"
ls "$T/private/var/db/dyld/dyld_shared_cache_x86_64" >/dev/null 2>&1 \
  || say "   WARNING: no dyld shared cache yet; the first-boot script will build it (slower first boot)"
diskutil apfs updatePreboot "$T" >> "$LOG" 2>&1; say "   Preboot: $?"

# ---- 5. boot -----------------------------------------------------------------------------------
say "[4/5] OpenCore on the internal disk"
ESP=$(diskutil list "$DISK" | awk '/EFI EFI/{print $NF}' | head -1)
[ -n "$ESP" ] || die "no EFI partition on $DISK"
diskutil mount "$ESP" >> "$LOG" 2>&1
M=$(diskutil info "$ESP" | awk -F': *' '/Mount Point/{print $2}')
[ -d "$M" ] || die "EFI partition did not mount"
if [ "$MODE" = dual ] && [ -d "$M/EFI/Microsoft" ]; then say "   Windows boot files kept"; fi
rm -rf "$M/EFI/OC" "$M/EFI/BOOT.y13"
[ -d "$M/EFI/BOOT" ] && mv "$M/EFI/BOOT" "$M/EFI/BOOT.y13"      # previous fallback loader, kept
mkdir -p "$M/EFI/BOOT" && cp -R "$K/EFI/OC" "$M/EFI/OC" && cp "$K/EFI/BOOT/BOOTx64.efi" "$M/EFI/BOOT/" \
  && cp "$I/config-internal.plist" "$M/EFI/OC/config.plist" || die "copy of OpenCore failed"
find "$M/EFI" -name '._*' -delete
diskutil unmount "$ESP" >/dev/null 2>&1
bless --folder "$T/System/Library/CoreServices" --setBoot >> "$LOG" 2>&1; say "   startup disk: $?"
nvram -d install-product-url 2>/dev/null; nvram -d previous-system-uuid 2>/dev/null

# ---- 6. first boot -----------------------------------------------------------------------------
say "[5/5] first-boot setup and clean-up"
mkdir -p "$T/Library/Y13" && cp "$I/firstboot.sh" "$T/Library/Y13/firstboot.sh" \
  && cp "$I/org.y13.firstboot.plist" "$T/Library/LaunchDaemons/" || die "cannot install the first-boot script"
chmod 755 "$T/Library/Y13/firstboot.sh"; chown root:wheel "$T/Library/Y13/firstboot.sh" "$T/Library/LaunchDaemons/org.y13.firstboot.plist"
chmod 644 "$T/Library/LaunchDaemons/org.y13.firstboot.plist"
hdiutil detach "$E" >/dev/null 2>&1
rm -rf "$W"

say ""
say "Done. Remove the USB key and restart: the Mac setup assistant starts on its own."
say "The first start takes a few extra minutes (first-boot setup)."
