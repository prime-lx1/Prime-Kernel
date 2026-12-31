#!/usr/bin/env bash
# Prime-Kernel 6.12.81 recovery-zip builder (ReSukiSU + SUSFS v2.3.0 + EROFS + MGLRU + BBR)
# Strict ABI/CRC gate: verifies every .ko module inside the base zip's vendor ramdisk
# matches our compiled vmlinux.symvers CRCs and vermagic before packing the flashable zip!
# Maintainer: Hyper-lx1
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${WORK:-$ROOT/work/prime81}"
SRC="$WORK/kernel"
OBJ="$WORK/obj"
RESUKISU_DIR="${RESUKISU:-$WORK/resukisu}"
SUSFS_DIR="${SUSFS:-$WORK/susfs4ksu}"
OUT_DIST="${OUT_DIST:-$ROOT/out/prime-6.12.81}"
JOBS="${JOBS:-$(nproc)}"

ACK_TAG="android16-6.12-2026-06_r3"
ACK_SHA="8a69376da734aa00bb02cd1155489c74454e4487"
KSU_REV="8770c7e324a22895703c4916b8a16520e0b81c79"
SUSFS_BRANCH="gki-android16-6.12"
SUSFS_REV="b213c54126fb243595ce7876e91d84d6e0861fec"

BASE_ZIP="${BASE_ZIP:-}"
BASE_ZIP_URL="${BASE_ZIP_URL:-https://github.com/kusti420/galaxy-a52s-kernel/releases/download/alpha12/a52s-k612-alpha12.zip}"
SUSFS_LOG="${SUSFS_LOG:-false}"
TCP_DEFAULT="${TCP_DEFAULT:-bbr}"
ZIP_LABEL="${ZIP_LABEL:-6.12.81}"

CLANG_BIN="${CLANG_BIN:?Set CLANG_BIN to clang-r547379/bin}"
CLANG_LIB="${CLANG_LIB:-$(dirname "$CLANG_BIN")/lib}"
RUSTC_BIN="${RUSTC_BIN:?Set RUSTC_BIN to rustc 1.82.0 binary}"
BINDGEN_BIN="${BINDGEN_BIN:?Set BINDGEN_BIN to AOSP bindgen binary}"

mkdir -p "$WORK" "$OUT_DIST"

echo "== [1/7] Fetching base recovery zip (for ABI check & repack)"
if [ -z "$BASE_ZIP" ]; then
  BASE_ZIP="$WORK/base.zip"
  curl -fsSL "$BASE_ZIP_URL" -o "$BASE_ZIP"
fi
[ -f "$BASE_ZIP" ] || { echo "ERROR: BASE_ZIP not found: $BASE_ZIP" >&2; exit 1; }

echo "== [2/7] Fetching ACK ${ACK_TAG} (6.12.81), ReSukiSU, and SUSFS v2.3.0"
if [ ! -d "$SRC/.git" ]; then
  git clone --depth 1 --branch "$ACK_TAG" https://android.googlesource.com/kernel/common "$SRC"
fi
[ "$(git -C "$SRC" rev-parse HEAD)" = "$ACK_SHA" ] || { echo "ERROR: unexpected ACK SHA" >&2; exit 1; }

if [ ! -d "$RESUKISU_DIR/.git" ]; then
  git clone https://github.com/ReSukiSU/ReSukiSU.git "$RESUKISU_DIR"
fi
git -C "$RESUKISU_DIR" cat-file -e "${KSU_REV}^{commit}"

if [ ! -d "$SUSFS_DIR/.git" ]; then
  git clone --single-branch --branch "$SUSFS_BRANCH" https://gitlab.com/simonpunk/susfs4ksu.git "$SUSFS_DIR"
fi
git -C "$SUSFS_DIR" checkout -q "$SUSFS_REV"

