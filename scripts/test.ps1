param([string]$Godot = (Join-Path $PSScriptRoot '..\tools\godot.exe'))
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Push-Location $root
try {
    & $Godot --headless --path . --import
    $importsSucceeded = $?
    if (-not $importsSucceeded) { throw 'Godot resource import failed.' }
    & $Godot --headless --path . --editor --quit
    $projectCheckSucceeded = $?
    if (-not $projectCheckSucceeded) { throw 'Godot project validation failed.' }
    & $Godot --headless --path . --quit-after 1800 --script tests/test_runner.gd
    $testsSucceeded = $?
    if (-not $testsSucceeded) { throw 'Game logic tests failed.' }
} finally { Pop-Location }
