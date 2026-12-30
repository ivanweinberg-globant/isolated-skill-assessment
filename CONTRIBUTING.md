# Contributing

## Safety

- Do not commit untrusted archives, extracted trees, VM disks, or scanner caches.
- Do not add sample malware that executes on clone or install.
- Do not weaken the "no host extract / no host execute" default.
- Do not add installers that curl-pipe to bash as root.

## Tests

CI and local checks must lint scripts and validate templates. They must
**never** execute a sample hostile ZIP.

```sh
./scripts/self-check.sh
```

## Pull requests

- Keep changes scoped.
- Update `CHANGELOG.md`.
- Preserve attribution in `AUTHORS` and `NOTICE`.
- Add a "Made with CODA" note only if you open a PR from this environment.
