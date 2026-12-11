# 프로젝트 3 (3D 쿼터뷰 자동사냥 RPG) 전체 자동 검증 + 밸런스 시뮬레이션
param(
    [string]$Godot = (Resolve-Path "$PSScriptRoot\..\..\..\..\tools\godot\Godot_v4.8-stable_win64_console.exe").Path
)
$proj = (Resolve-Path "$PSScriptRoot\..").Path
$failed = 0

Write-Host "`n>>> Running res://tests/test_rpg.gd" -ForegroundColor Cyan
& $Godot --headless --path $proj --script res://tests/test_rpg.gd
if ($LASTEXITCODE -ne 0) { $failed++ }

Write-Host "`n>>> Main 3D scene boot check" -ForegroundColor Cyan
& $Godot --headless --path $proj --quit-after 3
if ($LASTEXITCODE -ne 0) { $failed++ }

if ($failed -eq 0) {
    Write-Host "`nALL CHECKS PASSED" -ForegroundColor Green
    exit 0
} else {
    Write-Host "`nFAILED CHECKS: $failed" -ForegroundColor Red
    exit 1
}
