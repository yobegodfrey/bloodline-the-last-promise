# Builds the signed release files with your own key. Run it yourself from the project folder:
#   powershell -ExecutionPolicy Bypass -File tools\build_release.ps1
# The password is asked for here, used for this run only, and never written to a file.

param(
    [string]$Godot = "C:\Program Files\Godot\Godot.exe",
    [string]$Keystore = $env:BLOODLINE_KEYSTORE,
    [string]$Alias = "bloodline"
)

$ErrorActionPreference = "Stop"
if (-not $Keystore) { $Keystore = Read-Host "Path of your keystore file" }
if (-not (Test-Path $Keystore)) { throw "No keystore at $Keystore. See documentation\build_guide.md, section 'Your signing key'." }
$inProject = (Resolve-Path $Keystore).Path.StartsWith((Get-Location).Path)
if ($inProject) { throw "Keep the keystore outside the project folder, so it can never end up in Git." }

$secure = Read-Host "Keystore password" -AsSecureString
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = (Resolve-Path $Keystore).Path
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $Alias
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [System.Net.NetworkCredential]::new("", $secure).Password
try {
    $started = Get-Date
    & $Godot --headless --path . --export-release "Android" "builds/bloodline-release.apk" | Out-Host
    if (Test-Path "android\build") {
        & $Godot --headless --path . --export-release "Android Store" "builds/bloodline.aab" | Out-Host
    } else {
        Write-Host "No AAB: the Android build template is not installed. See documentation\build_guide.md."
    }
} finally {
    Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD, Env:GODOT_ANDROID_KEYSTORE_RELEASE_USER, Env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH -ErrorAction SilentlyContinue
}
$made = Get-ChildItem builds -Include *.apk, *.aab -Recurse | Where-Object { $_.LastWriteTime -gt $started }
if (-not $made) { throw "Nothing was built. Read the messages above." }
$made | Format-Table Name, Length, LastWriteTime
