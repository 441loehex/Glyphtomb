param([switch]$SkipTemplates)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$version = '4.7.2-stable'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$tools = Join-Path $root 'tools'
$godot = Join-Path $tools 'godot.exe'
New-Item -ItemType Directory -Force -Path $tools | Out-Null

function Download-Verified($url, $destination, $expected) {
    if (-not (Test-Path $destination)) { Invoke-WebRequest -Uri $url -OutFile $destination }
    $actual = (Get-FileHash -Path $destination -Algorithm SHA512).Hash.ToLowerInvariant()
    if ($actual -ne $expected) { Remove-Item -Force $destination; throw "SHA-512 mismatch for $destination" }
}

if (-not (Test-Path $godot)) {
    $zip = Join-Path $tools 'godot-win64.zip'
    Download-Verified "https://github.com/godotengine/godot/releases/download/$version/Godot_v4.7.2-stable_win64.exe.zip" $zip '83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993'
    Expand-Archive -Path $zip -DestinationPath $tools -Force
    $downloaded = Get-ChildItem $tools -Filter 'Godot_v4.7.2-stable_win64.exe' | Select-Object -First 1
    if (-not $downloaded) { throw 'Official Godot executable was not found in the release archive.' }
    Move-Item -Force $downloaded.FullName $godot
    Remove-Item -Force $zip
}

if (-not $SkipTemplates) {
    $template = Join-Path $tools 'export_templates.tpz'
    Download-Verified "https://github.com/godotengine/godot/releases/download/$version/Godot_v4.7.2-stable_export_templates.tpz" $template 'ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079'
    $templates = Join-Path $env:APPDATA 'Godot\export_templates\4.7.2.stable'
    New-Item -ItemType Directory -Force -Path $templates | Out-Null
    $expanded = Join-Path $tools 'template-unpacked'
    $templateZip = Join-Path $tools 'export_templates.zip'
    Remove-Item -Recurse -Force $expanded -ErrorAction SilentlyContinue
    Copy-Item $template $templateZip -Force
    Expand-Archive -Path $templateZip -DestinationPath $expanded -Force
    Remove-Item -Force $templateZip
    $templateRoot = Join-Path $expanded 'templates'
    if (-not (Test-Path $templateRoot)) { throw 'Official export templates archive has no templates directory.' }
    Copy-Item -Path (Join-Path $templateRoot '*') -Destination $templates -Recurse -Force
    Remove-Item -Recurse -Force $expanded
}

$reportedVersion = (& $godot --version | Out-String).Trim()
if ($reportedVersion -notlike '4.7.2*') { throw "Godot bootstrap validation failed; expected 4.7.2, got '$reportedVersion'." }
