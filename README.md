# BLOODLINE: THE LAST PROMISE

A 2D side-scrolling action-adventure for Android, made with Godot 4.8 and GDScript. Mabullet, a
former gangster, fights through the criminal underworld to bring his daughter home.

**Status:** step 6, enemies and bosses. Eight enemy types, group fights, three difficulties and the first
boss can be played from "Enemies and boss" in the test menu. There are no levels yet, and all art and
sound is placeholder.

## Requirements

- Godot 4.8 stable with matching export templates
- For Android: JDK 17, plus an Android SDK with platform 36 and build-tools 36.1.0, both set in
  Godot under Editor Settings > Export > Android

## Commands

Run these from the project folder in PowerShell.

```powershell
& "C:\Program Files\Godot\Godot.exe" --path .
```

```powershell
& "C:\Program Files\Godot\Godot.exe" --headless --fixed-fps 60 --path . --script res://tests/run_tests.gd
```

Add `-- input`, `-- player`, `-- ui`, `-- combat`, `-- weapons`,
`-- enemies`, `-- boss` or `-- groups` to run one suite. They can run at the
same time.

```powershell
& "C:\Program Files\Godot\Godot.exe" --headless --path . --export-debug "Android" builds/bloodline-debug.apk
```

After a fresh clone, run Godot once with `--headless --path . --import` before the tests.

| Export preset | CPU | Use |
|---|---|---|
| Android | arm64 | Phones and tablets |
| Android Emulator | x86_64 | Android Studio emulator on a PC |

## Documentation

- [Game design document](documentation/GDD.md)
- [Story bible](documentation/story_bible.md)
- [Architecture](documentation/architecture.md)
- [Controls](documentation/controls.md)
- [Asset register](documentation/asset_register.md)
- [Testing](documentation/testing.md)
- [Release checklist](documentation/release_checklist.md)
