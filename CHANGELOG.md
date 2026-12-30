# Changelog

All notable changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
