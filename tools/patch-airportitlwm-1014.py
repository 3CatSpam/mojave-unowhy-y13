#!/usr/bin/env python3
"""AirportItlwm (build Mojave, 2.3.0) sous macOS 10.14.0 : le kext importe IO80211Controller::terminate(unsigned),
que l'IO80211Family de 10.14.0 (1200.12.2) n'exporte pas -> échec du lien, le kext ne se charge pas.
Dans 10.14.0, ni IO80211Controller ni IOEthernetController / IONetworkController ne redéfinissent terminate : l'appel
super::terminate aboutit à IOService::terminate. On renomme l'import dans la table des chaînes (nom plus court + NUL).
Usage : patch-airportitlwm-1014.py <AirportItlwm binaire entrée> <sortie>"""
import struct, sys
src, dst = sys.argv[1:3]
d = bytearray(open(src, 'rb').read())
OLD, NEW = b'__ZN17IO80211Controller9terminateEj\0', b'__ZN9IOService9terminateEj\0'
assert struct.unpack_from('<I', d, 0)[0] == 0xfeedfacf, 'Mach-O 64 bits attendu'
ncmds = struct.unpack_from('<I', d, 16)[0]; off = 32; symtab = None
for _ in range(ncmds):
    cmd, size = struct.unpack_from('<II', d, off)
    if cmd == 2: symtab = struct.unpack_from('<IIII', d, off + 8)   # symoff nsyms stroff strsize
    off += size
symoff, nsyms, stroff, strsize = symtab
strtab = bytes(d[stroff:stroff + strsize])
assert strtab.count(OLD) == 1, 'nom introuvable ou en double'
s = stroff + strtab.find(OLD)
# Aucun autre symbole ne doit pointer au milieu de cette chaîne (partage de suffixe).
users = []
for i in range(nsyms):
    strx = struct.unpack_from('<I', d, symoff + 16 * i)[0]
    if s <= stroff + strx < s + len(OLD): users.append(stroff + strx - s)
assert users == [0], f'chaîne partagée : {users}'
d[s:s + len(OLD)] = NEW + b'\0' * (len(OLD) - len(NEW))
open(dst, 'wb').write(d)
print('ok :', OLD[:-1].decode(), '->', NEW[:-1].decode())
