---
name: isolated-skill-assessment
description: Assess untrusted skill ZIPs in Windows Sandbox, Hyper-V, VirtualBox, rootless Podman, or a disposable VM. Use for Skills Harbor, SAST, DAST, quarantine, evidence packs, and hostile archives.
---

# Isolated skill assessment

Treat the archive as hostile. Hash and list it first. Extract and execute only
inside a disposable environment. Write an AI Fluency Level 4 evidence pack.

## Prerequisites

- A copy of the archive in a quarantine folder (not the only original).
- One isolation backend: Windows Sandbox, Hyper-V, VirtualBox, rootless Podman, or a disposable VM.
- This repository checked out (scripts live under `scripts/` and `isolation/`).

## Hard rules

1. Do not extract or execute the archive on the durable host.
2. Do not mount `Downloads`, `$HOME`, or credential directories into a container or VM.
3. Keep networking off unless a named scan requires it; document why.
4. Never use host credentials, tokens, browser profiles, or production data.
5. If the artifact has no network service, write "DAST not applicable" and run behavioral analysis instead.
6. If a backend is missing, record a limitation. Do not silently skip isolation.
7. Do not install WSL or host features unless the user explicitly asks.

## Workflow

### Step 1 — Provenance

1. Confirm the absolute path of the archive copy.
2. Run `scripts/inspect.sh` or `scripts/inspect.ps1` (hash + ZIP listing only).
3. Record SHA-256, size, and last-write time.
**Why this matters:** later reports must prove they assessed this exact file.

### Step 2 — Choose isolation

Prefer this order:

1. Windows Sandbox (`isolation/windows-sandbox/`)
2. Hyper-V disposable VM
3. VirtualBox disposable VM
4. Rootless Podman (`isolation/podman/run-inspect.sh`)
5. Disposable VM (`isolation/disposable-vm/run-inspect.sh`)

On WSL Debian / Linux, start with rootless Podman, then a disposable VM.

**Edge cases:** if no backend is available, stop after listing/hashing and mark runtime analysis as blocked.

### Step 3 — Static inspection inside isolation

1. Copy only the archive into the disposable environment (do not bind-mount the host Downloads folder).
2. List entries before extract. Flag `..`, absolute paths, symlinks, binaries, nested archives.
3. Extract the **copy** only inside the disposable environment.
4. Inventory manifests, lockfiles, scripts, SKILL.md, and entry points.
5. Run secret scan, dependency/lockfile review, and language-appropriate SAST if tools exist.
6. Save tool versions, commands, timestamps, and exit codes under `evidence/`.

### Step 4 — Runtime / DAST only in a fresh environment

1. Discard the static-analysis environment.
2. Start a new one. Enable networking only if required.
3. Use synthetic inputs. Watch processes, files, DNS, listen ports, and persistence.
4. If there is no HTTP/API surface, do not pretend DAST ran.

### Step 5 — Evidence pack

Fill every file in `templates/evidence-pack/`. Link each claim to a hash, command, or report. Sanitize usernames, tokens, and machine names.

## Output format

Write `evidence/` using the templates. Minimum files:

- `00-provenance.md`
- `01-isolation.md`
- `02-inventory.md`
- `03-sast.md`
- `04-runtime.md`
- `05-findings.md`
- `06-limitations.md`
- `07-reflection.md`

## Examples

Input: `~/quarantine/ai-fluency-evidence-pack.zip` on WSL Debian, Podman available.

Expected:

```sh
./scripts/inspect.sh --archive ~/quarantine/ai-fluency-evidence-pack.zip --out ./evidence
./isolation/podman/run-inspect.sh --archive ~/quarantine/ai-fluency-evidence-pack.zip --out ./evidence
./isolation/disposable-vm/run-inspect.sh --archive ~/quarantine/ai-fluency-evidence-pack.zip --out ./evidence
```

Input: archive path missing.

Expected: refuse, print usage, do not scan `$HOME` looking for ZIPs.

## Error handling

| Failure | Recovery |
| --- | --- |
| Archive missing | Stop. Ask for the path. |
| Hash tool missing | Stop. Record limitation. |
| Podman missing | Try disposable VM; else static-list only. |
| VM hypervisor missing | Record limitation; do not fall back to host extract. |
| Nested dangerous paths in ZIP | Do not extract; record finding. |
| User asks to unzip on host | Refuse and point at this skill. |
