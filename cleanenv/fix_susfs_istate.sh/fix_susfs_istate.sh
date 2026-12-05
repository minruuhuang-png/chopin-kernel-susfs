#!/system/bin/sh
# ============================================================
# CleanEnv fix_susfs_istate.sh
# 作用：为 SUSFS v1.5.5 补上 INODE_STATE_SUS_KSTAT 定义
#
# 背景：
#   AbzRaider/android_kernel_xiaomi_mt6893 (lineage-21) 的
#   fs/proc/task_mmu.c 自带：
#       if (unlikely(inode->i_state & INODE_STATE_SUS_KSTAT))
#   但 susfs4ksu kernel-4.14 分支为 v1.5.5，
#   include/linux/susfs.h 与 susfs_def.h 均未定义该常量
#   → 编译报：use of undeclared identifier 'INODE_STATE_SUS_KSTAT'
#
# 用法（在 workflow 的 Build Kernel 之前调用）：
#   sh fix_susfs_istate.sh $GITHUB_WORKSPACE/device_kernel
# ============================================================

set -eu

KDIR="${1:-device_kernel}"
DEF="$KDIR/include/linux/susfs_def.h"

echo "=== fix_susfs_istate: target = $DEF"

if [ ! -f "$DEF" ]; then
    echo "  [!] susfs_def.h 不存在，跳过（可能未集成 susfs）"
    exit 0
fi

if grep -q 'INODE_STATE_SUS_KSTAT' "$DEF"; then
    echo "  [ok] 已存在定义，无需修改"
    grep -n 'INODE_STATE_SUS_KSTAT' "$DEF"
    exit 0
fi

# i_state 位分配：bit 0-7 已被内核占用，从 bit 8 起用
cat >> "$DEF" <<'EOF'

/* --- CleanEnv: SUSFS v1.5.5 backport for kernels referencing INODE_STATE_SUS_KSTAT --- */
#ifndef INODE_STATE_SUS_KSTAT
#define INODE_STATE_SUS_KSTAT   (1U << 8)
#endif
/* --- end CleanEnv --- */
EOF

echo "  [fix] 已追加 INODE_STATE_SUS_KSTAT (1U << 8)"
tail -6 "$DEF"
echo "=== fix_susfs_istate done"
