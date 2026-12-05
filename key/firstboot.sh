#!/bin/sh
# Runs once, as root, at the first start of the installed Mojave (LaunchDaemon org.y13.firstboot).
# Log: /Library/Y13/firstboot.log
L=/Library/Y13/firstboot.log
exec >> "$L" 2>&1
echo "=== $(date)"
# Sleep does not wake on the Y13 yet: no hibernation, no standby.
pmset -a hibernatemode 0 standby 0 autopoweroff 0; rm -f /private/var/vm/sleepimage
# dyld shared cache, if the installer could not build it from Recovery.
if [ ! -f /private/var/db/dyld/dyld_shared_cache_x86_64 ]; then update_dyld_shared_cache -force; echo "dyld cache: $?"; fi
# Leftovers of the installation.
rm -rf "/macOS Install Data" /.y13
# Done: remove ourselves.
launchctl unload /Library/LaunchDaemons/org.y13.firstboot.plist 2>/dev/null
rm -f /Library/LaunchDaemons/org.y13.firstboot.plist
echo "first boot done"
