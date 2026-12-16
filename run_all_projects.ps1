param(
    [Parameter(Mandatory=$true)]
    [string]$Godot
)

if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) {
    Write-Error "Godot console not found: $Godot"
    exit 1
}
$Godot = (Resolve-Path -LiteralPath $Godot).Path
$expected = [ordered]@{
    '01_block_puzzle'     = @(15, 22)
    '02_night_lighthouse' = @(15)
    '03_auto_rpg_3d'     = @(10)
}
$failed = 0
$total = 0
foreach ($proj in $expected.Keys) {
    Write-Host "`n================ $proj ================" -ForegroundColor Yellow
    $dir = Join-Path $PSScriptRoot $proj
    $import = & $Godot --headless --path $dir --import 2>&1
    $code = $LASTEXITCODE
    if ($code -ne 0 -or $import -match '(SCRIPT ERROR|ERROR):') {
        $import | ForEach-Object { Write-Host "$_" }
        Write-Host "IMPORT FAILED: $proj" -ForegroundColor Red
        $failed++
        continue
    }
    $runner = Join-Path $dir 'tests\run_all.ps1'
    $result = & powershell -NoProfile -ExecutionPolicy Bypass -File $runner -Godot $Godot 2>&1
    $code = $LASTEXITCODE
    $counts = @()
    foreach ($line in $result) {
        Write-Host "$line"
        if ("$line" -match '^Summary: passed=(\d+) failed=0\s*$') {
            $counts += [int]$Matches[1]
        }
    }
    $minimum = $expected[$proj]
    $ok = ($code -eq 0 -and $counts.Count -eq $minimum.Count -and
           -not ($result -match '(SCRIPT ERROR|ERROR):|\[FAIL\]') -and
           ($result -match 'ALL CHECKS PASSED'))
    for ($i = 0; $i -lt $counts.Count; $i++) {
        if ($counts[$i] -lt $minimum[$i]) { $ok = $false }
        $total += $counts[$i]
    }
    if (-not $ok) {
        Write-Host "CHECK FAILED: $proj" -ForegroundColor Red
        $failed++
    }
}
if ($failed) {
    Write-Host "FAILED PROJECTS: $failed" -ForegroundColor Red
    exit 1
}
Write-Host "`nALL 3 PROJECTS PASSED ($total/$total)" -ForegroundColor Green
exit 0
