# Run Project 3 tests and verify the main 3D scene boots.
param(
    [Parameter(Mandatory=$true)][string]$Godot
)
$proj = (Resolve-Path "$PSScriptRoot\..").Path
$failed = 0

Write-Host "`n>>> Running res://tests/test_rpg.gd" -ForegroundColor Cyan
$result = & $Godot --headless --path $proj --script res://tests/test_rpg.gd 2>&1
$code = $LASTEXITCODE
$result | ForEach-Object { Write-Host "$_" }
if ($code -ne 0 -or $result -match '(SCRIPT ERROR|ERROR):' -or
    -not ($result -match '^Summary: passed=[1-9][0-9]+ failed=0$')) { $failed++ }

Write-Host "`n>>> Main 3D scene boot check" -ForegroundColor Cyan
$result = & $Godot --headless --path $proj --quit-after 3 2>&1
$code = $LASTEXITCODE
$result | ForEach-Object { Write-Host "$_" }
if ($code -ne 0 -or $result -match '(SCRIPT ERROR|ERROR):') { $failed++ }

if ($failed -eq 0) {
    Write-Host "`nALL CHECKS PASSED" -ForegroundColor Green
    exit 0
} else {
    Write-Host "`nFAILED CHECKS: $failed" -ForegroundColor Red
    exit 1
}
