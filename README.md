# BLOODLINE: THE LAST PROMISE

A 2D side-scrolling action-adventure for Android, made with Godot 4.8 and GDScript. Mabullet, a
former gangster, fights through the criminal underworld to bring his daughter home.

**Status:** step 14, 0.19.0, full mouse and controller support with pages to change every button, new credits, faster menus and loading, a combat overhaul with bare fists, attacks out of a run and boss chains, every line of dialogue spoken by 51 voices, stages twice as long with 60 new districts, twelve captains, all new sound effects and music, and no more walking. Read the [test report](documentation/test_report.md) and [known issues](documentation/known_issues.md). No placeholder art or sound is left. All twelve levels are playable from the first scene to the epilogue, each with its
own place, rules, boss, story and music. It has run on
an Android emulator and, tested by the owner, on a physical phone. On 31 December 2026 the owner approved everything in 0.19.0, characters, art, voices, music and sound included, and reported that all tests passed.

## Download

- [bloodline-0.19.0.apk](releases/bloodline-0.19.0.apk) for 64-bit Android phones, 116 MB. How to install it: [build guide](documentation/build_guide.md).
- [bloodline-0.19.0-setup.exe](releases/bloodline-0.19.0-setup.exe) installs the game on Windows 10 and 11, 64-bit, 117 MB.

## Credits

Created by **Godfrey Mkandawire**. AI development assistance: Claude, an AI model by Anthropic. Third-party parts are listed in the credits of the game.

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
`-- enemies`, `-- boss`, `-- groups`, `-- brawl`, `-- arsenal`, `-- tactics`, `-- places`, `-- story`, `-- progress`, `-- campaign`, `-- art`, `-- gore`, `-- stages`, `-- audio`, `-- touch`, `-- menus`, `-- grips`, `-- performance`, `-- controls`, `-- displays`, `-- chain`, `-- fuzz`, or a level and difficulty such as `-- level_05_hard`, to run one suite. Suites can run at the
same time, which is much faster than running everything in one go.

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
- [Level design](documentation/level_design.md)
- [Performance](documentation/performance.md)
- [Architecture](documentation/architecture.md)
- [Controls](documentation/controls.md)
- [Asset register](documentation/asset_register.md)
- [Testing](documentation/testing.md)
- [Test report](documentation/test_report.md), [known issues](documentation/known_issues.md), [release notes](documentation/release_notes.md)
- [Build and installation guide](documentation/build_guide.md)
- [Release checklist](documentation/release_checklist.md)

## Voices

How the voices were made, who sounds how, and how to record a changed line: [voices.md](documentation/voices.md).

## Making the audio again

All music and sound effects are calculated by scripts in `tools/audio`. They need Node.js 18 or newer and no packages. The last command packs the result for the game:

```
node tools/audio/build.js builds/audio effects
node tools/audio/build.js builds/audio music
Godot --headless --path . --script res://tools/pack_audio.gd -- builds/audio
```

Names at the end of the first two commands build only those, for example `music street boss`. `node tools/audio/inspect.js builds/audio sheet.png pistol parry` shows sounds as numbers and pictures.

## Licence

MIT, see [LICENSE](LICENSE). Godot Engine has its own notices, shown in the credits of the game.
