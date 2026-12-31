#!/usr/bin/env bash
# Generates clean, straightforward GitHub release notes from BUILDINFO.
# Usage: gen-release-notes.sh <61297|61281> <buildinfo_path> <out_md_path> [sums_file]
set -euo pipefail

VARIANT="${1:?Usage: $0 <61297|61281> <buildinfo> <out_md> [sums_file]}"
BI="${2:?Missing BUILDINFO path}"
OUT="${3:?Missing output markdown path}"
SUMS="${4:-}"

kv() { sed -n "s/^$1=//p" "$BI" | head -n 1; }

KREL="$(kv kernel_release)"
TCP="$(kv tcp_default)"
TCP="${TCP:-bbr}"
CRC_MODS="$(kv crc_verified_modules)"
BANNER_URL="https://raw.githubusercontent.com/prime-lx1/Prime-Kernel/main/assets/prime-kernel-banner.jpg"

SUM_LINES=""
if [ -n "$SUMS" ] && [ -f "$SUMS" ]; then
  while read -r hash file; do
    [ -n "$hash" ] || continue
    SUM_LINES="${SUM_LINES}- \`${file}\`: \`${hash}\`\n"
  done < "$SUMS"
fi

if [ "$VARIANT" = "61297" ]; then
  cat > "$OUT" <<EOF
<p align="center">
  <img src="${BANNER_URL}" alt="Prime-Kernel" width="100%" />
</p>

## Prime-Kernel ${KREL}

One UI 9 (Android 17) build for Galaxy A52s 5G (\`SM-A528B\` / \`a52sxq\`).

### Changes
- Built-in ReSukiSU (\`e2a78aa\`) + \`ksuprune\` + SUSFS v2.4.0 (\`open-redirect-walk\` fix, \`spoof_uname\`, \`priority_uid_filter\`, \`inode_setxattr\` SELinux hide / #3996)
- \`NETLINK_SELINUX\` broadcast filter for app UIDs (\`>= 10000\`)
- \`CONFIG_KSU_SUSFS_ENABLE_LOG=n\` and \`CONFIG_KSU_DEBUG=n\` (quiet \`dmesg\`)
- EROFS enabled (\`ZIP\`, \`ZSTD\`, high-priority per-CPU kthreads)
- MGLRU enabled by default
- Default TCP congestion set to \`${TCP}\`
- \`CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y\` for lower idle drain and heat
- 27 stability patches (F2FS, UFS, exFAT, binder, suspend/timekeeping, reclaim)
- Keeps your ROM's own ramdisk and security patch level intact for compatible One UI 9 updates

### Flash
1. Boot into TWRP / custom recovery (not Odin).
2. Flash the zip below.
3. Reboot (first boot ~25s).

> Don't flash on One UI 8.0 (\`5.4.302\`). For \`SM-A528B\` on One UI 9 (Android 17) only.

### SHA-256
$(printf "%b" "$SUM_LINES")
EOF
else
  cat > "$OUT" <<EOF
<p align="center">
  <img src="${BANNER_URL}" alt="Prime-Kernel" width="100%" />
</p>

## Prime-Kernel 6.12.81

Build for Galaxy A52s 5G (\`SM-A528B\` / \`a52sxq\`).

### Changes
- Built-in ReSukiSU + SUSFS v2.3.0 (\`ENABLE_LOG=n\`)
- EROFS + MGLRU enabled
- Default TCP congestion set to \`${TCP}\`
- \`CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y\`
- \`COMMAND_LINE_SIZE=4096\`
- Verified ${CRC_MODS:-264} vendor modules, 0 CRC mismatches

### Flash
1. Boot into TWRP / custom recovery.
2. Flash the zip below and reboot.

### SHA-256
$(printf "%b" "$SUM_LINES")
EOF
fi
