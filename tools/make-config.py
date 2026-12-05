#!/usr/bin/env python3
"""Builds the two OpenCore configs from config/config-template.plist, with a new SMBIOS identity.

    python3 tools/make-config.py <single|dual> <key config out> <internal config out>

- The SMBIOS serial and board serial come from OpenCore's macserial (tools/macserial, macserial.linux or
  macserial.exe, from the OpenCore release, Utilities/macserial), so every install gets its own. The UUID and ROM are random.
- Key config: the picker is always shown (you pick the Recovery to install).
- Internal config, single boot: no picker, straight to the Apple logo (hold Option at power-on to see it).
- Internal config, dual boot: picker shown for 5 seconds, macOS by default.
"""
import os, plistlib, subprocess, sys, uuid

HERE = os.path.dirname(os.path.abspath(__file__))
mode, key_out, int_out = sys.argv[1:4]
assert mode in ('single', 'dual'), 'mode must be single or dual'
tpl = plistlib.load(open(os.path.join(HERE, '..', 'config', 'config-template.plist'), 'rb'))
model = tpl['PlatformInfo']['Generic']['SystemProductName']

name = {'win32': 'macserial.exe', 'linux': 'macserial.linux'}.get(sys.platform, 'macserial')
ms = os.path.join(HERE, name)
if not os.path.isfile(ms):
    sys.exit(f'tools/{name} missing: copy it from the OpenCore release, Utilities/macserial (see README)')
line = subprocess.run([ms, '-m', model, '-g', '-n', '1'], capture_output=True, text=True, check=True).stdout.strip()
serial, mlb = [s.strip() for s in line.split('|')]
rom = bytearray(os.urandom(6)); rom[0] = (rom[0] & 0xFC) | 0x02          # locally administered, unicast

def make(picker, timeout, hide_aux):
    p = plistlib.loads(plistlib.dumps(tpl))
    g = p['PlatformInfo']['Generic']
    g.update(SystemSerialNumber=serial, MLB=mlb, SystemUUID=str(uuid.uuid4()).upper(), ROM=bytes(rom))
    b = p['Misc']['Boot']
    b.update(ShowPicker=picker, Timeout=timeout, HideAuxiliary=hide_aux)
    return p

key = make(True, 0, False)                     # Recovery entries visible
internal = make(mode == 'dual', 5, True)
# PC firmware (AMI) only starts what is in its own boot list: without this the Y13 opens the BIOS setup
# when the key is removed. OpenCore adds GLKBoot (EFI/BOOT/BOOTx64.efi) as the first boot entry and keeps it there.
internal['Misc']['Boot'].update(LauncherOption='Full', LauncherPath='\\EFI\\BOOT\\BOOTx64.efi')
plistlib.dump(key, open(key_out, 'wb'), sort_keys=False)
plistlib.dump(internal, open(int_out, 'wb'), sort_keys=False)
print(f'configs written ({model}, {mode} boot)')
