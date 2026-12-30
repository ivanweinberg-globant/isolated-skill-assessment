# Isolation backends

Read this only when choosing an adapter.

| Backend | Script / template | Host |
| --- | --- | --- |
| Windows Sandbox | `isolation/windows-sandbox/assess.wsb.template` | Windows |
| Hyper-V | `isolation/hyperv/README.md` | Windows |
| VirtualBox | `isolation/virtualbox/README.md` | Windows / Linux / macOS |
| Rootless Podman | `isolation/podman/run-inspect.sh` | Linux / WSL Debian |
| Disposable VM | `isolation/disposable-vm/run-inspect.sh` | Linux / WSL Debian |

Missing backend = limitation in `06-limitations.md`. Never "fix" that by extracting on the host.
