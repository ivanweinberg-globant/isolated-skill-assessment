#!/usr/bin/env sh
# Lint structure of this repo. Never executes an untrusted ZIP.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
fail=0

need() {
  if [ ! -e "$ROOT/$1" ]; then
    echo "MISSING $1"
    fail=1
  else
    echo "ok $1"
  fi
}

need "README.md"
need "CHANGELOG.md"
need "AGENTS.md"
need "AUTHORS"
need "NOTICE"
need "LICENSE"
need ".coda/skills/isolated-skill-assessment/SKILL.md"
need "install/install.sh"
need "install/install.ps1"
need "scripts/inspect.sh"
need "scripts/inspect.ps1"
need "isolation/podman/run-inspect.sh"
need "isolation/podman/Containerfile"
need "isolation/disposable-vm/run-inspect.sh"
need "isolation/windows-sandbox/assess.wsb.template"
need "templates/evidence-pack/00-provenance.md"
need "docs/debian-sync.md"
need "scripts/export-transcript.sh"
need "scripts/export-transcript.ps1"
need "scripts/confidentiality-check.sh"
need "scripts/confidentiality-check.ps1"
need ".coda/skills/evidence-sanitizer/SKILL.md"
need "fixtures/watchlist.example"
need "fixtures/confidentiality-sample.md"

# Frontmatter sanity
if ! grep -q '^name: isolated-skill-assessment$' "$ROOT/.coda/skills/isolated-skill-assessment/SKILL.md"; then
  echo "SKILL.md name field missing or wrong"
  fail=1
fi
if ! grep -q '^name: evidence-sanitizer$' "$ROOT/.coda/skills/evidence-sanitizer/SKILL.md"; then
  echo "evidence-sanitizer SKILL.md name field missing or wrong"
  fail=1
fi

# No tracked work/ paths (transcripts and reports are local-only)
if command -v git >/dev/null 2>&1 && git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
  if git -C "$ROOT" ls-files --error-unmatch -- 'work/*' >/dev/null 2>&1; then
    echo "tracked work/ path found — refuse"
    fail=1
  fi
fi

# No committed archives
if find "$ROOT" -type f \( -name '*.zip' -o -name '*.tgz' -o -name '*.qcow2' \) \
    ! -path '*/.git/*' | grep -q .; then
  echo "committed archive or disk image found — refuse"
  fail=1
fi

if [ "$fail" -ne 0 ]; then
  echo "self-check FAILED"
  exit 1
fi
echo "self-check OK"
