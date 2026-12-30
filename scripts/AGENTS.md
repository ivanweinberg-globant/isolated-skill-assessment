# Script instructions

Scripts are safety-critical inspection tooling. Preserve cross-platform behavior and the no-extract/no-execute default.

- POSIX scripts must remain portable `/bin/sh`; do not add Bash-only syntax, arrays, process substitution, or shell-specific flags.
- Use `set -eu`, resolve paths relative to the script location, and use the existing helpers in `scripts/lib.sh` where applicable.
- Keep the CLI convention of `--archive PATH`, `--out DIR`, and `-h|--help` for inspection commands unless a documented compatibility reason requires otherwise.
- Every POSIX inspection capability needs a PowerShell equivalent or an explicit documented limitation.
- Never execute archive contents. Listing, hashing, and metadata parsing must not install dependencies from the archive.
- Use secure temporary paths with cleanup traps; do not create predictable temporary files in `/tmp` when an output directory or `TMPDIR` can be used.
- Validate archive paths, traversal names, absolute paths, drive-letter paths, and symlink entries before extraction or copying output.
- Report actual exit status, tool versions, extraction state, and limitations; do not emit hard-coded success or isolation claims.
- Keep evidence output outside the repository or under ignored paths. Do not add archives, extracted trees, scanner caches, or secrets to fixtures.
- Run `./scripts/self-check.sh` after script changes. The self-check must remain archive-free and must not execute hostile content.
