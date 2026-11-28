<#
.SYNOPSIS
One-command Web release: export, startup-shader capture, verification, publish.

.DESCRIPTION
Runs every step of the release checklist in design/RELEASING.md so a build
cannot ship without its startup-shader manifest:

  1. Godot export (custom template) into docs/
  2. Build and start the Web wrapper on port 3001
  3. Capture opening shaders (balanced, high, low)
  4. Prepare the opening manifest, capture first-use gameplay shaders, then
     prepare the final manifest with both
  5. Rebuild the wrapper, run the startup-shader unit tests and the real-pixel
     browser audit
  6. Run the beta release gate (-SkipGodot)
  7. Publish the web-<sha> release (skipped with -NoPublish); Pages deploys it

Requires Node >= 22 (pass -Node), Godot 4.7, gh, and
builds/web-runtime/pecking-order.web.template_release.zip.
Commit everything first: the release is tagged at HEAD.

.EXAMPLE
./tools/release_web.ps1 -Node "C:\path\to\node.exe"
./tools/release_web.ps1 -NoPublish
#>
param(
    [string]$Node = "node",
    [string]$Godot = "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe",
    [switch]$NoPublish,
    [switch]$AllowDirty
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'output/release-web'
Set-Location $root

function Step([string]$name, [scriptblock]$body) {
    Write-Output "== $name"
    & $body
    if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) { throw "$name failed ($LASTEXITCODE)" }
}

$nodeVersion = [int]((& $Node --version).TrimStart('v').Split('.')[0])
if ($nodeVersion -lt 22) { throw "Node >= 22 required (found $nodeVersion). Pass -Node." }
if (-not $AllowDirty -and (& git status --porcelain)) { throw "Working tree is dirty; commit first (or -AllowDirty)." }
if (-not $NoPublish -and -not (& git branch -r --contains HEAD)) { throw "HEAD is not pushed; push first (the release is tagged at HEAD)." }
if (-not (Test-Path 'builds/web-runtime/pecking-order.web.template_release.zip')) {
    throw "Missing custom Web template; build it with tools/build_web_runtime.ps1."
}
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Force -Path $out | Out-Null
# Full preference payloads (the Web mirror validates every key); older schema
# versions migrate on load.
$prefs = @{
    high = Join-Path $root 'tools/web-runtime/capture-preferences-high.json'
    low = Join-Path $root 'tools/web-runtime/capture-preferences-low.json'
}

Step 'Godot export' { & $Godot --headless --path . --export-release 'Web' docs/index.html | Out-File (Join-Path $out 'export.log') }
Step 'Wrapper sync' { Push-Location web; & $Node scripts/sync-game.mjs; Pop-Location }
Step 'Wrapper build' { Push-Location web; & $Node node_modules/vinext/dist/cli.js build | Out-Null; Pop-Location }

$server = $null
function Start-Wrapper {
    $env:PORT = '3001'
    $script:server = Start-Process -FilePath $Node -ArgumentList 'scripts/start-production.mjs' -WorkingDirectory (Join-Path $root 'web') `
        -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $out 'wrapper.log') -RedirectStandardError (Join-Path $out 'wrapper.err.log')
    for ($i = 0; $i -lt 60; $i++) {
        try { if ((Invoke-WebRequest -UseBasicParsing http://127.0.0.1:3001/ -TimeoutSec 10).StatusCode -eq 200) { return } } catch { Start-Sleep -Milliseconds 500 }
    }
    throw "Wrapper did not start on :3001"
}
function Stop-Wrapper { if ($script:server -and -not $script:server.HasExited) { Stop-Process -Id $script:server.Id -Force } }

try {
    Start-Wrapper
    $opening = @{}
    foreach ($quality in 'balanced', 'high', 'low') {
        $dir = Join-Path $out "capture-$quality"
        if ($quality -ne 'balanced') { $env:STARTUP_PREFERENCES = $prefs[$quality] } else { Remove-Item Env:STARTUP_PREFERENCES -ErrorAction SilentlyContinue }
        Step "Opening capture ($quality)" { Push-Location web; & $Node tests/startup-phases-audit.mjs $dir | Out-File (Join-Path $out "capture-$quality.log"); Pop-Location }
        $opening[$quality] = Join-Path $dir 'audit.json'
    }
    Remove-Item Env:STARTUP_PREFERENCES -ErrorAction SilentlyContinue
    $openingArgs = @($opening.balanced, $opening.high, $opening.low)
    Step 'Opening manifest' { & $Node tools/prepare_web_startup.mjs docs @openingArgs }
    $gameplay = @()
    foreach ($quality in 'balanced', 'high', 'low') {
        $dir = Join-Path $out "gameplay-$quality"
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $extra = @(); if ($quality -ne 'balanced') { $extra = @("--preferences=$($prefs[$quality])") }
        Step "Gameplay capture ($quality)" { Push-Location web; & $Node tests/flow-polish-performance-audit.mjs ../output/flow-before-runtime $dir --profile-shaders --runs=after @extra | Out-File (Join-Path $out "gameplay-$quality.log"); Pop-Location }
        $gameplay += "--gameplay=$(Join-Path $dir '0-after-shaders.json')"
    }
    Step 'Final manifest' { & $Node tools/prepare_web_startup.mjs docs @openingArgs @gameplay }
    Stop-Wrapper
    Step 'Wrapper resync' { Push-Location web; & $Node scripts/sync-game.mjs; Pop-Location }
    Step 'Wrapper rebuild' { Push-Location web; & $Node node_modules/vinext/dist/cli.js build | Out-Null; Pop-Location }
    Step 'Startup-shader unit tests' { & $Node --test web/tests/startup-shaders.test.mjs web/tests/frame-state.test.mjs }
    Start-Wrapper
    Step 'Startup-shader browser audit' { Push-Location web; & $Node tests/startup-shaders-browser-audit.mjs; Pop-Location }
}
finally {
    Stop-Wrapper
    Remove-Item Env:STARTUP_PREFERENCES -ErrorAction SilentlyContinue
}

$nodeDir = Split-Path -Parent (Get-Command $Node).Source
$env:PATH = "$nodeDir;$env:PATH"
Step 'Beta release gate' { & (Get-Process -Id $PID).Path -NoProfile -File tools/verify_beta_release.ps1 -SkipGodot }
if ($NoPublish) { Write-Output "Verified build in docs/; not published (-NoPublish)."; return }
Step 'Publish release' { & (Get-Process -Id $PID).Path -NoProfile -File tools/publish_web_build.ps1 }
Write-Output "Released. The Pages workflow deploys web-* releases automatically."
