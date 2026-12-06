#!/bin/sh
# Y13 function keys, run at every login (LaunchAgent org.y13.fkeys).
#   F3/F4 brightness  F5/F6 volume  F7 mute  F8 Mission Control  F9 show desktop
#   F1 F2 F10 F11 F12 are moved to F21..F24 and Execute so apps ignore them; y13-fkeyd runs their commands.
hidutil property --set '{"UserKeyMapping":[
{"HIDKeyboardModifierMappingSrc":0x70000003C,"HIDKeyboardModifierMappingDst":0xC00000070},
{"HIDKeyboardModifierMappingSrc":0x70000003D,"HIDKeyboardModifierMappingDst":0xC0000006F},
{"HIDKeyboardModifierMappingSrc":0x70000003E,"HIDKeyboardModifierMappingDst":0xC000000EA},
{"HIDKeyboardModifierMappingSrc":0x70000003F,"HIDKeyboardModifierMappingDst":0xC000000E9},
{"HIDKeyboardModifierMappingSrc":0x700000040,"HIDKeyboardModifierMappingDst":0xC000000E2},
{"HIDKeyboardModifierMappingSrc":0x700000042,"HIDKeyboardModifierMappingDst":0x700000044},
{"HIDKeyboardModifierMappingSrc":0x70000003A,"HIDKeyboardModifierMappingDst":0x700000070},
{"HIDKeyboardModifierMappingSrc":0x70000003B,"HIDKeyboardModifierMappingDst":0x700000071},
{"HIDKeyboardModifierMappingSrc":0x700000043,"HIDKeyboardModifierMappingDst":0x700000072},
{"HIDKeyboardModifierMappingSrc":0x700000044,"HIDKeyboardModifierMappingDst":0x700000073},
{"HIDKeyboardModifierMappingSrc":0x700000045,"HIDKeyboardModifierMappingDst":0x700000074}]}' >/dev/null
# Mission Control on F8 (key code 100), once per user.
M="$HOME/Library/Preferences/.y13-mission-control"
if [ ! -e "$M" ]; then
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 32 \
    '<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>65535</integer><integer>100</integer><integer>0</integer></array><key>type</key><string>standard</string></dict></dict>' \
    && /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u >/dev/null 2>&1 && touch "$M"
fi
exit 0
