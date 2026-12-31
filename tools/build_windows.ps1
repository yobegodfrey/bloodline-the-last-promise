# Builds the Windows installer, builds\bloodline-<version>-setup.exe. Run it from the project folder:
#   powershell -ExecutionPolicy Bypass -File tools\build_windows.ps1
# Needs Godot's export templates and Inno Setup 6 (winget install JRSoftware.InnoSetup).

param([string]$Godot = "C:\Program Files\Godot\Godot.exe")

$ErrorActionPreference = "Stop"
$found = Select-String -Path project.godot -Pattern '^config/version="([\d.]+)"'
if (-not $found) { throw "No version in project.godot. Run this from the project folder." }
$version = $found.Matches[0].Groups[1].Value
if (-not (Select-String -Path export_presets.cfg -SimpleMatch "application/file_version=`"$version.0`"")) {
    throw "The Windows preset in export_presets.cfg does not say $version.0. Raise file_version and product_version."
}

$places = "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
$iscc = $places | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw "Inno Setup 6 is missing: winget install JRSoftware.InnoSetup" }

# An old copy must not be packed if the export fails.
New-Item -ItemType Directory -Force builds\windows | Out-Null
Remove-Item builds\windows\Bloodline.exe, builds\windows\Bloodline.pck -ErrorAction SilentlyContinue
& $Godot --headless --path . --export-release "Windows" "builds/windows/Bloodline.exe" | Out-Null
if (-not (Test-Path builds\windows\Bloodline.exe) -or -not (Test-Path builds\windows\Bloodline.pck)) { throw "The export failed." }

& $iscc /Q "/DVersion=$version" tools\windows\installer.iss
if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed." }
Get-Item "builds\bloodline-$version-setup.exe" | Format-Table Name, Length, LastWriteTime
