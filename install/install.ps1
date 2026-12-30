# Install the isolated-skill-assessment Coda skill into the user skill directory.
# Usage: .\install\install.ps1 [-Dest DIR]
[CmdletBinding()]
param(
    [string]$Dest = (Join-Path $env:USERPROFILE ".coda\skills\isolated-skill-assessment")
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$Src = Join-Path $RepoRoot ".coda\skills\isolated-skill-assessment"
$SkillFile = Join-Path $Src "SKILL.md"

if (-not (Test-Path -LiteralPath $SkillFile)) {
    throw "skill source missing: $SkillFile"
}

New-Item -ItemType Directory -Force -Path $Dest | Out-Null
Copy-Item -LiteralPath (Join-Path $Src "*") -Destination $Dest -Recurse -Force
Write-Host "Installed skill to: $Dest"
Write-Host "In Coda, run: /skills refresh"
Write-Host "Then invoke: /isolated-skill-assessment"
