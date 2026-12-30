# Hyper-V fallback (Windows)

Use when Windows Sandbox is unavailable but Hyper-V is installed.

1. Create a Generation 2 VM with a clean Windows or Linux guest.
2. Disable the virtual NIC for the first pass.
3. Use a checkpoint before copying the ZIP in.
4. Copy **only** the archive (ISO, `Copy-VMFile`, or a dedicated VHDX).
   Do not share the host `Downloads` folder.
5. List, then extract inside the guest.
6. Restore the checkpoint or delete the VM.

This repo does not ship Unattend.xml or a guest image.
