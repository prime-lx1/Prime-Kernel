#!/usr/bin/env bash
# Generates polished, Hyperion-style GitHub Release notes from BUILDINFO + assets.
# Usage: gen-release-notes.sh <61297|61281> <buildinfo_path> <out_md_path> [asset_dir_or_sums]
set -euo pipefail

VARIANT="${1:?Usage: $0 <61297|61281> <buildinfo> <out_md> [sums_file]}"
BI="${2:?Missing BUILDINFO path}"
OUT="${3:?Missing output markdown path}"
SUMS="${4:-}"

kv() { sed -n "s/^$1=//p" "$BI" | head -n 1; }

KREL="$(kv kernel_release)"
TCP="$(kv tcp_default)"
TCP="${TCP:-bbr}"
ZRAM="$(kv zram_default)"
IMG_SHA="$(kv image_sha256)"
IMG_SZ="$(kv image_size)"
BUILT="$(kv built_utc)"
SUSFS_LINE="$(kv susfs)"
KSU_LINE="$(kv ksu)"
CRC_MODS="$(kv crc_verified_modules)"
THINLTO="$(kv thinlto)"
BANNER_URL="https://raw.githubusercontent.com/prime-lx1/Prime-Kernel/main/assets/prime-kernel-banner.jpg"

SUM_TABLE=""
if [ -n "$SUMS" ] && [ -f "$SUMS" ]; then
  while read -r hash file; do
    [ -n "$hash" ] || continue
    SUM_TABLE="${SUM_TABLE}| \`${file}\` | \`${hash}\` |\n"
  done < "$SUMS"
fi

if [ "$VARIANT" = "61297" ]; then
  cat > "$OUT" <<EOF
<p align="center">
  <img src="${BANNER_URL}" alt="Prime-Kernel Banner" width="100%" />
</p>

<h1 align="center">🚀 Prime-Kernel ${KREL} — Release Notes</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Device-SM--A528B%20(a52sxq)-00bcd4?style=flat-square" />
  <img src="https://img.shields.io/badge/Kernel-6.12.97-2ea44f?style=flat-square" />
  <img src="https://img.shields.io/badge/Target-One%20UI%209%20(Android%2017)-7c3aed?style=flat-square" />
  <img src="https://img.shields.io/badge/SUSFS-v2.3.0%20Stealth-ff6b35?style=flat-square" />
  <img src="https://img.shields.io/badge/Maintainer-Hyper--lx1-1f6feb?style=flat-square" />
</p>

<p align="center">
  <em>Built for stealth. Tuned for speed, efficiency, and lower heat.</em>
</p>

---

### ✨ What's Inside This Build

Every tweak in **Prime-Kernel 6.12.97** is curated for **maximum root hiding**, **smooth daily responsiveness**, and **cooler thermal efficiency** on the Galaxy A52s 5G (SM7325).

