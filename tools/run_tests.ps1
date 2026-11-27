<#
.SYNOPSIS
Runs native Godot tests in parallel shards and compares the results with
tests/known_failures.txt.

.DESCRIPTION
Exit code 0 only when:
  * every test not listed in known_failures.txt passes, and
  * every test listed there still fails (a listed test that now passes must be
    removed from the list, so the list can only shrink).

Tags come from tests/test_tags.json ("fast", "slow", "ui", "visual", ...).

.EXAMPLE
./tools/run_tests.ps1                          # everything, 6 shards
./tools/run_tests.ps1 -Tag fast                # quick local loop
./tools/run_tests.ps1 -Name campaign_save_store_test
./tools/run_tests.ps1 -Shard 2 -Modulo 6       # one CI shard
#>
param(
    [string[]]$Tag = @(),
    [string[]]$Name = @(),
    [int]$Shards = 6,
    [int]$Shard = -1,
    [int]$Modulo = 0,
    [int]$TimeoutSeconds = 400,
    [string]$OutputDirectory = "output/tests",
    [string]$Godot = "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe"
)
$ErrorActionPreference = 'Stop'
# `powershell -File` passes "a,b" as one string; accept comma lists either way.
$Name = @($Name | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Tag = @($Tag | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$root = Split-Path -Parent $PSScriptRoot
$runner = Join-Path $PSScriptRoot 'run_godot_test_shard.ps1'
$outRoot = Join-Path $root $OutputDirectory

function Read-KnownFailures {
    $path = Join-Path $root 'tests/known_failures.txt'
    $known = @{}
    if (Test-Path -LiteralPath $path) {
        foreach ($line in Get-Content -LiteralPath $path) {
            $trimmed = $line.Trim()
            if ($trimmed -eq '' -or $trimmed.StartsWith('#')) { continue }
            $parts = $trimmed -split '\s+#\s*', 2
            $test = $parts[0].Trim()
            if (-not $test.EndsWith('.gd')) { $test = "$test.gd" }
            $known[$test] = if ($parts.Count -gt 1) { $parts[1] } else { '' }
        }
    }
    return $known
}

function Resolve-Selection {
    $all = @(Get-ChildItem -LiteralPath (Join-Path $root 'tests') -Filter '*.gd' | Sort-Object Name | ForEach-Object Name)
    $selected = $all
    if ($Name.Count -gt 0) {
        $wanted = $Name | ForEach-Object { if ($_.EndsWith('.gd')) { $_ } else { "$_.gd" } }
        $selected = @($all | Where-Object { $wanted -contains $_ })
        $missing = @($wanted | Where-Object { $all -notcontains $_ })
        if ($missing.Count -gt 0) { throw "Unknown test(s): $($missing -join ', ')" }
    }
    if ($Tag.Count -gt 0) {
        $tagPath = Join-Path $root 'tests/test_tags.json'
        $tags = Get-Content -LiteralPath $tagPath -Raw | ConvertFrom-Json
        $selected = @($selected | Where-Object {
            $testTags = @($tags.tests.$_)
            if ($testTags.Count -eq 0 -or $null -eq $testTags[0]) { $testTags = @($tags.default) }
            @($Tag | Where-Object { $testTags -contains $_ }).Count -gt 0
        })
    }
    if ($Shard -ge 0 -and $Modulo -gt 0) {
        $indexed = @()
        for ($i = 0; $i -lt $selected.Count; $i++) { if (($i % $Modulo) -eq $Shard) { $indexed += $selected[$i] } }
        $selected = $indexed
    }
    return ,$selected
}

$selection = Resolve-Selection
if ($selection.Count -eq 0) { throw 'No tests selected.' }
if (Test-Path -LiteralPath $outRoot) { Remove-Item -LiteralPath $outRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $outRoot | Out-Null

$parallel = if ($Shard -ge 0) { 1 } else { [Math]::Max(1, [Math]::Min($Shards, $selection.Count)) }
Write-Output "Running $($selection.Count) test(s) across $parallel worker(s)..."
$jobs = @()
for ($w = 0; $w -lt $parallel; $w++) {
    $names = @()
    for ($i = $w; $i -lt $selection.Count; $i += $parallel) { $names += $selection[$i] }
    $dir = Join-Path $OutputDirectory "worker$w"
    $jobs += Start-Job -ScriptBlock {
        param($runner, $dir, $timeout, $godot, $names)
        & $runner -Shard 0 -Modulo 1 -OutputDirectory $dir -TimeoutSeconds $timeout -Godot $godot -TestNames $names | Out-Null
    } -ArgumentList $runner, $dir, $TimeoutSeconds, $Godot, $names
}
$jobs | Wait-Job | Out-Null
$jobs | Receive-Job -ErrorAction SilentlyContinue | Out-Null
$jobs | Remove-Job

$results = @()
foreach ($summary in Get-ChildItem -LiteralPath $outRoot -Recurse -Filter 'shard-summary.json') {
    $results += @((Get-Content -LiteralPath $summary.FullName -Raw | ConvertFrom-Json).results)
}
$known = Read-KnownFailures
$byTest = @{}
foreach ($r in $results) { $byTest[[IO.Path]::GetFileName($r.test)] = $r }

$newFailures = @(); $fixed = @(); $expected = @(); $missingResults = @()
foreach ($test in $selection) {
    $r = $byTest[$test]
    if ($null -eq $r) { $missingResults += $test; continue }
    $passed = $r.status -eq 'PASS'
    if ($known.ContainsKey($test)) {
        if ($passed) { $fixed += $test } else { $expected += $test }
    } elseif (-not $passed) {
        $newFailures += "$test [$($r.status): $(@($r.reasons) -join '; ')]"
    }
}

$slowest = $results | Sort-Object { [double]$_.duration_seconds } -Descending | Select-Object -First 10
$report = [ordered]@{
    selected = $selection.Count
    passed = @($results | Where-Object status -eq 'PASS').Count
    known_failures_still_failing = $expected
    new_failures = $newFailures
    known_failures_now_passing = $fixed
    missing_results = $missingResults
    slowest = @($slowest | ForEach-Object { [ordered]@{ test = $_.test; seconds = $_.duration_seconds; status = $_.status } })
}
[IO.File]::WriteAllText((Join-Path $outRoot 'report.json'), ($report | ConvertTo-Json -Depth 5))

Write-Output ''
Write-Output "Passed: $($report.passed)/$($selection.Count)   Known failures still failing: $($expected.Count)"
Write-Output 'Slowest tests:'
$slowest | ForEach-Object { Write-Output ("  {0,8:N1}s  {1}  {2}" -f [double]$_.duration_seconds, $_.status, $_.test) }
if ($newFailures.Count -gt 0) { Write-Output "`nNEW FAILURES:"; $newFailures | ForEach-Object { Write-Output "  $_" } }
if ($fixed.Count -gt 0) { Write-Output "`nNow passing - remove from tests/known_failures.txt:"; $fixed | ForEach-Object { Write-Output "  $_" } }
if ($missingResults.Count -gt 0) { Write-Output "`nNo result recorded:"; $missingResults | ForEach-Object { Write-Output "  $_" } }
Write-Output "`nReport: $OutputDirectory/report.json"
if ($newFailures.Count -gt 0 -or $fixed.Count -gt 0 -or $missingResults.Count -gt 0) { exit 1 }
