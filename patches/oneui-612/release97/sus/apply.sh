#!/bin/bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
cd "${1:?pass fresh 6.12.97 source tree}"
grep -qx 'SUBLEVEL = 97' Makefile
test ! -e KernelSU
patch -p1 --dry-run --batch --forward --fuzz=0 <"$d/../base/0001-plain-base.patch"
git clone -q --no-checkout "${RESUKISU:-$HOME/git/a52sxq-mainline/donors/ReSukiSU}" KernelSU
git -C KernelSU checkout -q fb554f32da6171611ef8f99350a593e752d17979
patch -d KernelSU -p1 --batch --forward --fuzz=0 <"$d/resukisu-8770c7e3-rules.patch"
patch -d KernelSU -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/resukisu-e2a78aa-ksuprune.patch"
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/../base/0001-plain-base.patch"
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/v24/50_add_susfs_in_gki-android16-6.12.patch"
cp "$d/v24/fs/susfs.c" fs/susfs.c
cp "$d/v24/include/linux/susfs.h" include/linux/susfs.h
cp "$d/v24/include/linux/susfs_def.h" include/linux/susfs_def.h
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/0002-susfs-open-redirect-walk.patch"
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/0003-selinux-netlink-hide-apps.patch"
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/0004-proc-version-prime-name.patch"
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/0005-kallsyms-prefix-hide.patch"
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/0006-newuname-prime-uid-split.patch"
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$d/0001-ksu-drivers-wire.patch"
ln -s ../KernelSU/kernel drivers/kernelsu
test -f drivers/kernelsu/Kconfig
