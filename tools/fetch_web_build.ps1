<#
.SYNOPSIS
Downloads a published web-* GitHub Release into docs/ and verifies its hashes.

.DESCRIPTION
The Web export is no longer committed. Releases made by
tools/publish_web_build.ps1 are the source of truth; Pages deploys them and CI
uses this script to put the same files in docs/ before the Web checks.

.EXAMPLE
./tools/fetch_web_build.ps1                  # newest web-* release
./tools/fetch_web_build.ps1 -Tag web-495e22ecbf
./tools/fetch_web_build.ps1 -IfMissing       # keep an existing local export
#>
param(
    [string]$Tag = "",
    [switch]$IfMissing
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$docs = Join-Path $root 'docs'
if ($IfMissing -and (Test-Path -LiteralPath (Join-Path $docs 'index.pck'))) {
    Write-Output "docs/ already has an export; leaving it."
    return
}
if (-not $Tag) {
    # Filter in PowerShell: Windows PowerShell 5.1 strips quotes inside --jq.
    $releases = (& gh release list --limit 50 --json tagName) | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0) { throw "gh release list failed ($LASTEXITCODE)" }
    $Tag = @($releases | Where-Object { $_.tagName -like 'web-*' } | Select-Object -First 1 -ExpandProperty tagName)[0]
    if (-not $Tag) { throw "No web-* release found." }
}
$staging = Join-Path $root "output/web-fetch/$Tag"
if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
New-Item -ItemType Directory -Force -Path $staging | Out-Null
& gh release download $Tag --pattern 'pecking-order-web-*.zip' --dir $staging
if ($LASTEXITCODE -ne 0) { throw "gh release download failed ($LASTEXITCODE)" }
$zip = Get-ChildItem -LiteralPath $staging -Filter 'pecking-order-web-*.zip' | Select-Object -First 1
$unpacked = Join-Path $staging 'files'
Expand-Archive -LiteralPath $zip.FullName -DestinationPath $unpacked -Force
$manifest = Get-Content -LiteralPath (Join-Path $unpacked 'web-build-manifest.json') -Raw | ConvertFrom-Json
New-Item -ItemType Directory -Force -Path $docs | Out-Null
foreach ($file in $manifest.files) {
    $source = Join-Path $unpacked $file.path
    $hash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($hash -ne $file.sha256) { throw "Hash mismatch in $Tag for $($file.path)" }
    Copy-Item -LiteralPath $source -Destination (Join-Path $docs $file.path) -Force
}
Write-Output "Fetched $Tag ($($manifest.files.Count) files, commit $($manifest.commit)) into docs/."
