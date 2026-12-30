Got it — that's already step 3 of the plan (renaming `master` → `main` before the first commit), so I'll just make it explicit in the acceptance checklist.

# Initial commit and push of isolated-skill-assessment to GitHub

## Context
The repo at `C:\Users\ivan.weinberg\repos\globant\isolated-skill-assessment` is a fresh git repo: branch `master`, **zero commits**, **no remote**, no stash. All 59 files (README, AGENTS.md, `scripts/`, `isolation/`, `install/`, `templates/`, `docs/`, `.coda/skills/`, etc.) are untracked.

State verified:
- `.gitignore` already excludes archives (`*.zip`, `*.tgz`, `*.qcow2`), `evidence/`, `quarantine/`, and secrets (`.env`, `*.pem`, `*.key`) — a secret-pattern grep found only documentation references, no real credentials.
- `scripts/self-check.sh` is the repo's only defined validation (per `AGENTS.md`); it checks required files, SKILL.md frontmatter, and refuses committed archives.
- Git identity could not be verified (read-only mode blocked `git config`), so the commit may fail if no `user.name`/`user.email` is set.
- **HEAD/branch (per your message):** HEAD currently points at `master`; it must end up on `main`.
- **Remote (per your message):** `https://github.com/ivanweinberg-globant/isolated-skill-assessment`.

## Steps
1. **Verify git identity**: `git config user.name` / `user.email` (local, then global). If unset, set repo-local identity to `Ivan Weinberg <358859059+ivanweinberg-globant@users.noreply.github.com>` (matches `AUTHORS` and `README.md`).
2. **Run the self-check**: `./scripts/self-check.sh` — must print `self-check OK` and exit 0 before anything is committed.
3. **Rename branch** `master` → `main` via `git branch -m main` (safe: no commits exist yet; this moves HEAD to `refs/heads/main`).
4. **Stage and audit**: `git add -A`, then `git status --short` to confirm the staged set contains no `*.zip`/`*.tgz`/`*.qcow2`, no `evidence/`, no `.env` (only `.env.example`).
5. **Create the initial commit** with a descriptive message (e.g. "Initial commit: isolated skill assessment tooling, skill, and evidence templates") ending with the `Co-Authored-By: CODA <coda@globant.com>` trailer and the LLM model being used (currently set to Qwen3.8-27B  via Globant Llms)
6. **Add the remote**: `git remote add origin https://github.com/ivanweinberg-globant/isolated-skill-assessment`.
7. **Push**: `git push -u origin main`.

## Acceptance
- [ ] `./scripts/self-check.sh` exits 0 and prints `self-check OK`.
- [ ] `git symbolic-ref HEAD` prints `refs/heads/main` (HEAD is on `main`).
- [ ] `git branch --show-current` prints `main`.
- [ ] `git log --oneline` shows exactly one commit; `git status` is clean (no untracked, no modified).
- [ ] `git show --stat HEAD` contains no `*.zip`, `*.tgz`, `*.qcow2`, `evidence/`, or `.env` entries.
- [ ] `git remote -v` shows `origin` pointing at `https://github.com/ivanweinberg-globant/isolated-skill-assessment`.
- [ ] `git branch -vv` shows `main` tracking `origin/main` (push succeeded).

## Risks
- **Git identity unset** → commit fails; mitigated by step 1 (repo-local identity, no global change).
- **Authentication** → pushing to GitHub over HTTPS needs a token or credential helper configured on this machine; if the push prompts or fails, the fallback is an SSH remote (`git@github.com:ivanweinberg-globant/isolated-skill-assessment.git`) if an SSH key is set up.
- **Remote repo already exists with content** → if the GitHub repo was created with a README or default branch, the push will be rejected as non-fast-forward; in that case we'd fetch and reconcile before pushing (would be flagged, not force-pushed).
- **Self-check failure** → if any required file is missing, fix the gap before committing rather than bypassing the check.
