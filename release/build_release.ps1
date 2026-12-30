# Builds the Windows game and packs it as a zip that friends can download.
# The version comes from project.godot (application/config/version) and is part of the
# zip's name. Raise it there before each release.
# Usage: powershell -ExecutionPolicy Bypass -File release\build_release.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot
$found = Select-String -Path "$root\project.godot" -Pattern '^config/version="([0-9.]+)"'
if (-not $found) { throw "project.godot has no config/version" }
$version = $found.Matches[0].Groups[1].Value
$folder = "$root\builds\Battle Baddies"
$zip = "$root\builds\Battle-Baddies-v$version.zip"
if (Test-Path $zip) { throw "$zip already exists. Raise the version in project.godot first." }

New-Item -ItemType Directory -Force $folder | Out-Null
$exe = "$folder\Battle Baddies.exe"
if (Test-Path $exe) { Remove-Item $exe }
$godot = "$root\tools\godot\Godot_v4.8-stable_win64_console.exe"
$arguments = "--headless --path `"$root`" --export-release Windows"
$run = Start-Process $godot -ArgumentList $arguments -Wait -PassThru -NoNewWindow
if ($run.ExitCode -ne 0 -or -not (Test-Path $exe)) { throw "The export failed" }

Copy-Item "$PSScriptRoot\How to play.txt", "$PSScriptRoot\Licenses.txt" $folder
Compress-Archive -Path $folder -DestinationPath $zip
Write-Output "Built $zip"
Get-FileHash $zip -Algorithm SHA256 | Select-Object -ExpandProperty Hash
