#!/usr/bin/env bash
# Repacks a compatible A52s 5G (SM-A528B) 6.12 recovery zip with a Prime-Kernel Image
# and the branded Prime-Kernel ASCII banner installer.
# Usage: repack-prime-zip.sh <base.zip> <new_Image> <out_dir> [label]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BASE_ZIP="${1:?Usage: $0 <base.zip> <new_Image> <out_dir> [label]}"
NEW_IMAGE="${2:?Missing new Image path}"
OUT_DIR="${3:?Missing output dir}"
LABEL="${4:-6.12}"

TWRP_DIR="$ROOT/drivers612/realboot/twrp"
README_SRC="$ROOT/prime/README-PRIME.txt"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/prime-zip.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

echo "== Unpacking base zip: $BASE_ZIP"
unzip -q "$BASE_ZIP" -d "$STAGE/install"

[ -f "$STAGE/install/kernel/Image" ] || { echo "ERROR: base zip has no kernel/Image" >&2; exit 1; }
[ -f "$STAGE/install/bin/a52boot" ] || { echo "ERROR: base zip has no bin/a52boot" >&2; exit 1; }
[ -f "$STAGE/install/a52s-k612.conf" ] || { echo "ERROR: base zip has no a52s-k612.conf" >&2; exit 1; }

echo "== Installing Prime-Kernel Image and branding"
cp "$NEW_IMAGE" "$STAGE/install/kernel/Image"
install -m 0755 "$TWRP_DIR/update-binary" "$STAGE/install/META-INF/com/google/android/update-binary"
install -m 0644 "$TWRP_DIR/updater-script" "$STAGE/install/META-INF/com/google/android/updater-script"
install -m 0644 "$README_SRC" "$STAGE/install/README-TWRP.txt"

KREL="$(strings "$NEW_IMAGE" | sed -n 's/^Linux version \([^ ]*\) .*/\1/p' | head -n 1)"
KREL="${KREL:-$LABEL}"
sed -i "s|^TITLE=.*|TITLE=Prime-Kernel ${LABEL} (${KREL}) - SUSFS + ReSukiSU + EROFS + BBR|" "$STAGE/install/a52s-k612.conf"
if grep -q '^KREL=' "$STAGE/install/a52s-k612.conf"; then
  sed -i "s|^KREL=.*|KREL=${KREL}|" "$STAGE/install/a52s-k612.conf"
fi

echo "== Recomputing payload SHA256SUMS"
(
  cd "$STAGE/install"
  find . -type f ! -path './META-INF/*' ! -name SHA256SUMS | sed 's#^\./##' | LC_ALL=C sort | xargs sha256sum
) > "$STAGE/install.sums"
mv "$STAGE/install.sums" "$STAGE/install/SHA256SUMS"

ZIP_INSTALL="$OUT_DIR/Prime-Kernel-${LABEL}-a52sxq.zip"
echo "== Packing $ZIP_INSTALL"
python3 -I "$TWRP_DIR/detzip.py" "$ZIP_INSTALL" "$STAGE/install"
unzip -tq "$ZIP_INSTALL" >/dev/null

# Also build matching branded restore zip
mkdir -p "$STAGE/restore/META-INF/com/google/android" "$STAGE/restore/META-INF/com/android" "$STAGE/restore/bin"
install -m 0755 "$TWRP_DIR/update-binary" "$STAGE/restore/META-INF/com/google/android/update-binary"
install -m 0644 "$TWRP_DIR/updater-script" "$STAGE/restore/META-INF/com/google/android/updater-script"
printf 'ota-type=BLOCK\npre-device=a52sxq\n' > "$STAGE/restore/META-INF/com/android/metadata"
cp "$STAGE/install/bin/a52boot" "$STAGE/restore/bin/a52boot"
install -m 0644 "$README_SRC" "$STAGE/restore/README-TWRP.txt"

cat > "$STAGE/restore/a52s-k612.conf" <<EOF
MODE=akrestore
TITLE=Prime-Kernel Restore - revert boot/vendor_boot/dtbo from backup
KREL=${KREL}
ADDON=none
NEED_TMP_KB=458752
ICE_RAW=0
EOF

(
  cd "$STAGE/restore"
  find . -type f ! -path './META-INF/*' ! -name SHA256SUMS | sed 's#^\./##' | LC_ALL=C sort | xargs sha256sum
) > "$STAGE/restore.sums"
mv "$STAGE/restore.sums" "$STAGE/restore/SHA256SUMS"

ZIP_RESTORE="$OUT_DIR/Prime-Kernel-Restore-a52sxq.zip"
echo "== Packing $ZIP_RESTORE"
python3 -I "$TWRP_DIR/detzip.py" "$ZIP_RESTORE" "$STAGE/restore"
unzip -tq "$ZIP_RESTORE" >/dev/null

cp "$README_SRC" "$OUT_DIR/README-TWRP.txt"
(cd "$OUT_DIR" && sha256sum "$(basename "$ZIP_INSTALL")" "$(basename "$ZIP_RESTORE")" README-TWRP.txt > SHA256SUMS)
ls -lh "$OUT_DIR"
cat "$OUT_DIR/SHA256SUMS"
