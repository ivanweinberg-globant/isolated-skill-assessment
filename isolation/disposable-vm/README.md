# Disposable VM adapter

Use this when a container is not enough: kernel-sharing with the host is
unacceptable, or you need a full guest for Windows-like or Linux-like runtime
tests.

## What this repo ships

- `run-inspect.sh` — driver that **refuses host extract**
- No guest disk image (those are large and trust-sensitive)
- No default Vagrant box name

You bring a disposable `qcow2` (or a libvirt domain, or a Vagrantfile you trust)
via `ISA_VM_IMAGE`.

## QEMU (preferred on WSL Debian / Linux)

```sh
export ISA_VM_IMAGE="$HOME/vms/isa-guest.qcow2"   # your image
./isolation/disposable-vm/run-inspect.sh \
  --archive "$HOME/quarantine/ai-fluency-evidence-pack.zip" \
  --out ./evidence
```

Guest contract:

1. No NIC required (the driver passes `-nic none`).
2. Mount 9p tag `isashare` at `/share`.
3. Run `/share/in/inspect.sh --archive /share/in/archive.zip --out /share/out`.
4. Power off.

If QEMU or the image is missing, the script exits `2` and writes
`disposable-vm-status.md`. That is a **limitation**, not a license to unzip
on the host.

## libvirt / Vagrant

Documented only. No default domain or box is downloaded. Add your own
profile under this directory if you need one; keep disks out of git.
