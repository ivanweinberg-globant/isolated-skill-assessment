#!/usr/bin/env sh
# Stronger Linux isolation than a container: boot a short-lived QEMU VM if present.
# Never extracts on the durable host. Does not mount $HOME or Downloads.
# Usage: ./isolation/disposable-vm/run-inspect.sh --archive PATH --out DIR
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)
ARCHIVE=""
OUT=""
HYPERVISOR=${ISA_VM_HYPERVISOR:-qemu}

while [ $# -gt 0 ]; do
  case "$1" in
    --archive) ARCHIVE=${2:?}; shift 2 ;;
    --out) OUT=${2:?}; shift 2 ;;
    --hypervisor) HYPERVISOR=${2:?}; shift 2 ;;
    -h|--help)
      echo "Usage: $0 --archive PATH --out DIR [--hypervisor qemu|virsh|vagrant]"
      exit 0
      ;;
    *) echo "error: unknown argument: $1" >&2; exit 1 ;;
  esac
done

[ -n "$ARCHIVE" ] || { echo "error: --archive is required" >&2; exit 1; }
[ -n "$OUT" ] || { echo "error: --out is required" >&2; exit 1; }
[ -f "$ARCHIVE" ] || { echo "error: archive not found: $ARCHIVE" >&2; exit 1; }

mkdir -p "$OUT"
STAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
REPORT="$OUT/disposable-vm-status.md"

have() { command -v "$1" >/dev/null 2>&1; }

write_blocked() {
  reason=$1
  {
    echo "# Disposable VM status"
    echo
    echo "- Time (UTC): \`$STAMP\`"
    echo "- Hypervisor requested: \`$HYPERVISOR\`"
    echo "- Result: **blocked**"
    echo "- Reason: $reason"
    echo "- Host extract performed: **no**"
    echo "- Host execute performed: **no**"
    echo
    echo "Record this as a limitation in \`06-limitations.md\`."
    echo "Do not fall back to extracting the archive on the durable host."
  } >"$REPORT"
  echo "$reason" >&2
}

# Always produce isolation notes so the evidence pack is honest.
{
  echo "# Isolation"
  echo
  echo "- Backend requested: disposable VM (\`$HYPERVISOR\`)"
  echo "- Network: off (required)"
  echo "- Host Downloads mounted: no"
  echo "- Extracted on durable host: no"
} >"$OUT/01-isolation.md"

case "$HYPERVISOR" in
  qemu)
    if ! have qemu-system-x86_64; then
      write_blocked "qemu-system-x86_64 not installed"
      exit 2
    fi
    if [ -z "${ISA_VM_IMAGE:-}" ] || [ ! -f "${ISA_VM_IMAGE:-}" ]; then
      write_blocked "ISA_VM_IMAGE is unset or missing. Point it at a disposable qcow2 you built yourself. This repo does not download a guest image."
      exit 2
    fi
    ;;
  virsh)
    if ! have virsh; then
      write_blocked "virsh not installed"
      exit 2
    fi
    write_blocked "libvirt guest profile is documented in isolation/disposable-vm/README.md; no default domain is shipped."
    exit 2
    ;;
  vagrant)
    if ! have vagrant; then
      write_blocked "vagrant not installed"
      exit 2
    fi
    write_blocked "No default Vagrantfile box is shipped (boxes are large and trusted-base dependent). See isolation/disposable-vm/README.md."
    exit 2
    ;;
  *)
    write_blocked "unknown hypervisor: $HYPERVISOR"
    exit 2
    ;;
esac

# QEMU path: boot the user-supplied image with the archive on a throwaway 9p/virtfs
# share that contains ONLY the copy. No $HOME. No Downloads.
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/isa-vm.XXXXXX")
cleanup() { rm -rf "$STAGE"; }
trap cleanup EXIT INT TERM
mkdir -p "$STAGE/in" "$STAGE/out"
cp -p -- "$ARCHIVE" "$STAGE/in/archive.zip"
cp -p -- "$REPO_ROOT/scripts/inspect.sh" "$STAGE/in/inspect.sh"
cp -p -- "$REPO_ROOT/scripts/lib.sh" "$STAGE/in/lib.sh"

# Snapshot the supplied disk so the original image is never dirtied.
SNAP="$STAGE/guest.qcow2"
qemu-img create -f qcow2 -b "$ISA_VM_IMAGE" -F qcow2 "$SNAP"

# Headless, no network device, limited RAM. Guest must already contain unzip/python.
# The guest is expected to run /share/in/inspect.sh via its own cloud-init/ready script.
# If it does not, we still refuse to inspect on the host.
timeout 180 qemu-system-x86_64 \
  -name isa-disposable \
  -machine accel=kvm:tcg \
  -m 1024 \
  -smp 1 \
  -display none \
  -nic none \
  -drive file="$SNAP",if=virtio,format=qcow2 \
  -fsdev local,id=fsdev0,path="$STAGE",security_model=mapped-xattr \
  -device virtio-9p-pci,fsdev=fsdev0,mount_tag=isashare \
  -serial file:"$STAGE/serial.log" \
  || true

if [ -f "$STAGE/out/00-provenance.md" ]; then
  cp -a "$STAGE/out/." "$OUT/"
  echo "disposable VM produced evidence in $OUT"
  exit 0
fi

{
  echo "# Disposable VM status"
  echo
  echo "- Time (UTC): \`$STAMP\`"
  echo "- Hypervisor: qemu"
  echo "- Result: **no guest output**"
  echo "- Serial log: captured if present"
  echo "- Host extract performed: **no**"
  echo
  echo "The guest image must mount tag \`isashare\` and run \`/share/in/inspect.sh\`."
} >"$REPORT"
if [ -f "$STAGE/serial.log" ]; then
  cp "$STAGE/serial.log" "$OUT/disposable-vm-serial.log"
fi
exit 2
