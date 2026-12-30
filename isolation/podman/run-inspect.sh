#!/usr/bin/env sh
# Copy an archive into a rootless Podman container and list it.
# Does not bind-mount Downloads or $HOME. Networking off by default.
# Usage: ./isolation/podman/run-inspect.sh --archive PATH --out DIR [--extract]
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)
IMAGE=${ISA_PODMAN_IMAGE:-localhost/isa-inspector:local}
EXTRACT=0
ARCHIVE=""
OUT=""

while [ $# -gt 0 ]; do
  case "$1" in
    --archive) ARCHIVE=${2:?}; shift 2 ;;
    --out) OUT=${2:?}; shift 2 ;;
    --extract) EXTRACT=1; shift ;;
    -h|--help)
      echo "Usage: $0 --archive PATH --out DIR [--extract]"
      exit 0
      ;;
    *) echo "error: unknown argument: $1" >&2; exit 1 ;;
  esac
done

[ -n "$ARCHIVE" ] || { echo "error: --archive is required" >&2; exit 1; }
[ -n "$OUT" ] || { echo "error: --out is required" >&2; exit 1; }
[ -f "$ARCHIVE" ] || { echo "error: archive not found: $ARCHIVE" >&2; exit 1; }

if ! command -v podman >/dev/null 2>&1; then
  echo "error: podman not found. Record this as a limitation; do not extract on the host." >&2
  exit 1
fi

mkdir -p "$OUT"
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/isa-podman.XXXXXX")
cleanup() { rm -rf "$STAGE"; }
trap cleanup EXIT INT TERM

mkdir -p "$STAGE/in" "$STAGE/out"
cp -p -- "$ARCHIVE" "$STAGE/in/archive.zip"

if ! podman image exists "$IMAGE" >/dev/null 2>&1; then
  echo "building $IMAGE (may need network once for debian:bookworm-slim)"
  # Image build is the one step that may need network. Runtime inspect stays isolated.
  podman build -t "$IMAGE" -f "$SCRIPT_DIR/Containerfile" "$REPO_ROOT"
fi

# Runtime: no network, drop caps, no host Downloads mount.
# Only the ephemeral stage directory is bind-mounted.
podman run --rm \
  --name "isa-inspect-$$" \
  --network=none \
  --userns=keep-id \
  --security-opt no-new-privileges \
  --cap-drop ALL \
  --read-only \
  --tmpfs /tmp:rw,noexec,nosuid,size=64m \
  -e ISA_ARCHIVE_INSIDE=/work/in/archive.zip \
  -e ISA_OUT_INSIDE=/work/out \
  -e ISA_EXTRACT="$EXTRACT" \
  -v "$STAGE/in:/work/in:ro,Z" \
  -v "$STAGE/out:/work/out:rw,Z" \
  "$IMAGE"

cp -a "$STAGE/out/." "$OUT/"
{
  echo "# Isolation"
  echo
  echo "- Backend: rootless Podman"
  echo "- Image: \`$IMAGE\`"
  echo "- Network: off"
  echo "- Host Downloads mounted: no"
  echo "- Extracted on durable host: no"
  echo "- Executed archive contents: no"
} >"$OUT/01-isolation.md"

echo "podman inspect complete; evidence copied to $OUT"
