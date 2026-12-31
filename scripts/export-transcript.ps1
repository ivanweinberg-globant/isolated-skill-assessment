# Export a Coda session transcript from the Coda SQLite database to Markdown.
# Read-only: never modifies the database.
# Usage:
#   .\scripts\export-transcript.ps1 -List [-DbPath PATH]
#   .\scripts\export-transcript.ps1 -SessionId ID -OutDir DIR [-DbPath PATH]
#
# Documented limitation: this script requires the sqlite3 CLI. The POSIX
# script (export-transcript.sh) additionally supports node with node:sqlite
# and renders assistant JSON parts; this version emits raw message content.
[CmdletBinding()]
param(
    [string]$DbPath = (Join-Path $env:USERPROFILE '.coda\coda.db'),
    [switch]$List,
    [string]$SessionId,
    [string]$OutDir = 'work\transcripts'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $DbPath)) { throw "database not found: $DbPath" }
if (-not $List -and [string]::IsNullOrEmpty($SessionId)) {
    throw 'one of -List or -SessionId is required'
}
if ($SessionId -and $SessionId -notmatch '^[a-f0-9-]+$') {
    throw "invalid session id: $SessionId"
}

$Sqlite = Get-Command sqlite3 -ErrorAction SilentlyContinue
if (-not $Sqlite) {
    Write-Error 'sqlite3 CLI not found. Documented limitation: export-transcript.ps1 requires sqlite3; use export-transcript.sh (node or sqlite3) instead.'
    exit 1
}

function Invoke-Sql([string]$Query) {
    & sqlite3 -readonly $DbPath $Query
}

if ($List) {
    Invoke-Sql "SELECT datetime(s.created_at/1000, 'unixepoch') || ' | ' || s.id || ' | ' || coalesce(s.project_dir, '') || ' | ' || coalesce(s.title, '') || ' | ' || COUNT(m.id) || ' messages' FROM sessions s LEFT JOIN messages m ON m.session_id = s.id GROUP BY s.id ORDER BY s.created_at;"
    return
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutFile = Join-Path $OutDir "$SessionId.md"

$Project = (Invoke-Sql "SELECT coalesce(project_dir, '') FROM sessions WHERE id = '$SessionId';").Trim()
$Title = (Invoke-Sql "SELECT coalesce(title, '') FROM sessions WHERE id = '$SessionId';").Trim()
$Created = (Invoke-Sql "SELECT datetime(created_at/1000, 'unixepoch') FROM sessions WHERE id = '$SessionId';").Trim()
$Updated = (Invoke-Sql "SELECT datetime(updated_at/1000, 'unixepoch') FROM sessions WHERE id = '$SessionId';").Trim()
$Count = (Invoke-Sql "SELECT COUNT(*) FROM messages WHERE session_id = '$SessionId';").Trim()

$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('# Coda session transcript')
$lines.Add('')
$lines.Add("- Session ID: $SessionId")
$lines.Add("- Project: $Project")
$lines.Add("- Title: $Title")
$lines.Add("- Created: $Created")
$lines.Add("- Updated: $Updated")
$lines.Add("- Messages: $Count")

$Unit = [char]31
$raw = Invoke-Sql "SELECT role || char(31) || coalesce(content, '') FROM messages WHERE session_id = '$SessionId' ORDER BY rowid;"
foreach ($line in $raw) {
    $idx = $line.IndexOf($Unit)
    if ($idx -lt 0) {
        $lines.Add($line)
        continue
    }
    $role = $line.Substring(0, $idx)
    $rest = $line.Substring($idx + 1)
    $lines.Add('')
    $lines.Add("## [$role]")
    $lines.Add('')
    if ($rest) { $lines.Add($rest) }
}

Set-Content -Path $OutFile -Value $lines -Encoding utf8
Write-Output "transcript written: $OutFile"
