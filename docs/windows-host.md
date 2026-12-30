# Windows host (this Coda session)

The Coda `bash` tool on this machine is wired to WSL and currently reports
that the *default* WSL launcher has no distribution. Do not install WSL to
unblock Coda.

Use PowerShell locally:

```powershell
cd $env:USERPROFILE\repos\isolated-skill-assessment
.\scripts\inspect.ps1 `
  -ArchivePath $env:USERPROFILE\skill-quarantine\ai-fluency-evidence-pack.zip `
  -OutDir .\evidence
```

Then copy the repo and a ZIP **copy** into Debian (`docs/debian-sync.md`) for
rootless Podman and the disposable-VM adapter.
