#!/usr/bin/env bash
# Prime-Kernel 6.12.97 builder (One UI 9 + ReSukiSU + ksuprune + SUSFS + EROFS + MGLRU + BBR)
# Maintainer: Hyper-lx1
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
R97="$ROOT/patches/oneui-612/release97"
WORK="${WORK:-$ROOT/work/prime97}"
ACK_DIR="${ACK97:-$WORK/ack}"
RESUKISU_DIR="${RESUKISU:-$WORK/resukisu}"
OUT_DIST="${OUT_DIST:-$ROOT/out/prime-6.12.97}"
JOBS="${JOBS:-$(nproc)}"

KERNELRELEASE="${KERNELRELEASE:-6.12.97-Prime-Kernel}"
ENABLE_THINLTO="${ENABLE_THINLTO:-false}"
SUSFS_LOG="${SUSFS_LOG:-false}"
TCP_DEFAULT="${TCP_DEFAULT:-bbr}"
ZRAM_DEFAULT="${ZRAM_DEFAULT:-lz4}"

ACK_TAG="android16-6.12-2026-12_r5"
ACK_SHA="439adbc2667547fc4cdef2a47c90d85afaccb6c2"
KSU_REV="fb554f32da6171611ef8f99350a593e752d17979"

CLANG_BIN="${CLANG_BIN:?Set CLANG_BIN to clang-r547379/bin}"
CLANG_LIB="${CLANG_LIB:-$(dirname "$CLANG_BIN")/lib}"
RUSTC_BIN="${RUSTC_BIN:?Set RUSTC_BIN to rustc 1.82.0 binary}"
BINDGEN_BIN="${BINDGEN_BIN:?Set BINDGEN_BIN to AOSP bindgen binary}"

mkdir -p "$WORK" "$OUT_DIST"

echo "== [1/6] Fetching ACK ${ACK_TAG} (6.12.97 base)"
if [ ! -d "$ACK_DIR/.git" ]; then
  git init -q "$ACK_DIR"
fi
if ! git -C "$ACK_DIR" rev-parse --verify "refs/tags/${ACK_TAG}^{commit}" >/dev/null 2>&1; then
  git -C "$ACK_DIR" -c pack.threads=2 fetch --depth=1 --no-tags \
    https://android.googlesource.com/kernel/common \
    "refs/tags/${ACK_TAG}:refs/tags/${ACK_TAG}"
fi
ACTUAL_SHA="$(git -C "$ACK_DIR" rev-parse "refs/tags/${ACK_TAG}^{commit}")"
[ "$ACTUAL_SHA" = "$ACK_SHA" ] || { echo "ERROR: ACK SHA mismatch: $ACTUAL_SHA != $ACK_SHA" >&2; exit 1; }

echo "== [2/6] Fetching ReSukiSU (full history required for version code)"
if [ ! -d "$RESUKISU_DIR/.git" ]; then
  git clone --no-checkout https://github.com/ReSukiSU/ReSukiSU.git "$RESUKISU_DIR"
fi
git -C "$RESUKISU_DIR" cat-file -e "${KSU_REV}^{commit}"

echo "== [3/6] Staging 6.12.97 source + SUSFS + ksuprune + 27 stability patches + r7 delta"
SRC="$WORK/src"
OBJ="$WORK/obj"
rm -rf "$SRC" "$OBJ"
mkdir -p "$SRC" "$OBJ"
git -C "$ACK_DIR" archive "$ACK_SHA" | tar -xf - -C "$SRC"

RESUKISU="$RESUKISU_DIR" bash "$R97/sus/apply.sh" "$SRC"
patch --no-backup-if-mismatch -d "$SRC" -p1 --batch --forward --fuzz=0 <"$R97/base/0002-susfs-reclaim-netlink.patch"
bash "$R97/series/apply.sh" "$SRC" | tee "$OUT_DIST/series.log"
patch --no-backup-if-mismatch -d "$SRC" -p1 --batch --forward --fuzz=0 <"$R97/rebuild/delta/delta.patch"
python3 "$R97/sus/check.py" "$SRC/fs/proc/task_mmu.c"

