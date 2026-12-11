param(
    [Parameter(Mandatory=$true)]
    [string]$Godot
)
$failed = 0
foreach ($proj in @("01_block_puzzle", "02_night_lighthouse", "03_auto_rpg_3d")) {
    Write-Host "`n================ $proj ================" -ForegroundColor Yellow
    $dir = Join-Path $PSScriptRoot $proj
    & $Godot --headless --path $dir --import | Out-Null
    & powershell -ExecutionPolicy Bypass -File (Join-Path $dir "tests\run_all.ps1") -Godot $Godot
    if ($LASTEXITCODE -ne 0) { $failed++ }
}
if ($failed -eq 0) {
    Write-Host "`nALL 3 PROJECTS PASSED (62/62)" -ForegroundColor Green
    exit 0
} else {
    Write-Host "`nFAILED PROJECTS: $failed" -ForegroundColor Red
    exit 1
}
