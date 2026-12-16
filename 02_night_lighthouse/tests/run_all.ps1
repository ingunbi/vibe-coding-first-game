param(
    [Parameter(Mandatory = $true)]
    [string]$Godot,
    [ValidateRange(1, 9999)]
    [int]$ExpectedTests = 15
)
$proj = (Resolve-Path "$PSScriptRoot\..").Path
if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) {
    Write-Error "Godot executable not found: $Godot"
    exit 1
}

function Invoke-LighthouseCheck {
    param([string[]]$Options, [string]$ExpectedSummary)
    $output = & $Godot --headless --path $proj @Options 2>&1
    $code = $LASTEXITCODE
    $lines = @($output | ForEach-Object { "$_" })
    $lines | ForEach-Object { Write-Host $_ }
    if ($code -ne 0 -or $lines -match '^\s*(SCRIPT ERROR|ERROR):') {
        return $false
    }
    if ($ExpectedSummary -and $lines -notcontains $ExpectedSummary) {
        Write-Host "Expected: $ExpectedSummary" -ForegroundColor Red
        return $false
    }
    return $true
}

$failed = 0
Write-Host ">>> Running res://tests/test_lighthouse.gd" -ForegroundColor Cyan
$summary = "Summary: passed=$ExpectedTests failed=0"
if (-not (Invoke-LighthouseCheck -Options '--script','res://tests/test_lighthouse.gd' -ExpectedSummary $summary)) {
    $failed++
}
Write-Host ">>> Main scene boot check" -ForegroundColor Cyan
if (-not (Invoke-LighthouseCheck -Options '--quit-after','3')) {
    $failed++
}
if ($failed -gt 0) {
    Write-Host "FAILED CHECKS: $failed" -ForegroundColor Red
    exit 1
}
Write-Host "ALL CHECKS PASSED" -ForegroundColor Green
exit 0
