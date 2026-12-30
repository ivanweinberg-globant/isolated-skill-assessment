#!/usr/bin/env sh
# Hash an untrusted archive and list ZIP entries. Does NOT extract or execute.
# Usage: ./scripts/inspect.sh --archive PATH --out DIR
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

ARCHIVE=""
OUT=""

while [ $# -gt 0 ]; do
  case "$1" in
    --archive)
      ARCHIVE=${2:?}
      shift 2
      ;;
    --out)
      OUT=${2:?}
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 --archive PATH --out DIR"
      echo "Hashes the archive and lists ZIP entries. Never extracts."
      exit 0
      ;;
    *)
      isa_die "unknown argument: $1"
      ;;
  esac
done

[ -n "$ARCHIVE" ] || isa_die "--archive is required"
[ -n "$OUT" ] || isa_die "--out is required"
[ -f "$ARCHIVE" ] || isa_die "archive not found: $ARCHIVE"

mkdir -p "$OUT"
ABS_ARCHIVE=$(CDPATH= cd -- "$(dirname -- "$ARCHIVE")" && pwd)/$(basename -- "$ARCHIVE")
HASH=$(isa_sha256 "$ABS_ARCHIVE")
SIZE=$(isa_file_size "$ABS_ARCHIVE")
STAMP=$(isa_iso8601)
NAME=$(basename -- "$ABS_ARCHIVE")

META="$OUT/metadata.json"
INV="$OUT/archive-inventory.txt"
HASHES="$OUT/hashes.json"
PROV="$OUT/00-provenance.md"

{
  echo "{"
  echo "  \"path\": $(printf '%s' "$ABS_ARCHIVE" | sed 's/\\/\\\\/g; s/"/\\"/g; s/.*/"&"/'),"
  echo "  \"name\": $(printf '%s' "$NAME" | sed 's/"/\\"/g; s/.*/"&"/'),"
  echo "  \"sha256\": \"$HASH\","
  echo "  \"bytes\": $SIZE,"
  echo "  \"inspectedAtUtc\": \"$STAMP\","
  echo "  \"extracted\": false,"
  echo "  \"executed\": false"
  echo "}"
} >"$META"

{
  echo "{"
  echo "  \"algorithm\": \"SHA-256\","
  echo "  \"digest\": \"$HASH\","
  echo "  \"file\": $(printf '%s' "$ABS_ARCHIVE" | sed 's/\\/\\\\/g; s/"/\\"/g; s/.*/"&"/')"
  echo "}"
} >"$HASHES"

{
  echo "# Archive inventory (listing only)"
  echo "# source: $ABS_ARCHIVE"
  echo "# sha256: $HASH"
  echo "# listedAtUtc: $STAMP"
  echo "# extracted: false"
} >"$INV"

DANGEROUS=0
if command -v unzip >/dev/null 2>&1; then
  unzip -l "$ABS_ARCHIVE" >>"$INV" || isa_die "unzip -l failed"
  # Flag suspicious names from the listing (best-effort; unzip -Z1 if available).
  if unzip -Z1 "$ABS_ARCHIVE" >/tmp/isa-zip-names.$$ 2>/dev/null; then
    while IFS= read -r entry; do
      if isa_is_dangerous_zip_path "$entry"; then
        echo "DANGEROUS_PATH $entry" >>"$INV"
        DANGEROUS=1
      fi
    done </tmp/isa-zip-names.$$
    rm -f /tmp/isa-zip-names.$$
  fi
elif command -v bsdtar >/dev/null 2>&1; then
  bsdtar -tf "$ABS_ARCHIVE" >>"$INV" || isa_die "bsdtar -tf failed"
elif command -v python3 >/dev/null 2>&1; then
  python3 - "$ABS_ARCHIVE" >>"$INV" <<'PY'
import sys, zipfile
path = sys.argv[1]
with zipfile.ZipFile(path) as zf:
    for info in zf.infolist():
        print(f"{info.file_size:10d}  {info.filename}")
PY
else
  isa_die "need unzip, bsdtar, or python3 to list the archive"
fi

{
  echo "# Provenance"
  echo
  echo "- Archive: \`$ABS_ARCHIVE\`"
  echo "- SHA-256: \`$HASH\`"
  echo "- Size (bytes): \`$SIZE\`"
  echo "- Inspected (UTC): \`$STAMP\`"
  echo "- Extracted on this host: **no**"
  echo "- Executed on this host: **no**"
  echo "- Dangerous path names flagged: \`$DANGEROUS\`"
} >"$PROV"

echo "wrote $META"
echo "wrote $HASHES"
echo "wrote $INV"
echo "wrote $PROV"
echo "sha256=$HASH"
echo "dangerous_paths=$DANGEROUS"
echo "extracted=false"
echo "executed=false"
