# Changelog

All notable changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Coda skill `evidence-sanitizer`: checks evidence-pack material (Coda
  transcripts, notes, reports) against the six confidentiality boxes (PII,
  credentials, links, dates, client/project names, repository names).
- `scripts/export-transcript.sh` / `export-transcript.ps1`: read-only export
  of Coda session transcripts from `~/.coda/coda.db` to Markdown (node
  `node:sqlite` engine with `sqlite3` CLI fallback; the PowerShell version
  requires the `sqlite3` CLI).
- `scripts/confidentiality-check.sh` / `confidentiality-check.ps1`: six-category
  scan with optional watchlist; writes `confidentiality-report.md` under
  `work/confidentiality/`. The script never declares a file safe to share.
- `fixtures/watchlist.example` and `fixtures/confidentiality-sample.md` for
  testing the confidentiality check.
- `self-check.sh` now verifies the new files, the `evidence-sanitizer`
  frontmatter, and that no `work/` path is tracked by git.

## [0.1.0] - 2026-11-24

### Added

- Initial repository for isolated assessment of untrusted skill archives.
- Coda skill `isolated-skill-assessment`.
- POSIX and PowerShell inspect scripts (hash + ZIP listing, no extract by default).
- Rootless Podman inspector image and runner.
- Disposable VM runner (QEMU when available; documented libvirt/Vagrant fallback).
- Windows Sandbox `.wsb` template.
- Evidence-pack templates and AI Fluency Level 4 mapping.
- Platform-agnostic installers for the Coda skill.
- Attribution for Ivan Weinberg `<ivan.weinberg@globant.com>` and Glob.AI Router.

### Security

- Default path refuses host extraction and host execution.
- `.gitignore` excludes archives, VM disks, evidence, and secrets.