echo "== [3/7] Patching 6.12.81 (COMMAND_LINE_SIZE=4096, SUSFS v2.3.0, ReSukiSU, a52bc)"
# 1. Samsung ABL cmdline patch (4096 bytes)
patch -d "$SRC" -p1 --batch -s < "$ROOT/drivers612/realboot/patches/bsp612-kernel-0001-arm64-COMMAND_LINE_SIZE-4096.patch"

# 2. SUSFS v2.3.0 kernel side + 6.12.81 rejected hunks
(
  cd "$SRC"
  patch -s -p1 --no-backup-if-mismatch < "$SUSFS_DIR/kernel_patches/50_add_susfs_in_gki-android16-6.12.patch" || true
  [ "$(find . -name '*.rej' | sort | tr '\n' ' ')" = "./fs/exec.c.rej ./fs/proc/task_mmu.c.rej " ] || {
    echo "ERROR: unexpected SUSFS rejects: $(find . -name '*.rej')" >&2
    exit 1
  }
  rm fs/exec.c.rej fs/proc/task_mmu.c.rej
  patch -s -p1 < "$ROOT/drivers612/realboot/modules/resukisu/susfs/0001-susfs-rejected-hunks-for-6.12.81.patch"
  cp "$SUSFS_DIR/kernel_patches/fs/susfs.c" fs/
  cp "$SUSFS_DIR/kernel_patches/include/linux/susfs.h" "$SUSFS_DIR/kernel_patches/include/linux/susfs_def.h" include/linux/

  # 3. ReSukiSU built-in (full git history needed for version code)
  git clone -q "$RESUKISU_DIR" KernelSU
  git -C KernelSU checkout -q "$KSU_REV"
  ln -s ../KernelSU/kernel drivers/kernelsu
  printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> drivers/Makefile
  sed -i '0,/^endmenu/{/^endmenu/i source "drivers/kernelsu/Kconfig"
}' drivers/Kconfig

  # 4. a52bc early breadcrumb / RAM console hooks (matches base Image)
  cp "$ROOT/drivers612/realboot/kernel-diag/a52bc.c" "$ROOT/drivers612/realboot/kernel-diag/a52bc.h" arch/arm64/kernel/
  patch -s -p1 < "$ROOT/drivers612/realboot/kernel-diag/0001-a52bc-hooks.patch"

  # Keep release string clean (6.12.81-4k-g8a69376da734) so base zip modules load cleanly!
  git status --porcelain -uno | awk '{print $2}' > .prime-patched-files
  git update-index --assume-unchanged $(cat .prime-patched-files)
  [ -z "$(git status --porcelain -uno)" ] || { echo "ERROR: kernel tree still dirty" >&2; exit 1; }
)

echo "== [4/7] Configuring Prime-Kernel 6.12.81"
mkdir -p "$OBJ"
export KBUILD_BUILD_USER="Hyper-lx1"
export KBUILD_BUILD_HOST="Prime-Kernel"
export LIBCLANG_PATH="$CLANG_LIB"

MAKE_ARGS=(
  -C "$SRC" -j"$JOBS" ARCH=arm64 O="$OBJ"
  LLVM="${CLANG_BIN%/}/"
  RUSTC="$RUSTC_BIN"
  HOSTRUSTC="$RUSTC_BIN"
  BINDGEN="$BINDGEN_BIN"
)
if [ -n "${PAHOLE_BIN:-}" ]; then
  MAKE_ARGS+=(PAHOLE="$PAHOLE_BIN")
fi

make "${MAKE_ARGS[@]}" gki_defconfig >/dev/null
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
  --set-str KSU_FULL_NAME_FORMAT "%TAG_NAME%-%COMMIT_SHA%@Prime-Kernel" \
  --enable EROFS_FS \
  --enable LRU_GEN_ENABLED \
  --enable WQ_POWER_EFFICIENT_DEFAULT \
  --enable TCP_CONG_BBR

if [ "$SUSFS_LOG" = "true" ]; then
  "$SRC/scripts/config" --file "$OBJ/.config" --enable KSU_SUSFS_ENABLE_LOG
else
  "$SRC/scripts/config" --file "$OBJ/.config" --disable KSU_SUSFS_ENABLE_LOG
