<#
.SYNOPSIS
Publishes the current docs/ Web export as a GitHub Release asset so the Pages
workflow (.github/workflows/pages.yml) can deploy it without the binary export
being committed to git.

.DESCRIPTION
Run after the normal export + tools/prepare_web_startup.mjs step has produced
a verified build in docs/. The script zips the export files, records their
SHA-256 hashes, and creates a release tagged web-<short-sha>. Pushing the tag
or running the Pages workflow then deploys that release.

This is outward-facing (it creates a public release); it never runs in CI.

.EXAMPLE
./tools/publish_web_build.ps1            # create release for HEAD
./tools/publish_web_build.ps1 -DryRun    # only build the zip and manifest
#>
param(
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$exportFiles = @(
    'index.apple-touch-icon.png',
    'index.audio.position.worklet.js',
    'index.audio.worklet.js',
    'index.html',
    'index.icon.png',
    'index.js',
    'index.pck',
    'index.png',
    'index.startup-shaders.json.gz',
    'index.wasm'
)
$sha = (& git -C $root rev-parse --short=10 HEAD).Trim()
if (-not $DryRun -and -not (& git -C $root branch -r --contains HEAD)) {
    throw "HEAD ($sha) is not on any remote branch; push before publishing (GitHub rejects releases on unpushed commits)."
}
$staging = Join-Path $root "output/web-release/$sha"
if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
New-Item -ItemType Directory -Force -Path $staging | Out-Null

$manifest = [ordered]@{ commit = $sha; files = @() }
foreach ($name in $exportFiles) {
    $path = Join-Path $root "docs/$name"
    if (-not (Test-Path -LiteralPath $path)) { throw "Missing export file: docs/$name" }
    Copy-Item -LiteralPath $path -Destination $staging
    $manifest.files += [ordered]@{
        path = $name
        bytes = (Get-Item -LiteralPath $path).Length
        sha256 = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    }
}
$manifestPath = Join-Path $staging 'web-build-manifest.json'
[IO.File]::WriteAllText($manifestPath, ($manifest | ConvertTo-Json -Depth 4))
$zip = Join-Path $root "output/web-release/pecking-order-web-$sha.zip"
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
Compress-Archive -Path (Join-Path $staging '*') -DestinationPath $zip
Write-Output "Packaged $zip"

if ($DryRun) { return }
$tag = "web-$sha"
& gh release create $tag $zip --target (& git -C $root rev-parse HEAD).Trim() `
    --title "Web build $sha" --notes "Godot Web export for $sha. Deployed by the Pages workflow."
if ($LASTEXITCODE -ne 0) { throw "gh release create failed ($LASTEXITCODE)" }
Write-Output "Released $tag. Run: gh workflow run pages.yml"
