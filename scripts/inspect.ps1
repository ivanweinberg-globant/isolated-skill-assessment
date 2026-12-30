# Hash an untrusted archive and list ZIP entries. Does NOT extract or execute.
# Usage: .\scripts\inspect.ps1 -ArchivePath PATH -OutDir DIR
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ArchivePath,
    [Parameter(Mandatory = $true)]
    [string]$OutDir
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $ArchivePath -PathType Leaf)) {
    throw "archive not found: $ArchivePath"
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$Item = Get-Item -LiteralPath $ArchivePath
$Hash = (Get-FileHash -LiteralPath $Item.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
$Stamp = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")

$Meta = [ordered]@{
    path           = $Item.FullName
    name           = $Item.Name
    sha256         = $Hash
    bytes          = $Item.Length
    inspectedAtUtc = $Stamp
    extracted      = $false
    executed       = $false
}
$Meta | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $OutDir "metadata.json") -Encoding utf8

@{
    algorithm = "SHA-256"
    digest    = $Hash
    file      = $Item.FullName
} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $OutDir "hashes.json") -Encoding utf8

$InvPath = Join-Path $OutDir "archive-inventory.txt"
@(
    "# Archive inventory (listing only)"
    "# source: $($Item.FullName)"
    "# sha256: $Hash"
    "# listedAtUtc: $Stamp"
    "# extracted: false"
) | Set-Content -LiteralPath $InvPath -Encoding utf8

Add-Type -AssemblyName System.IO.Compression.FileSystem
$Zip = [System.IO.Compression.ZipFile]::OpenRead($Item.FullName)
$Dangerous = 0
try {
    foreach ($Entry in $Zip.Entries) {
        $Name = $Entry.FullName
        $Line = "{0,10}  {1}" -f $Entry.Length, $Name
        Add-Content -LiteralPath $InvPath -Value $Line
        if ($Name -match '(^\.\.|/\.\.|\\\.\.|^/|^\\|^[A-Za-z]:)') {
            Add-Content -LiteralPath $InvPath -Value "DANGEROUS_PATH $Name"
            $Dangerous++
        }
    }
}
finally {
    $Zip.Dispose()
}

$Prov = @"
# Provenance

- Archive: ``$($Item.FullName)``
- SHA-256: ``$Hash``
- Size (bytes): ``$($Item.Length)``
- Inspected (UTC): ``$Stamp``
- Extracted on this host: **no**
- Executed on this host: **no**
- Dangerous path names flagged: ``$Dangerous``
"@
Set-Content -LiteralPath (Join-Path $OutDir "00-provenance.md") -Value $Prov -Encoding utf8

Write-Host "sha256=$Hash"
Write-Host "dangerous_paths=$Dangerous"
Write-Host "extracted=false"
Write-Host "executed=false"
