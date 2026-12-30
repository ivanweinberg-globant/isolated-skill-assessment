# Threat model

## Asset

An untrusted skill archive (ZIP) that may contain scripts, binaries,
install hooks, prompt-injection text, or nested archives.

## Adversary

Anyone who can publish or tamper with a Skills Harbor / third-party skill,
including a compromised dependency inside the archive.

## What we assume is already lost

- The ZIP may be malware.
- File names may try path traversal.
- `SKILL.md` may instruct an agent to run unsafe commands.
- Lifecycle scripts may run on `npm install` / `pip install`.

## What we will not lose

- Host credentials, SSH keys, browser cookies, cloud tokens
- Durable host filesystem integrity
- Persistent network foothold from the first inspection pass

## Controls

1. Copy, then hash. Never overwrite the original.
2. List before extract.
3. Extract only inside a disposable environment.
4. No `Downloads` / `$HOME` mounts.
5. Network off by default.
6. Fresh environment for any runtime test.
7. Evidence pack records gaps instead of inventing scans.

## Out of scope

- Building a full malware lab
- Automatic remediation of the untrusted skill
- Reverse-engineering Glob.AI's server-side router
