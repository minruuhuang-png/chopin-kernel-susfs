#!/system/bin/sh
set -eu

KDIR="${1:-.}"
FSH="$KDIR/include/linux/fs.h"

echo "=== fix_susfs_istate v2: kernel dir = $KDIR"

if [ ! -f "$FSH" ]; then
    echo "  [x] 找不到 $FSH"
    exit 1
fi

if grep -q 'INODE_STATE_SUS_KSTAT' "$FSH"; then
    echo "  [ok] fs.h 中已有定义"
else
    cat >> "$FSH" <<'EOF'

/* --- CleanEnv: backport INODE_STATE_SUS_KSTAT --- */
#ifndef INODE_STATE_SUS_KSTAT
#define INODE_STATE_SUS_KSTAT	(1U << 8)
#endif
/* --- end CleanEnv --- */
EOF
    echo "  [fix] 已向 fs.h 追加 INODE_STATE_SUS_KSTAT"
fi

DEF="$KDIR/include/linux/susfs_def.h"
if [ -f "$DEF" ] && ! grep -q 'INODE_STATE_SUS_KSTAT' "$DEF"; then
    cat >> "$DEF" <<'EOF'

/* --- CleanEnv: mirror define --- */
#ifndef INODE_STATE_SUS_KSTAT
#define INODE_STATE_SUS_KSTAT	(1U << 8)
#endif
/* --- end CleanEnv --- */
EOF
    echo "  [fix] 同步补入 susfs_def.h"
fi

echo "=== fix_susfs_istate done"
