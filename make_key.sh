#!/bin/bash
# Builds the Unowhy Y13 Mojave install key on a Mac.
#     sudo bash make_key.sh ["/path/to/Install macOS Mojave.app"]
# You need: a USB key of 8 GB or more (it gets erased) and your own copy of "Install macOS Mojave.app".
set -euo pipefail
cd "$(dirname "$0")"
REPO=$(pwd)
APP="${1:-/Applications/Install macOS Mojave.app}"
SS="$APP/Contents/SharedSupport"
VOL=Y13MOJAVE

[ "$(id -u)" = 0 ] || { echo "Run it with sudo: sudo bash make_key.sh"; exit 1; }
[ -f "$SS/InstallESD.dmg" ] && [ -f "$SS/BaseSystem.dmg" ] || { echo "No complete Mojave installer at: $APP"; exit 1; }
[ -d EFI/OC ] || { echo "EFI/OC missing in this folder"; exit 1; }
[ -x tools/macserial ] || { echo "tools/macserial missing (see README)"; exit 1; }

# Installer version: the drivers are patched for 10.14.0 (build 18A391) only.
M=$(mktemp -d); hdiutil attach "$SS/BaseSystem.dmg" -nobrowse -readonly -mountpoint "$M" >/dev/null
BUILD=$(/usr/libexec/PlistBuddy -c "Print :ProductBuildVersion" "$M/System/Library/CoreServices/SystemVersion.plist")
hdiutil detach "$M" >/dev/null; rmdir "$M"
if [ "$BUILD" != 18A391 ]; then
  echo "This installer is build $BUILD. Only 10.14.0 (18A391) works: the graphics patches are made for it."; exit 1
fi

echo; echo "Single boot: macOS only, the whole internal disk is erased, the Y13 starts straight into macOS."
echo "Dual boot: macOS next to Windows, on a partition named MOJAVE you create first (see README), with a boot menu."
read -rp "single or dual? " MODE
[ "$MODE" = single ] || [ "$MODE" = dual ] || { echo "Type single or dual."; exit 1; }

echo; echo "External disks:"; diskutil list external physical | grep -E '^/dev/disk|^ +0:'
read -rp "USB key to ERASE (for example disk4): " DISK
[[ "$DISK" =~ ^disk[0-9]+$ ]] || { echo "Not a disk name."; exit 1; }
diskutil info "$DISK" | grep -qE "Device Location: *External|Removable Media: *Removable" || { echo "$DISK is not external, refusing."; exit 1; }
SIZE=$(diskutil info "$DISK" | awk -F'[(]' '/Disk Size/{print $2}' | awk '{print $1}')
[ "${SIZE:-0}" -ge 7200000000 ] || { echo "The key must be 8 GB or more."; exit 1; }
diskutil info "$DISK" | grep -E "Media Name|Disk Size"
read -rp "Everything on $DISK will be erased. Type ERASE: " A; [ "$A" = ERASE ] || exit 1

echo "[1/4] Erasing the key (FAT32)"
diskutil eraseDisk MS-DOS "$VOL" MBR "$DISK" >/dev/null
K=/Volumes/$VOL; [ -d "$K" ] || { echo "Key did not mount as $K"; exit 1; }

echo "[2/4] OpenCore and configs"
cp -R EFI "$K/EFI"
mkdir -p "$K/install"
python3 -I tools/make-config.py "$MODE" "$K/EFI/OC/config.plist" "$K/install/config-internal.plist"
echo "$MODE" > "$K/install/mode"
cp key/install.sh key/firstboot.sh key/org.y13.firstboot.plist "$K/install/"
cp -R key/fkeys "$K/install/fkeys"
cp -R key/audio "$K/install/audio"

echo "[3/4] Recovery (BaseSystem)"
mkdir -p "$K/com.apple.recovery.boot"
cp "$SS/BaseSystem.dmg" "$SS/BaseSystem.chunklist" "$K/com.apple.recovery.boot/"

echo "[4/4] Installer image, in 1.5 GB parts (FAT32 truncates files over 2 GB) - about 10 minutes"
stat -f %z "$SS/InstallESD.dmg" > "$K/install/InstallESD.size"
split -b 1500m "$SS/InstallESD.dmg" "$K/install/InstallESD.part_"
find "$K" -name '._*' -delete; sync
diskutil eject "$DISK" >/dev/null
echo; echo "Key ready. Next: README, step 3."
