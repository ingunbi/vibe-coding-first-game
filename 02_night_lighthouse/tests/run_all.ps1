param([Parameter(Mandatory=$true)][string]$Godot)
$project = (Resolve-Path "$PSScriptRoot\..").Path
$checks = [ordered]@{
    'playthrough.gd' = 'PASS: 3 lights, 9 birds, both practice and clean runs'
}
foreach ($name in $checks.Keys) {
    $log = & $Godot --headless --path $project --script "res://tests/$name" 2>&1
    $code = $LASTEXITCODE
    $log | ForEach-Object { Write-Host "$_" }
    if ($code -ne 0 -or $log -match 'ERROR:|^FAIL ' -or $log -notcontains $checks[$name]) {
        throw "Check failed: $name"
    }
}
$log = & $Godot --headless --path $project --quit-after 5 2>&1
if ($LASTEXITCODE -ne 0 -or $log -match 'ERROR:') { $log; throw 'Scene boot failed' }
Write-Host 'ALL CHECKS PASSED'