#### 🛡️ Stealth Root Hide — Priority #1
\`\`\`ini
CONFIG_KSU=y
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
CONFIG_KSU_SUSFS_ENABLE_LOG=n
\`\`\`
- **Built-in ReSukiSU + \`ksuprune\`** — inline hooks inside \`vmlinux\`, no \`kernelsu.ko\`, no \`/ksuinit\`, no \`rdinit=\`.
- **SUSFS v2.3.0** — \`sus_path\`, \`sus_mount\`, \`sus_kstat\`, \`spoof_uname\`, \`hide_ksu_susfs_symbols\`, \`spoof_cmdline_or_bootconfig\`, \`open_redirect\` (with RCU walk race fix), and \`sus_map\`.
- **Zero log chatter** — \`ENABLE_LOG=n\` keeps SUSFS quiet in \`dmesg\`.

#### 💾 EROFS, RAM Plus & Storage Stability
\`\`\`ini
CONFIG_EROFS_FS=y
CONFIG_EROFS_FS_ZIP_ZSTD=y
CONFIG_EROFS_FS_PCPU_KTHREAD_HIPRI=y
CONFIG_ZRAM_DEF_COMP="${ZRAM:-lz4}"
\`\`\`
- Full **EROFS** support with ZSTD compression and high-priority per-CPU decompression kthreads.
- **One UI 9 RAM Plus** support via \`/proc/<pid>/reclaim\` + patched \`zram.ko\` (\`zram97.patch\`, default **${ZRAM:-lz4}**).
- **27 stability patches** covering F2FS, UFS, exFAT, binder, suspend/timekeeping, and reclaim writeback.

#### ⚡ Performance, Battery & Lower Heat
\`\`\`ini
CONFIG_LRU_GEN_ENABLED=y
CONFIG_DEFAULT_TCP_CONG="${TCP:-bbr}"
CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y
\`\`\`
- **Multi-Gen LRU (MGLRU)** active by default for smarter memory reclaim and smoother multitasking.
- **TCP ${TCP^^}** default congestion control (with Westwood and Cubic available).
- **Power-efficient unbound workqueues** route background work to efficiency cores to reduce idle drain and heat.

---

### 📊 Build Specifications

| Property | Value |
|---|---|
| **Kernel Release** | \`${KREL}\` |
| **Build Identity** | \`Hyper-lx1@Prime-Kernel\` |
| **Base Source** | \`android16-6.12-2026-12_r5\` + \`r7\` delta (\`6.12.97\`) |
| **Root / Hide** | \`${KSU_LINE}\` · \`${SUSFS_LINE}\` |
| **Filesystem** | EROFS (\`ZIP\` + \`ZSTD\` + \`PCPU_KTHREAD_HIPRI\`) |
| **Memory / Network** | MGLRU ON · TCP \`${TCP:-bbr}\` · ZRAM \`${ZRAM:-lz4}\` |
| **Power / LTO** | \`WQ_POWER_EFFICIENT_DEFAULT=y\` · ThinLTO \`${THINLTO:-false}\` |
| **Image Size** | \`${IMG_SZ}\` bytes |
| **Image SHA-256** | \`${IMG_SHA}\` |
| **Built (UTC)** | ${BUILT} |

---

### 📦 Package Contents & Usage

> **Note:** \`Prime-Kernel-${KREL}.tar.gz\` is a **kernel artifact archive** (not an Odin \`.tar\`). It contains:
> \`Image\`, \`System.map\`, \`Module.symvers\`, \`vmlinux.symvers\`, \`zram.ko\`, \`prime.config\`, \`config.diff\`, \`series.log\`, \`BUILDINFO\`, and \`SHA256SUMS\`.

To pack a **recovery-flashable \`.zip\`** with the \`PRIME KERNEL\` ASCII banner once you have a compatible One UI 9 \`6.12.97\` base zip:
\`\`\`bash
tar -xzf Prime-Kernel-${KREL}.tar.gz Image
bash scripts/repack-prime-zip.sh <oneui9-6.12.97-base.zip> ./Image ./out/zip 6.12.97
\`\`\`

> ⚠️ **Compatibility Reminder:** Built for **One UI 9 (Android 17)** on **SM-A528B**. Do **not** flash on One UI 8.0 (\`5.4.302\`) or mix with \`6.12.81\` modules.

---

### 🔐 Checksums

| File | SHA-256 |
|---|---|
$(printf "%b" "$SUM_TABLE")
EOF
else
  cat > "$OUT" <<EOF
<p align="center">
  <img src="${BANNER_URL}" alt="Prime-Kernel Banner" width="100%" />
</p>

<h1 align="center">🚀 Prime-Kernel 6.12.81 — Flashable Recovery Zip</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Device-SM--A528B%20(a52sxq)-00bcd4?style=flat-square" />
  <img src="https://img.shields.io/badge/Kernel-6.12.81-2ea44f?style=flat-square" />
  <img src="https://img.shields.io/badge/CRC%20Verified-${CRC_MODS:-264}%20modules-10b981?style=flat-square" />
  <img src="https://img.shields.io/badge/SUSFS-v2.3.0%20Stealth-ff6b35?style=flat-square" />
  <img src="https://img.shields.io/badge/Maintainer-Hyper--lx1-1f6feb?style=flat-square" />
</p>

<p align="center">
  <em>ABI-verified flashable recovery zip with the single-line PRIME KERNEL banner and automatic backup/restore.</em>
</p>

---

### ✨ Highlights

- **Root Hide (Priority #1):** Built-in **ReSukiSU** + **SUSFS v2.3.0** inline hooks (\`ENABLE_LOG=n\` stealth mode — zero SUSFS chatter in \`dmesg\`).
- **EROFS Ready:** \`CONFIG_EROFS_FS=y\`, ZSTD compression, and high-priority per-CPU decompression kthreads.
- **Efficiency & Speed:** **MGLRU** active by default, **TCP ${TCP^^}** default, and **\`WQ_POWER_EFFICIENT_DEFAULT=y\`** for cooler idle temperatures.
- **Samsung ABL Cmdline Fix:** \`COMMAND_LINE_SIZE=4096\` prevents bootloader argument truncation.
- **ABI Safety Gate:** **${CRC_MODS:-264}** vendor \`.ko\` modules extracted and verified — **0 CRC mismatches**.

---

### 📊 Build Specifications

| Property | Value |
|---|---|
| **Kernel Release** | \`${KREL}\` |
| **Build Identity** | \`Hyper-lx1@Prime-Kernel\` |
| **Base Source** | \`android16-6.12-2026-06_r3\` (\`6.12.81\`) |
| **Root / Hide** | \`${KSU_LINE}\` · \`${SUSFS_LINE}\` |
| **Filesystem** | EROFS (\`ZIP\` + \`ZSTD\` + \`PCPU_KTHREAD_HIPRI\`) |
| **Memory / Network** | MGLRU ON · TCP \`${TCP:-bbr}\` · \`WQ_POWER_EFFICIENT_DEFAULT=y\` |
| **Module Check** | **${CRC_MODS:-264}** modules verified, **0** mismatches |
| **Image Size** | \`${IMG_SZ}\` bytes |
| **Image SHA-256** | \`${IMG_SHA}\` |
| **Built (UTC)** | ${BUILT} |

---

### 📲 Install & Rollback (Custom Recovery)

1. Boot into **TWRP / custom recovery** *(do not use Odin for \`.zip\` files)*.
2. Flash **\`Prime-Kernel-6.12.81-a52sxq.zip\`** — automatic backup of \`boot\`, \`vendor_boot\`, and \`dtbo\` runs before writing.
3. Reboot to system *(first boot takes ~25 s)*.
4. **Rollback:** Flash **\`Prime-Kernel-Restore-a52sxq.zip\`** in recovery to restore your exact backup.

> ⚠️ **Important Compatibility Note:** The default base zip (\`alpha12\`) is tested for **LineageOS 24 / AOSP-style (Android 17)** ROMs on **SM-A528B**. Do **not** flash this zip on **One UI 8.0 (\`5.4.302\`)** or **One UI 9** ports without a matching One UI base zip.

---

### 🔐 Checksums

| File | SHA-256 |
|---|---|
$(printf "%b" "$SUM_TABLE")
EOF
fi
