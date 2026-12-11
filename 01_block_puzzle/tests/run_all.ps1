# 프로젝트 1 (블록 퍼즐) 전체 자동 검증 스크립트
param(
    [string]$Godot = (Resolve-Path "$PSScriptRoot\..\..\..\..\tools\godot\Godot_v4.8-stable_win64_console.exe").Path
)
$proj = (Resolve-Path "$PSScriptRoot\..").Path
$failed = 0

foreach ($script in @("res://tests/test_board.gd", "res://tests/test_session.gd")) {
    Write-Host "`n>>> Running $script" -ForegroundColor Cyan
    & $Godot --headless --path $proj --script $script
    if ($LASTEXITCODE -ne 0) { $failed++ }
}

Write-Host "`n>>> Main scene boot check" -ForegroundColor Cyan
& $Godot --headless --path $proj --quit-after 3
if ($LASTEXITCODE -ne 0) { $failed++ }

if ($failed -eq 0) {
    Write-Host "`nALL CHECKS PASSED" -ForegroundColor Green
    exit 0
} else {
    Write-Host "`nFAILED CHECKS: $failed" -ForegroundColor Red
    exit 1
}
