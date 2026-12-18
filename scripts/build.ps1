param([string]$Godot = (Join-Path $PSScriptRoot '..\tools\godot.exe'))
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Push-Location $root
try {
    & (Join-Path $PSScriptRoot 'test.ps1') -Godot $Godot
    New-Item -ItemType Directory -Force -Path 'build\windows' | Out-Null
    & $Godot --headless --path . --export-release 'Windows Desktop' 'build/windows/Glyphtomb.exe'
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path 'build\windows\Glyphtomb.exe')) { throw 'Windows export failed.' }
    & $Godot --headless --path . --quit-after 2 --editor
    if ($LASTEXITCODE -ne 0) { throw 'Post-export engine smoke check failed.' }
} finally { Pop-Location }