# Apply zram97 RAM Plus fix if it applies cleanly
if patch -d "$SRC/drivers/block/zram" -p1 --dry-run --batch --forward --fuzz=0 <"$R97/rebuild/board/zram97.patch" >/dev/null 2>&1; then
  patch --no-backup-if-mismatch -d "$SRC/drivers/block/zram" -p1 --batch --forward --fuzz=0 <"$R97/rebuild/board/zram97.patch"
  echo "Applied zram97.patch"
else
  echo "WARNING: zram97.patch did not apply cleanly; keeping base zram driver"
fi

grep -qx 'SUBLEVEL = 97' "$SRC/Makefile" || { echo "ERROR: expected SUBLEVEL = 97" >&2; exit 1; }

echo "== [4/6] Configuring Prime-Kernel 6.12.97"
cp "$R97/base/susfs.config" "$OBJ/.config"

# Prime-Kernel stealth + performance + battery + thermal tuning
"$SRC/scripts/config" --file "$OBJ/.config" \
  --enable KSU \
  --disable KSU_DEBUG \
  --enable KSU_MULTI_MANAGER_SUPPORT \
  --disable KSU_TRACEPOINT_HOOK \
  --disable KSU_MANUAL_HOOK \
  --enable KSU_SUSFS \
  --enable KSU_SUSFS_SUS_PATH \
  --enable KSU_SUSFS_SUS_MOUNT \
  --enable KSU_SUSFS_SUS_KSTAT \
  --enable KSU_SUSFS_SPOOF_UNAME \
  --enable KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS \
  --enable KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG \
  --enable KSU_SUSFS_OPEN_REDIRECT \
  --enable KSU_SUSFS_SUS_MAP \
  --enable KSU_SUSFS_PRIORITY_UID_FILTER \
  --set-str KSU_FULL_NAME_FORMAT "Prime-Kernel-6.12.97" \
  --enable EROFS_FS \
  --enable EROFS_FS_ZIP \
  --enable EROFS_FS_ZIP_ZSTD \
  --enable EROFS_FS_PCPU_KTHREAD \
  --enable EROFS_FS_PCPU_KTHREAD_HIPRI \
  --enable LRU_GEN \
  --enable LRU_GEN_ENABLED \
  --enable WQ_POWER_EFFICIENT_DEFAULT \
  --enable TCP_CONG_BBR \
  --enable TCP_CONG_WESTWOOD

if [ "$SUSFS_LOG" = "true" ]; then
  "$SRC/scripts/config" --file "$OBJ/.config" --enable KSU_SUSFS_ENABLE_LOG
else
  # Stealth default: silence SUSFS logs in dmesg
  "$SRC/scripts/config" --file "$OBJ/.config" --disable KSU_SUSFS_ENABLE_LOG
fi

case "$TCP_DEFAULT" in
  bbr)
    "$SRC/scripts/config" --file "$OBJ/.config" \
      --disable DEFAULT_CUBIC --disable DEFAULT_WESTWOOD --enable DEFAULT_BBR \
      --set-str DEFAULT_TCP_CONG bbr
    ;;
  westwood)
    "$SRC/scripts/config" --file "$OBJ/.config" \
      --disable DEFAULT_CUBIC --disable DEFAULT_BBR --enable DEFAULT_WESTWOOD \
      --set-str DEFAULT_TCP_CONG westwood
    ;;
  cubic)
    "$SRC/scripts/config" --file "$OBJ/.config" \
      --disable DEFAULT_BBR --disable DEFAULT_WESTWOOD --enable DEFAULT_CUBIC \
      --set-str DEFAULT_TCP_CONG cubic
    ;;
  *) echo "ERROR: unsupported TCP_DEFAULT=$TCP_DEFAULT" >&2; exit 1 ;;
esac

