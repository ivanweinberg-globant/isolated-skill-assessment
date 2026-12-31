# Confidentiality check for evidence-pack material (transcripts, notes, reports).
# Scans one text file against six categories and writes a review report.
# This script never declares a file safe to share; the person decides.
# Usage: .\scripts\confidentiality-check.ps1 -File PATH -OutDir DIR [-Watchlist FILE]
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$File,
    [string]$OutDir = 'work\confidentiality',
    [string]$Watchlist = ''
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $File)) { throw "file not found: $File" }
if ($Watchlist -and -not (Test-Path $Watchlist)) { throw "watchlist not found: $Watchlist" }

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$ReportPath = Join-Path $OutDir 'confidentiality-report.md'
$Stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')

$lines = Get-Content -LiteralPath $File

function Find-ByPattern([string]$Pattern, [bool]$IgnoreCase) {
    $out = [System.Collections.Generic.List[string]]::new()
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $opts = [System.Text.RegularExpressions.RegexOptions]::None
        if ($IgnoreCase) { $opts = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase }
        if ([System.Text.RegularExpressions.Regex]::IsMatch($line, $Pattern, $opts)) {
            $snippet = $line.Trim()
            if ($snippet.Length -gt 80) { $snippet = $snippet.Substring(0, 80) + '...' }
            $out.Add(($i + 1).ToString() + ': ' + $snippet)
        }
    }
    return $out
}

function Find-ByWatchlist {
    $out = [System.Collections.Generic.List[string]]::new()
    if (-not $Watchlist) { return $out }
    foreach ($raw in (Get-Content -LiteralPath $Watchlist)) {
        $term = $raw.Trim()
        if ($term -eq '' -or $term.StartsWith('#')) { continue }
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $line = $lines[$i]
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            if ($line.IndexOf($term, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
                $snippet = $line.Trim()
                if ($snippet.Length -gt 80) { $snippet = $snippet.Substring(0, 80) + '...' }
                $out.Add(($i + 1).ToString() + ': ' + $snippet)
            }
        }
    }
    return $out
}

$FindPii = @()
$FindPii += Find-ByPattern '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' $true
$FindPii += Find-ByPattern '(\+[0-9]{1,3}[ .-]?)?[0-9]{3}[ .-][0-9]{3}[ .-][0-9]{4}' $false
$FindCred = @()
$FindCred += Find-ByPattern 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[A-Z0-9]{12,}|sk-[A-Za-z0-9_-]{16,}|xox[baprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{5,}' $false
$FindCred += Find-ByPattern '(password|passwd|secret|api_key|apikey|access_token|auth_token|token)[[:space:]]*[:=]' $true
$FindLink = Find-ByPattern 'https?://[A-Za-z0-9./_%?&=+~#-]+' $false
$FindDate = @()
$FindDate += Find-ByPattern '[0-9]{4}-[0-9]{2}-[0-9]{2}' $false
$FindDate += Find-ByPattern '(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*[[:space:]]+[0-9]{1,2},?[[:space:]]+[0-9]{4}' $false
$FindDate += Find-ByPattern '[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}' $false
$FindClient = Find-ByWatchlist
$FindRepo = @()
$FindRepo += Find-ByWatchlist
$FindRepo += Find-ByPattern 'github\.com/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+' $false

# A line can match several patterns in one category; keep one finding per line.
$FindPii = @($FindPii | Select-Object -Unique)
$FindCred = @($FindCred | Select-Object -Unique)
$FindLink = @($FindLink | Select-Object -Unique)
$FindDate = @($FindDate | Select-Object -Unique)
$FindClient = @($FindClient | Select-Object -Unique)
$FindRepo = @($FindRepo | Select-Object -Unique)

function Get-Verdict([string[]]$Findings) {
    if ($Findings.Count -gt 0) { return 'NEEDS REVIEW' }
    return 'CLEAN'
}

$V = @{
    Pii = Get-Verdict $FindPii
    Cred = Get-Verdict $FindCred
    Link = Get-Verdict $FindLink
    Date = Get-Verdict $FindDate
    Client = Get-Verdict $FindClient
    Repo = Get-Verdict $FindRepo
}
$Needs = @($V.Values | Where-Object { $_ -eq 'NEEDS REVIEW' }).Count

function Add-Section([System.Collections.Generic.List[string]]$Out, [string]$Title, [string]$Verdict, [string[]]$Findings, [string]$Note) {
    $Out.Add("## $Title")
    $Out.Add('')
    $Out.Add("Verdict: **$Verdict**")
    $Out.Add('')
    if ($Findings.Count -gt 0) {
        foreach ($f in $Findings) { $Out.Add('- ' + $f) }
    } else {
        $Out.Add('- no findings')
    }
    $Out.Add('')
    if ($Note) {
        $Out.Add("_$Note_")
        $Out.Add('')
    }
}

$report = [System.Collections.Generic.List[string]]::new()
$report.Add('# Confidentiality report')
$report.Add('')
$report.Add("- File: $File")
$report.Add("- Checked at: $Stamp")
if ($Watchlist) {
    $report.Add("- Watchlist: $Watchlist")
} else {
    $report.Add('- Watchlist: none (client/project and repository name checks use built-in patterns only)')
}
$report.Add('')
Add-Section $report '1. PII (emails, phone numbers)' $V.Pii $FindPii 'Emails and phone-shaped numbers. Review each hit in context.'
Add-Section $report '2. Credentials (tokens, keys, secrets)' $V.Cred $FindCred 'Known token shapes and key=value assignments. Any real credential must be removed.'
Add-Section $report '3. Links (all http/https URLs)' $V.Link $FindLink 'Every URL is listed; classify each as public or non-public.'
Add-Section $report '4. Dates (ISO, month-name, D/M/YYYY)' $V.Date $FindDate 'All date-shaped strings. Internal dates are expected to be false positives; keep only the ones that matter.'
Add-Section $report '5. Client / project names (watchlist)' $V.Client $FindClient 'Case-insensitive fixed-string matches from the watchlist.'
Add-Section $report '6. Repository names (watchlist + github.com refs)' $V.Repo $FindRepo 'Watchlist matches plus every github.com/owner/repo reference.'
$report.Add('## Overall')
$report.Add('')
if ($Needs -eq 0) {
    $report.Add('All six categories report CLEAN. This script does not declare the file safe to share; the person confirms each box.')
} else {
    $report.Add("$Needs of 6 categories report NEEDS REVIEW. This script does not declare the file safe to share; the person confirms each box.")
}
$report.Add('')

Set-Content -Path $ReportPath -Value $report -Encoding utf8
Write-Output "report written: $ReportPath"
Write-Output "categories needing review: $Needs/6"
