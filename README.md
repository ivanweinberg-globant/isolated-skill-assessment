# isolated-skill-assessment

Assess an untrusted Coda / Skills Harbor skill archive **without executing it on the host**.

The workflow records provenance, lists the archive safely, runs static checks, optionally runs
behavioral analysis inside a disposable environment, and writes an AI Fluency Level 4
evidence pack.

## Author

- Ivan Weinberg `<ivan.weinberg@globant.com>`
- Organization: Globant
- Design session model ID: Glob.AI Router `glob-ai-router/auto-router`
  (a gateway / catalog entry, not a concrete downstream LLM)

## Threat model in one paragraph

Treat every downloaded skill ZIP as hostile. Do not extract or run it on a
durable workstation. Copy it into a disposable environment, inspect the
archive listing first, hash everything, then decide whether a fresh
environment is warranted for runtime tests. Never mount `Downloads`, never
pass host credentials, and never enable networking unless a specific scan
requires it.

## Isolation preference

| Rank | Backend | Use when |
| --- | --- | --- |
| 1 | Windows Sandbox | Windows host, feature enabled |
| 2 | Hyper-V disposable VM | Sandbox blocked, Hyper-V available |
| 3 | VirtualBox disposable VM | No Hyper-V / Sandbox |
| 4 | Rootless Podman | Linux / WSL Debian, or Linux-shaped artifacts |
| 5 | QEMU / libvirt disposable VM | Stronger Linux isolation than a container |

This repository is **platform-aware**, not pretend-identical. Hashing,
inventory, and evidence generation are shared. Isolation is an adapter.

## Quick start (do this on the analysis host)

```sh
# From a WSL Debian or Linux shell — never extract on the Windows host
mkdir -p "$HOME/repos"
# see docs/debian-sync.md for the Windows → Debian copy
cd "$HOME/repos/isolated-skill-assessment"

# 1. Hash and list only (no extract, no execute)
./scripts/inspect.sh --archive /path/to/ai-fluency-evidence-pack.zip --out ./evidence

# 2. Rootless Podman static inspector (no host mount of Downloads)
./isolation/podman/run-inspect.sh --archive /path/to/ai-fluency-evidence-pack.zip --out ./evidence

# 3. Optional disposable VM (QEMU if present)
./isolation/disposable-vm/run-inspect.sh --archive /path/to/ai-fluency-evidence-pack.zip --out ./evidence
```

Windows PowerShell equivalents live next to the POSIX scripts:

```powershell
.\scripts\inspect.ps1 -ArchivePath C:\Users\ivan.weinberg\skill-quarantine\ai-fluency-evidence-pack.zip -OutDir .\evidence
```

## Install the Coda skill

```sh
./install/install.sh          # Linux / macOS / WSL
.\install\install.ps1         # Windows PowerShell
```

Then in Coda: `/skills refresh` and invoke `/isolated-skill-assessment`.

A second skill, `evidence-sanitizer`, exports Coda session transcripts
(`scripts/export-transcript.sh`) and checks evidence-pack material against the
six confidentiality boxes (`scripts/confidentiality-check.sh`) before it is
shared.

## What this repo will not do

- Extract or execute an untrusted ZIP on the durable host
- Mount `$HOME/Downloads` into a container or VM
- Install WSL, Podman, QEMU, or Windows features for you
- Guess Glob.AI's concrete upstream model
- Commit scanner caches, extracted malware, or secrets

## Repository layout

```
.coda/skills/isolated-skill-assessment/   Coda skill
install/                                  platform installers
scripts/                                  hash + zip list + evidence helpers
isolation/                                sandbox / podman / vm adapters
templates/evidence-pack/                  report skeletons
docs/                                     threat model, Debian sync, fluency map
```

## License

MIT. See `LICENSE`, `NOTICE`, and `AUTHORS`.
