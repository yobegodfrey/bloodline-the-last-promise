# Build and installation guide

## Install a test build
Copy `builds/bloodline-debug.apk` to an Android phone (Android 10 or newer, 64-bit), open it, and allow installing from that source.
Or with a cable and USB debugging on: `adb install -r builds/bloodline-debug.apk`.

## Tools
Godot 4.8 stable with export templates, JDK 17, and an Android SDK with platform 36 and build-tools 36.1.0. Set both paths in Godot under
Editor Settings > Export > Android. After a fresh clone, run Godot once with `--headless --path . --import`.

## Your signing key
Create it once, outside the project folder. Only you should ever have it or its password.

```powershell
& "$env:APPDATA\Godot\java-sdk-17\bin\keytool.exe" -genkeypair -v -keystore "$env:USERPROFILE\Documents\bloodline-release.keystore" -alias bloodline -keyalg RSA -keysize 4096 -validity 10000
```

Keep two backups in different places. If you lose it, you may no longer be able to update the game.

## Before the first release
1. The package name is final: `com.bloodline.thelastpromise`, in all three presets of `export_presets.cfg`. Do not change it, or stores and phones will treat the game as a different app.
2. Raise `version/code` in all presets for every upload, and `config/version` in `project.godot` for every version people see.

## Signed APK and AAB

```powershell
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1
```

It asks for the keystore and its password, uses them for that run only, and writes `builds/bloodline-release.apk`. It also writes
`builds/bloodline.aab`. This needs the Android build template, which is installed in `android/` on this PC and is not in Git. After a fresh clone, install it
again in the Godot editor: Project > Install Android Build Template. The build tools are downloaded once: Gradle 8.14.5 (138 MB) from
services.gradle.org and Android libraries from Google and Maven Central.

| Preset | Makes | For |
|---|---|---|
| Android | APK, 64-bit ARM | Phones, direct installation |
| Android Emulator | APK, x86_64 | Emulator on a PC |
| Android Store | AAB, needs the build template | Google Play |

## Tests
`Godot --headless --fixed-fps 60 --path . --script res://tests/run_tests.gd -- <suite>`. Suites are listed in `tests/run_tests.gd` and can run at the same time.
