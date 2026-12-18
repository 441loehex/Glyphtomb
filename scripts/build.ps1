param([string]$Godot = (Join-Path $PSScriptRoot '..\tools\godot.exe'))
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Push-Location $root
try {
    & (Join-Path $PSScriptRoot 'test.ps1') -Godot $Godot
    $testsSucceeded = $?
    if (-not $testsSucceeded) { throw 'Test script did not complete successfully.' }
    New-Item -ItemType Directory -Force -Path 'build\windows' | Out-Null
    $exportPath = Join-Path $root 'build\windows\Glyphtomb.exe'
    & $Godot --verbose --headless --path $root --export-release 'Windows Desktop' $exportPath
    $exportSucceeded = $?
    Write-Output "Godot export success flag: $exportSucceeded; exit code: $LASTEXITCODE"
    Write-Output "Export working directory: $((Get-Location).Path)"
    Get-ChildItem -Path . -Recurse -Filter 'Glyphtomb.exe' -ErrorAction SilentlyContinue | Select-Object FullName, Length | Format-Table | Out-String | Write-Output
    if (-not $exportSucceeded -or -not (Test-Path 'build\windows\Glyphtomb.exe')) { throw 'Windows export failed.' }
    & $Godot --headless --path . --quit-after 2 --editor
    $smokeSucceeded = $?
    if (-not $smokeSucceeded) { throw 'Post-export engine smoke check failed.' }
} finally { Pop-Location }
