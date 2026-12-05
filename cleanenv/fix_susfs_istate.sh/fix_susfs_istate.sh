#!/bin/sh
set -eu

KDIR="${1:-.}"
echo "=== fix_kernel v3: $KDIR"

python3 - "$KDIR" <<'PY'
import sys, os, io, re

kdir = sys.argv[1]

def read(p):
    with io.open(p, 'r', encoding='utf-8', errors='surrogateescape') as f:
        return f.read()

def write(p, s):
    with io.open(p, 'w', encoding='utf-8', errors='surrogateescape') as f:
        f.write(s)

DEF = ('\n/* --- CleanEnv backport --- */\n'
       '#ifndef INODE_STATE_SUS_KSTAT\n'
       '#define INODE_STATE_SUS_KSTAT\t(1U << 8)\n'
       '#endif\n'
       '/* --- end CleanEnv --- */\n')

for rel in ('include/linux/fs.h', 'include/linux/susfs_def.h'):
    p = os.path.join(kdir, rel)
    if not os.path.exists(p):
        continue
    s = read(p)
    if 'INODE_STATE_SUS_KSTAT' in s:
        print('[ok] %s already has define' % rel)
        continue
    write(p, s + DEF)
    print('[fix] %s += INODE_STATE_SUS_KSTAT' % rel)

sc = os.path.join(kdir, 'kernel/sys.c')
if not os.path.exists(sc):
    print('[x] kernel/sys.c not found')
    sys.exit(0)

s = read(sc)
changed = False

if 'susfs_spoof_uname(struct new_utsname' not in s:
    anchor = 'SYSCALL_DEFINE1(newuname'
    idx = s.find(anchor)
    if idx >= 0:
        decl = ('#ifdef CONFIG_KSU_SUSFS_SPOOF_UNAME\n'
                'extern void susfs_spoof_uname(struct new_utsname* tmp);\n'
                '#endif\n')
        s = s[:idx] + decl + s[idx:]
        changed = True
        print('[fix] sys.c += extern declaration')
    else:
        print('[!] sys.c: anchor not found')

if 'susfs_spoof_uname(&tmp);' not in s:
    pat = re.compile(r'(SYSCALL_DEFINE1\(newuname.*?memcpy\(&tmp, utsname\(\), sizeof\(tmp\)\);\n)', re.S)
    m = pat.search(s)
    if m:
        ins = ('#ifdef CONFIG_KSU_SUSFS_SPOOF_UNAME\n'
               '\tsusfs_spoof_uname(&tmp);\n'
               '#endif\n')
        s = s[:m.end()] + ins + s[m.end():]
        changed = True
        print('[fix] sys.c += spoof call')
    else:
        print('[!] sys.c: memcpy anchor not found')

if changed:
    write(sc, s)
else:
    print('[ok] sys.c already patched')

print('=== fix_kernel done ===')
PY