case "$ZRAM_DEFAULT" in
  lz4)
    "$SRC/scripts/config" --file "$OBJ/.config" \
      --disable ZRAM_DEF_COMP_LZORLE --disable ZRAM_DEF_COMP_LZO --disable ZRAM_DEF_COMP_ZSTD \
      --enable ZRAM_DEF_COMP_LZ4 --set-str ZRAM_DEF_COMP lz4
    ;;
  zstd)
    "$SRC/scripts/config" --file "$OBJ/.config" \
      --disable ZRAM_DEF_COMP_LZORLE --disable ZRAM_DEF_COMP_LZO --disable ZRAM_DEF_COMP_LZ4 \
      --enable ZRAM_DEF_COMP_ZSTD --set-str ZRAM_DEF_COMP zstd
    ;;
  lzo-rle)
    "$SRC/scripts/config" --file "$OBJ/.config" \
      --disable ZRAM_DEF_COMP_LZO --disable ZRAM_DEF_COMP_LZ4 --disable ZRAM_DEF_COMP_ZSTD \
      --enable ZRAM_DEF_COMP_LZORLE --set-str ZRAM_DEF_COMP lzo-rle
    ;;
  *) echo "ERROR: unsupported ZRAM_DEFAULT=$ZRAM_DEFAULT" >&2; exit 1 ;;
esac

if [ "$ENABLE_THINLTO" = "true" ]; then
  "$SRC/scripts/config" --file "$OBJ/.config" \
    --disable LTO_NONE --disable LTO_CLANG_FULL --enable LTO_CLANG_THIN
fi

export KBUILD_GENDWARFKSYMS_STABLE=1
export KBUILD_BUILD_USER="Hyper-lx1"
export KBUILD_BUILD_HOST="Prime-Kernel"
export LIBCLANG_PATH="$CLANG_LIB"

MAKE_ARGS=(
  -C "$SRC" -j"$JOBS" ARCH=arm64 O="$OBJ"
  LLVM="${CLANG_BIN%/}/"
  RUSTC="$RUSTC_BIN"
  HOSTRUSTC="$RUSTC_BIN"
  BINDGEN="$BINDGEN_BIN"
  KERNELRELEASE="$KERNELRELEASE"
  KBUILD_GENDWARFKSYMS_STABLE=1
)
if [ -n "${PAHOLE_BIN:-}" ]; then
  MAKE_ARGS+=(PAHOLE="$PAHOLE_BIN")
fi

make "${MAKE_ARGS[@]}" olddefconfig
"$SRC/scripts/diffconfig" "$R97/base/susfs.config" "$OBJ/.config" | tee "$OUT_DIST/config.diff"

# Mandatory feature gates
for cfg in \
  CONFIG_ARM64_ERRATUM_4118414=y \
  CONFIG_GENDWARFKSYMS=y \
  CONFIG_KSU=y \
  CONFIG_KSU_SUSFS=y \
  CONFIG_KSU_SUSFS_SUS_PATH=y \
  CONFIG_KSU_SUSFS_SUS_MOUNT=y \
  CONFIG_KSU_SUSFS_SUS_KSTAT=y \
  CONFIG_KSU_SUSFS_SPOOF_UNAME=y \
  CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y \
  CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y \
  CONFIG_KSU_SUSFS_OPEN_REDIRECT=y \
  CONFIG_KSU_SUSFS_SUS_MAP=y \
  CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y \
  CONFIG_EROFS_FS=y \
  CONFIG_LRU_GEN_ENABLED=y \
  CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y
do
  grep -qxF "$cfg" "$OBJ/.config" || { echo "ERROR: mandatory config missing: $cfg" >&2; exit 1; }
done
grep -qxF "CONFIG_DEFAULT_TCP_CONG=\"${TCP_DEFAULT}\"" "$OBJ/.config" || { echo "ERROR: TCP default did not take" >&2; exit 1; }

