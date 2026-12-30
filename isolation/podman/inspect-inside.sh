#!/bin/sh
# Runs inside the rootless inspector container. Does not execute archive contents.
set -eu

ARCHIVE=${ISA_ARCHIVE_INSIDE:-/work/in/archive.zip}
OUT=${ISA_OUT_INSIDE:-/work/out}
EXTRACT=${ISA_EXTRACT:-0}

if [ ! -f "$ARCHIVE" ]; then
  echo "error: archive not found inside container: $ARCHIVE" >&2
  exit 1
fi

mkdir -p "$OUT"
HASH=$(sha256sum "$ARCHIVE" | awk '{print $1}')
SIZE=$(stat -c %s "$ARCHIVE")
STAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

{
  echo "{"
  echo "  \"backend\": \"podman-rootless\","
  echo "  \"sha256\": \"$HASH\","
  echo "  \"bytes\": $SIZE,"
  echo "  \"inspectedAtUtc\": \"$STAMP\","
  echo "  \"extracted\": false,"
  echo "  \"executed\": false"
  echo "}"
} >"$OUT/podman-metadata.json"

{
  echo "# Podman archive inventory (listing only)"
  echo "# sha256: $HASH"
  echo "# listedAtUtc: $STAMP"
} >"$OUT/podman-inventory.txt"

unzip -l "$ARCHIVE" >>"$OUT/podman-inventory.txt"

if unzip -Z1 "$ARCHIVE" >"$OUT/podman-names.txt" 2>/dev/null; then
  : 
else
  python3 - "$ARCHIVE" >"$OUT/podman-names.txt" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as zf:
    for name in zf.namelist():
        print(name)
PY
fi

DANGEROUS=0
while IFS= read -r entry; do
  case "$entry" in
    /*|..|../*|*/..|*/../*)
      echo "DANGEROUS_PATH $entry" >>"$OUT/podman-inventory.txt"
      DANGEROUS=1
      ;;
  esac
done <"$OUT/podman-names.txt"

if [ "$EXTRACT" = "1" ]; then
  if [ "$DANGEROUS" -ne 0 ]; then
    echo "refusing extract: dangerous paths present" >"$OUT/podman-extract.txt"
    exit 2
  fi
  mkdir -p "$OUT/extracted"
  unzip -qq -d "$OUT/extracted" "$ARCHIVE"
  echo "extracted=true (inside container only)" >"$OUT/podman-extract.txt"
else
  echo "extracted=false" >"$OUT/podman-extract.txt"
fi

echo "sha256=$HASH"
echo "dangerous_paths=$DANGEROUS"
echo "executed=false"
