param([string]$Godot = (Join-Path $PSScriptRoot '..\tools\godot.exe'))
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Push-Location $root
try {
    & $Godot --headless --path . --editor --quit
    if ($LASTEXITCODE -ne 0) { throw "Godot project validation failed ($LASTEXITCODE)." }
    & $Godot --headless --path . --quit-after 1800 --script tests/test_runner.gd
    if ($LASTEXITCODE -ne 0) { throw "Game logic tests failed ($LASTEXITCODE)." }
} finally { Pop-Location }
