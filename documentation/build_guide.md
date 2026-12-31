# Build and installation guide

## Installing on Android

Copy `releases/bloodline-0.19.0.apk` to a 64-bit Android phone, open it, and allow installing from that source when Android asks. With a cable and USB debugging switched on, this does the same:

```powershell
adb install -r releases/bloodline-0.19.0.apk
```

The APK is signed with Godot's test key, like every build before it. That means it installs over them and keeps your save. It also means it can't go to a store, which needs my own key (see below). Once there is a version with that key, phones will refuse to install it over this one: the game has to be removed first, and the save goes with it.

SHA-256: `1ffab5eeb3ab0741b826edf478773ca22063bbf731e65fd7d66d92026f4b02a6`

## Installing on Windows

Open `releases/bloodline-0.19.1-setup.exe` on Windows 10 or 11 (64-bit) and follow the steps. It doesn't need administrator rights. You get a Start menu entry and, if you like, a desktop shortcut.

Windows may warn about an unknown publisher, because the installer isn't signed. Click "More info", then "Run anyway". Only a paid certificate would make the warning go away.

To update, just run the newer installer. To remove the game, use Windows Settings > Apps. Saves live in `%APPDATA%\Godot\app_userdata` and stay there either way.

The game starts in a window. For full screen, press F11 or Alt+Enter, or go to Settings > Window mode. It remembers what you chose.

SHA-256: `d9f09ab5b18d8c80a2f674c35c577d8410fdba9bfa462e7a5f8aadbeef43eaa4`

## If you cloned the repository

The files in `releases` are stored with Git LFS, since GitHub doesn't accept normal files over 100 MB. If you only see tiny text files there, install Git LFS and run `git lfs pull`.

## What you need to build

- Godot 4.8 stable with its export templates.
- For Android: JDK 17 and an Android SDK with platform 36 and build-tools 36.1.0. Set both paths in Godot under Editor Settings > Export > Android.
- For the Windows installer: Inno Setup 6, which is free.

After a fresh clone, run Godot once with `--headless --path . --import`.

| Export preset | Makes | Used for |
|---|---|---|
| Android | APK, 64-bit ARM | Phones |
| Android Emulator | APK, x86_64 | The emulator on a PC |
| Android Store | AAB | Google Play |
| Windows | 64-bit program | The installer |

## Raising the version

1. `config/version` in `project.godot`: the number players see.
2. `version/code` in all three Android presets: one higher for every upload.
3. `application/file_version` and `application/product_version` in the Windows preset. The build script stops if you forget this one.

Never change the package name, `com.bloodline.thelastpromise`. Stores and phones would treat the game as a different app.

## Building the Windows installer

```powershell
powershell -ExecutionPolicy Bypass -File tools\build_windows.ps1
```

This exports the game and packs it into `builds/bloodline-<version>-setup.exe`. If Inno Setup is missing, get it with `winget install JRSoftware.InnoSetup`. What the installer does is written in `tools/windows/installer.iss`.

## Creating the signing key

This has to be done once, before the first store release. Keep the key outside the project folder, and don't share the file or its password with anyone.

```powershell
& "$env:APPDATA\Godot\java-sdk-17\bin\keytool.exe" -genkeypair -v -keystore "$env:USERPROFILE\Documents\bloodline-release.keystore" -alias bloodline -keyalg RSA -keysize 4096 -validity 10000
```

Keep two backups in different places. If the key is lost, the game may never get another update.

## Building for the store

```powershell
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1
```

The script asks for the key and its password, uses them for that one run and doesn't write them down. You get `builds/bloodline-release.apk` and `builds/bloodline.aab`.

The AAB needs Android's build template. It lives in `android/`, which isn't in Git, so after a fresh clone install it again in the Godot editor: Project > Install Android Build Template. The first build downloads Gradle (138 MB) and some Android libraries.
