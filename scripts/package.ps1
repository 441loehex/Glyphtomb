$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Push-Location $root
try {
    if (-not (Test-Path 'build\windows\Glyphtomb.exe')) { throw 'Run scripts/build.ps1 first.' }
    $portable = Join-Path $root 'build\release\Glyphtomb-Portable-x64'
    New-Item -ItemType Directory -Force -Path $portable, 'build\release' | Out-Null
    Copy-Item 'build\windows\Glyphtomb.exe' $portable -Force
    Copy-Item 'README.md' $portable -Force
    New-Item -ItemType Directory -Force -Path (Join-Path $portable 'Notices') | Out-Null
    Copy-Item 'content\fonts\LICENSE-DejaVu.txt' (Join-Path $portable 'Notices') -Force
    Compress-Archive -Path (Join-Path $portable '*') -DestinationPath 'build\release\Glyphtomb-Portable-x64.zip' -Force
    $iscc = Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'
    if (-not (Test-Path $iscc)) { throw 'Inno Setup 6 is required to build the installer.' }
    & $iscc 'installer\Glyphtomb.iss'
    $installerSucceeded = $?
    if (-not $installerSucceeded -or -not (Test-Path 'build\release\Glyphtomb-Setup-x64.exe')) { throw 'Installer build failed.' }
    Get-ChildItem 'build\release\Glyphtomb-Setup-x64.exe','build\release\Glyphtomb-Portable-x64.zip' | Get-FileHash -Algorithm SHA256 | ForEach-Object { "$($_.Hash.ToLowerInvariant())  $([IO.Path]::GetFileName($_.Path))" } | Set-Content 'build\release\SHA256SUMS.txt' -Encoding ascii
} finally { Pop-Location }
