# Builds dist/AerialSlide-<version>.zip in game-folder layout (bin/..., r6/...).
# Run with PowerShell 7 (pwsh): Windows PowerShell 5 writes backslash paths into the zip.
param([Parameter(Mandatory = $true)][string]$Version)
$root = Split-Path -Parent $PSScriptRoot

$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force $dist | Out-Null
$zip = Join-Path $dist "AerialSlide-$Version.zip"
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path (Join-Path $root "bin"), (Join-Path $root "r6") -DestinationPath $zip
"Built $zip"
