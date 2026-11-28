<#
.SYNOPSIS
Prunes old local evidence from output/ (ignored by git, but it grows fast).

.EXAMPLE
./tools/clean_output.ps1                 # dry run: list what would go
./tools/clean_output.ps1 -Days 14 -Apply # delete entries older than 14 days
#>
param(
    [int]$Days = 30,
    [switch]$Apply
)
$ErrorActionPreference = 'Stop'
$output = Join-Path (Split-Path -Parent $PSScriptRoot) 'output'
if (-not (Test-Path -LiteralPath $output)) { Write-Output 'No output/ folder.'; return }
# Inputs the release and capture tools still read.
$keep = @('release', 'release-web', 'web-release', 'flow-before-runtime')
$cutoff = (Get-Date).AddDays(-$Days)
$old = @(Get-ChildItem -LiteralPath $output | Where-Object { $_.LastWriteTime -lt $cutoff -and $keep -notcontains $_.Name })
$bytes = 0
foreach ($item in $old) {
    $size = if ($item.PSIsContainer) { (Get-ChildItem -LiteralPath $item.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } else { $item.Length }
    $bytes += [double]$size
    if ($Apply) { Remove-Item -LiteralPath $item.FullName -Recurse -Force }
}
$verb = if ($Apply) { 'Removed' } else { 'Would remove' }
Write-Output ("{0} {1} entries older than {2} days ({3:N1} GB)." -f $verb, $old.Count, $Days, ($bytes / 1GB))
if (-not $Apply) { Write-Output 'Re-run with -Apply to delete.' }
