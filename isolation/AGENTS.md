# Isolation adapter instructions

These adapters handle untrusted archives. Preserve the no-host-extract and no-host-execute default in every change.

- Do not bind-mount `Downloads`, `$HOME`, `.git`, credentials, browser profiles, or production data.
- Keep runtime networking disabled by default. Any exception must be explicit, narrowly scoped, and recorded in the evidence pack.
- Transfer only a copy of the archive into the disposable environment; never modify the original.
- Do not claim extraction stayed off the durable host unless the code path enforces that claim. Host-side copies of extracted trees, symlinks, or guest-controlled output violate the default.
- Treat guest/container output as untrusted input. Validate paths and symlinks before copying output back to the host, and do not use guest-written provenance as proof by itself.
- Rootless Podman runtime inspection must retain `--network=none`, `--cap-drop ALL`, `--read-only`, `no-new-privileges`, and restricted temporary storage unless a documented safety reason requires a change.
- Podman image builds may need network only to obtain the base image; the inspection runtime must remain offline. Do not place archives in the build context.
- Disposable VM runs must use a disposable snapshot or disk and no NIC. Missing hypervisor tooling or guest images is a limitation and must not trigger host extraction.
- Windows Sandbox, Hyper-V, and VirtualBox adapters must not map a whole user profile; use a dedicated quarantine folder containing only a copy.
- Keep adapter claims synchronized with actual behavior and update the evidence templates and changelog when controls change.