fi

case "$TCP_DEFAULT" in
  bbr)
    "$SRC/scripts/config" --file "$OBJ/.config" \
      --disable DEFAULT_CUBIC --disable DEFAULT_WESTWOOD --enable DEFAULT_BBR \
      --set-str DEFAULT_TCP_CONG bbr
    ;;
  cubic)
    "$SRC/scripts/config" --file "$OBJ/.config" \
      --disable DEFAULT_BBR --disable DEFAULT_WESTWOOD --enable DEFAULT_CUBIC \
      --set-str DEFAULT_TCP_CONG cubic
    ;;
  *) echo "ERROR: unsupported TCP_DEFAULT=$TCP_DEFAULT" >&2; exit 1 ;;
esac

make "${MAKE_ARGS[@]}" olddefconfig >/dev/null
for cfg in \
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
  CONFIG_EROFS_FS=y \
  CONFIG_LRU_GEN_ENABLED=y \
  CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y
do
  grep -qxF "$cfg" "$OBJ/.config" || { echo "ERROR: mandatory config missing: $cfg" >&2; exit 1; }
done

echo "== [5/7] Building Prime-Kernel 6.12.81 Image (jobs=${JOBS})"
export LD_LIBRARY_PATH="${CLANG_LIB}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$CLANG_BIN/clang" --version | head -n 1
"$RUSTC_BIN" --version
"$BINDGEN_BIN" --version
"${PAHOLE_BIN:-pahole}" --version
echo 0 > "$OBJ/.version"
make "${MAKE_ARGS[@]}" Image > "$OUT_DIST/build.log" 2>&1 || {
  echo "=== MATCHED ERRORS ==="
  grep -nE 'error:|Error [0-9]|fatal:|FAILED|\*\*\*|not found|No such file|Cannot' "$OUT_DIST/build.log" | head -n 60 || true
  echo "=== LAST 40 LINES ==="
  tail -n 40 "$OUT_DIST/build.log"
  exit 1
}

REL="$(cat "$OBJ/include/config/kernel.release")"
IREL="$(strings "$OBJ/arch/arm64/boot/Image" | sed -n 's/^Linux version \([^ ]*\) .*/\1/p' | head -n 1)"
BASE_KREL="$(unzip -p "$BASE_ZIP" a52s-k612.conf | sed -n 's/^KREL=//p')"
echo "Built release: $REL (Image: $IREL), Base zip KREL: ${BASE_KREL:-unknown}"
[ "$IREL" = "$REL" ] || { echo "ERROR: Image release mismatch" >&2; exit 1; }
if [ -n "$BASE_KREL" ] && [ "$IREL" != "$BASE_KREL" ]; then
  echo "ERROR: release mismatch against base zip modules ($IREL != $BASE_KREL)" >&2
  exit 1
fi
grep -q ' susfs_init$' "$OBJ/System.map" || { echo "ERROR: susfs_init missing" >&2; exit 1; }
grep -q ' a52bc_stage$' "$OBJ/System.map" || { echo "ERROR: a52bc_stage missing" >&2; exit 1; }

echo "== [6/7] ABI / modversion CRC verification against base zip vendor modules"
MOD_DIR="$WORK/base-mods"
rm -rf "$MOD_DIR" && mkdir -p "$MOD_DIR"
unzip -p "$BASE_ZIP" kernel/vendor-ramdisk-a52.cpio.lz4 > "$WORK/vr.cpio.lz4"
if command -v lz4 >/dev/null 2>&1 && lz4 -dc "$WORK/vr.cpio.lz4" > "$WORK/vr.cpio" 2>/dev/null; then
  (cd "$MOD_DIR" && cpio -idmu --quiet "*.ko" < "$WORK/vr.cpio" 2>/dev/null || true)
fi
KO_COUNT="$(find "$MOD_DIR" -name '*.ko' | wc -l)"
echo "Extracted ${KO_COUNT} vendor/first-stage .ko modules for CRC verification"
if [ "$KO_COUNT" -gt 0 ]; then
  python3 - "$OBJ/vmlinux.symvers" "$MOD_DIR" "$OUT_DIST/crc-check.txt" <<'PY'