echo "== [5/6] Building Image and GKI modules (${KERNELRELEASE}, jobs=${JOBS})"
export LD_LIBRARY_PATH="${CLANG_LIB}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$CLANG_BIN/clang" --version | head -n 1
"$RUSTC_BIN" --version
"$BINDGEN_BIN" --version
"${PAHOLE_BIN:-pahole}" --version
echo 0 > "$OBJ/.version"
make "${MAKE_ARGS[@]}" Image modules > "$OUT_DIST/build.log" 2>&1 || {
  echo "=== MATCHED ERRORS ==="
  grep -nE 'error:|Error [0-9]|fatal:|FAILED|\*\*\*|not found|No such file|Cannot' "$OUT_DIST/build.log" | head -n 60 || true
  echo "=== LAST 40 LINES ==="
  tail -n 40 "$OUT_DIST/build.log"
  exit 1
}

grep -q ' susfs_init$' "$OBJ/System.map" || { echo "ERROR: susfs_init not linked!" >&2; exit 1; }
grep -q ' ksu_handle_susfs_cmd$' "$OBJ/System.map" || grep -q ' kernelsu_init$' "$OBJ/System.map" || { echo "ERROR: KernelSU not linked!" >&2; exit 1; }

echo "== [6/6] Collecting Prime-Kernel 6.12.97 artifacts"
cp "$OBJ/arch/arm64/boot/Image" "$OUT_DIST/Image"
cp "$OBJ/System.map" "$OUT_DIST/System.map"
cp "$OBJ/Module.symvers" "$OUT_DIST/Module.symvers"
cp "$OBJ/vmlinux.symvers" "$OUT_DIST/vmlinux.symvers"
cp "$OBJ/.config" "$OUT_DIST/prime.config"

mkdir -p "$OUT_DIST/modules"
make "${MAKE_ARGS[@]}" INSTALL_MOD_PATH="$OUT_DIST/modules" INSTALL_MOD_STRIP=1 modules_install >/dev/null
if [ -f "$OBJ/drivers/block/zram/zram.ko" ]; then
  cp "$OBJ/drivers/block/zram/zram.ko" "$OUT_DIST/zram.ko"
fi

IMAGE_REL="$(strings "$OUT_DIST/Image" | sed -n 's/^Linux version \([^ ]*\) .*/\1/p' | head -n 1)"
IMAGE_VER="$(strings "$OUT_DIST/Image" | grep -m1 '^Linux version ' || true)"
SUSFS_VER="$(sed -n 's/^#define SUSFS_VERSION //p' "$SRC/include/linux/susfs.h" | tr -d '"')"

cat > "$OUT_DIST/BUILDINFO" <<EOF
name=Prime-Kernel
maintainer=Hyper-lx1
device=SM-A528B (a52sxq)
kernel_release=${IMAGE_REL}
linux_version=${IMAGE_VER}
base=android16-6.12-2026-12_r5 + r7 delta (6.12.97)
ksu=ReSukiSU ${KSU_REV} + ksuprune (built-in)
susfs=${SUSFS_VER} (inline hooks, log=${SUSFS_LOG}, open-redirect-walk fix)
erofs=enabled (ZIP + ZSTD + PCPU_KTHREAD_HIPRI)
mglru=enabled
tcp_default=${TCP_DEFAULT}
zram_default=${ZRAM_DEFAULT}
wq_power_efficient=y
thinlto=${ENABLE_THINLTO}
image_sha256=$(sha256sum "$OUT_DIST/Image" | awk '{print $1}')
image_size=$(stat -c %s "$OUT_DIST/Image")
built_utc=$(date -u '+%Y-%m-%d %H:%M:%S UTC')
EOF

cat "$OUT_DIST/BUILDINFO"
(cd "$OUT_DIST" && sha256sum Image System.map Module.symvers vmlinux.symvers prime.config BUILDINFO > SHA256SUMS)
cat "$OUT_DIST/SHA256SUMS"
echo "== Prime-Kernel 6.12.97 build complete!"
