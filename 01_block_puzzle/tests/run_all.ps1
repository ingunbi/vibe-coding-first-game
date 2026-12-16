param([Parameter(Mandatory=$true)][string]$Godot)
$proj = (Resolve-Path "$PSScriptRoot\..").Path
$failed = 0
$checks = [ordered]@{"test_board.gd" = 15; "test_session.gd" = 22}

foreach ($name in $checks.Keys) {
    $script = "res://tests/$name"
    Write-Host ">>> Running $script"
    $log = & $Godot --headless --path $proj --script $script 2>&1
    $code = $LASTEXITCODE
    $log | ForEach-Object { Write-Host "$_" }
    $summary = "Summary: passed=$($checks[$name]) failed=0"
    if ($code -ne 0 -or $log -match 'ERROR:' -or $log -notcontains $summary) {
        $failed++
    }
}

Write-Host ">>> Main scene boot check"
$log = & $Godot --headless --path $proj --quit-after 3 2>&1
$code = $LASTEXITCODE
$log | ForEach-Object { Write-Host "$_" }
if ($code -ne 0 -or $log -match 'ERROR:') { $failed++ }

if ($failed -gt 0) {
    Write-Host "FAILED CHECKS: $failed"
    exit 1
}
Write-Host "ALL CHECKS PASSED"
exit 0
