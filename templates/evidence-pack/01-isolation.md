# Isolation

- Backend used:
- Backend rank attempted (Sandbox / Hyper-V / VirtualBox / Podman / disposable VM):
- Networking: off / allowlisted / on
- Reason networking was enabled (if not off):
- Host `Downloads` mounted: **no**
- Host `$HOME` mounted: **no**
- Credentials / tokens / browser profile provided: **no**
- Environment discarded after the run: yes / no
- Fresh environment used for runtime (separate from SAST): yes / no / n/a

## Controls

| Control | Applied |
| --- | --- |
| Copy-only transfer of the archive | |
| Read-only mapping of quarantine (Windows Sandbox) | |
| Rootless + `--network=none` + `--cap-drop ALL` (Podman) | |
| No NIC (disposable VM) | |
| Snapshot / non-persistent disk | |
