<#
.SYNOPSIS
Re-records the golden challenge-contract ledgers used by
tests/campaign_balance_playthrough_test.gd after an intentional tuning change.

.DESCRIPTION
Runs the balance playthrough with PECKING_RERECORD=1, which writes the measured
ledgers to tests/fixtures/balance/challenge_ledgers.json instead of asserting
them, then runs the test normally to confirm. Review `git diff` of the JSON
before committing: every changed number is a balance change players will feel.
#>
param(
    [string]$Godot = "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe"
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$env:PECKING_RERECORD = '1'
try {
    & $Godot --headless --path $root --script tests/campaign_balance_playthrough_test.gd | Select-String 'CAMPAIGN_BALANCE_RERECORDED|FAILED'
} finally {
    Remove-Item Env:PECKING_RERECORD -ErrorAction SilentlyContinue
}
& (Join-Path $PSScriptRoot 'run_tests.ps1') -Name campaign_balance_playthrough_test -OutputDirectory output/tests-rerecord
git -C $root diff --stat -- tests/fixtures/balance/challenge_ledgers.json
