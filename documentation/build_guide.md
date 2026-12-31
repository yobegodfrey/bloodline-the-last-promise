# Build and installation guide

## Install the game
Copy `releases/bloodline-0.19.0.apk` to an Android phone (64-bit), open it, and allow installing from that source.
Or with a cable and USB debugging on: `adb install -r releases/bloodline-0.19.0.apk`.

It is the optimised release build, signed with Godot's test key like every build before it, so it installs over them and keeps the save. It is not for a store: that needs
your own key, see below. A phone will not install a version with your key over this one; the game has to be removed first, and its save goes with it.

The file is kept in Git LFS, because GitHub takes no normal file above 100 MB. After a clone without LFS, run `git lfs pull`.

SHA-256: `1ffab5eeb3ab0741b826edf478773ca22063bbf731e65fd7d66d92026f4b02a6`

## Install on Windows
Open `releases/bloodline-0.19.0-setup.exe` (Windows 10 or 11, 64-bit). It installs for one user without administrator rights, adds the Start menu entry and, if wished, one on the desktop.
A newer installer updates the game in place. Uninstall it in Windows Settings under Apps. Saves are in `%APPDATA%\Godot\app_userdata` and stay, also after uninstalling.

The installer has no code signature, so Windows may warn of an unknown publisher: "More info", then "Run anyway". Only a bought certificate changes that.

SHA-256: `61ba9f9a256dc5b35545ddced211829aba9c16cecca6acb4778730a01406455b`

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
| Windows | 64-bit program | The installer |

## Windows installer

```powershell
powershell -ExecutionPolicy Bypass -File tools\build_windows.ps1
```

It exports the "Windows" preset and packs it with Inno Setup 6 (`winget install JRSoftware.InnoSetup`, free) into `builds/`. The script for the installer is `tools/windows/installer.iss`.
For a new version, raise `application/file_version` and `application/product_version` of the preset too; the script stops if they were forgotten.

## Tests
`Godot --headless --fixed-fps 60 --path . --script res://tests/run_tests.gd -- <suite>`. Suites are listed in `tests/run_tests.gd` and can run at the same time.