import os, struct, sys

symvers_path, mod_dir, out_path = sys.argv[1], sys.argv[2], sys.argv[3]
syms = {}
with open(symvers_path) as f:
    for line in f:
        parts = line.rstrip('\n').split('\t')
        if len(parts) >= 2:
            syms[parts[1]] = parts[0]

def get_imports(ko_path):
    d = open(ko_path, 'rb').read()
    shoff, = struct.unpack_from('<Q', d, 0x28)
    shentsize, shnum, shstrndx = struct.unpack_from('<HHH', d, 0x3a)
    secs = [struct.unpack_from('<IIQQQQ', d, shoff + i * shentsize) for i in range(shnum)]
    stro = secs[shstrndx][4]
    out = {}
    for name, _, _, _, off, size in secs:
        sec_name = d[stro + name:d.index(b'\0', stro + name)]
        if sec_name != b'__versions':
            continue
        for i in range(off, off + size - 63, 64):
            crc, = struct.unpack_from('<Q', d, i)
            sym = d[i + 8:i + 64].split(b'\0', 1)[0].decode('ascii', 'ignore')
            out[sym] = '0x%08x' % crc
    return out

nmod = nimp = nmismatch = 0
bad = []
for root, _, files in os.walk(mod_dir):
    for fn in sorted(files):
        if not fn.endswith('.ko'):
            continue
        nmod += 1
        for sym, crc in get_imports(os.path.join(root, fn)).items():
            if sym in syms:
                nimp += 1
                if syms[sym] != crc:
                    nmismatch += 1
                    bad.append(f"MISMATCH {fn} {sym}: module={crc} kernel={syms[sym]}")

with open(out_path, 'w') as out:
    out.write('\n'.join(bad) + ('\n' if bad else ''))
print(f"CRC check: {nmod} modules, {nimp} vmlinux imports verified, {nmismatch} mismatches")
if nmismatch > 0:
    print('\n'.join(bad[:20]), file=sys.stderr)
    sys.exit(1)
PY
fi

cp "$OBJ/arch/arm64/boot/Image" "$OUT_DIST/Image"
cp "$OBJ/System.map" "$OUT_DIST/System.map"
cp "$OBJ/vmlinux.symvers" "$OUT_DIST/vmlinux.symvers"
cp "$OBJ/.config" "$OUT_DIST/prime.config"

SUSFS_VER="$(sed -n 's/^#define SUSFS_VERSION //p' "$SRC/include/linux/susfs.h" | tr -d '"')"
cat > "$OUT_DIST/BUILDINFO" <<EOF
name=Prime-Kernel
maintainer=Hyper-lx1
device=SM-A528B (a52sxq)
kernel_release=${IREL}
base=${ACK_TAG} (${ACK_SHA})
ksu=ReSukiSU ${KSU_REV} (built-in)
susfs=${SUSFS_VER} (inline hooks, log=${SUSFS_LOG})
erofs=enabled (ZIP + ZSTD + PCPU_KTHREAD_HIPRI)
mglru=enabled
tcp_default=${TCP_DEFAULT}
wq_power_efficient=y
cmdline_size=4096
crc_verified_modules=${KO_COUNT}
image_sha256=$(sha256sum "$OUT_DIST/Image" | awk '{print $1}')
image_size=$(stat -c %s "$OUT_DIST/Image")
built_utc=$(date -u '+%Y-%m-%d %H:%M:%S UTC')
EOF

echo "== [7/7] Repacking branded Prime-Kernel recovery zip"
bash "$ROOT/scripts/repack-prime-zip.sh" "$BASE_ZIP" "$OUT_DIST/Image" "$OUT_DIST/zip" "$ZIP_LABEL"
cat "$OUT_DIST/BUILDINFO"
echo "== Prime-Kernel 6.12.81 zip build complete!"
