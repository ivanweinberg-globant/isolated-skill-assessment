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

# Frontmatter sanity
if ! grep -q '^name: isolated-skill-assessment$' "$ROOT/.coda/skills/isolated-skill-assessment/SKILL.md"; then
  echo "SKILL.md name field missing or wrong"
  fail=1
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
