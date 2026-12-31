# BLOODLINE: THE LAST PROMISE

A 2D side-scrolling beat-'em-up for Android and Windows, made in Godot 4.8 with GDScript.

Mabullet walked away from a life of crime to raise his daughter, Nia. On the night of her birthday his old bosses take her, and he goes back in to bring her home.

All twelve levels can be played from the opening scene to the epilogue. Each has its own part of the city, its own rules, a captain, a boss and its own music. You fight with four melee styles and three guns, on Easy, Medium or Hard, using touch, a controller, or keyboard and mouse. Every line of dialogue is spoken.

The current version is **0.19.1**. The [release notes](documentation/release_notes.md) say what is new, and the [known issues](documentation/known_issues.md) say what isn't perfect yet.

## Download

- **Windows 10 and 11, 64-bit:** [bloodline-0.19.1-setup.exe](releases/bloodline-0.19.1-setup.exe), 117 MB
- **Android, 64-bit phones:** [bloodline-0.19.0.apk](releases/bloodline-0.19.0.apk), 116 MB. Version 0.19.1 only changed the Windows game, so there is no newer APK.

The [build and installation guide](documentation/build_guide.md) explains how to install both.

## Credits

Created by **Godfrey Mkandawire**, with AI development assistance from Claude, a model by Anthropic. Everything made by others is listed in the game's credits.

## Working on the game

You need Godot 4.8 stable with its export templates. Android builds also need JDK 17 and an Android SDK with platform 36 and build-tools 36.1.0; set both paths in Godot under Editor Settings > Export > Android.

After a fresh clone, let Godot import everything once:

```powershell
& "C:\Program Files\Godot\Godot.exe" --headless --path . --import
```

Start the game:

```powershell
& "C:\Program Files\Godot\Godot.exe" --path .
```

Run all the tests, or add `-- combat` or another suite's name to run just that one:

```powershell
& "C:\Program Files\Godot\Godot.exe" --headless --fixed-fps 60 --path . --script res://tests/run_tests.gd
```

The names are at the top of `tests/run_tests.gd`. `level_05_hard` plays one level on one difficulty. Suites don't depend on each other, so running several at once saves a lot of time.

Make a debug APK:

```powershell
& "C:\Program Files\Godot\Godot.exe" --headless --path . --export-debug "Android" builds/bloodline-debug.apk
```

Release builds and the Windows installer are covered in the [build guide](documentation/build_guide.md).

### Changing the sound

The music and sound effects are calculated by scripts in `tools/audio`. They need Node.js 18 or newer and no extra packages. The last command packs the result for the game:

```
node tools/audio/build.js builds/audio effects
node tools/audio/build.js builds/audio music
Godot --headless --path . --script res://tools/pack_audio.gd -- builds/audio
```

To rebuild only a few, put their names at the end, for example `music street boss`. If you want to look at a sound, `node tools/audio/inspect.js builds/audio sheet.png pistol parry` turns it into numbers and a picture.

Voices work differently: see [voices.md](documentation/voices.md).

## Documentation

| Read this | For |
|---|---|
| [Game design document](documentation/GDD.md) | The original plan for the whole game |
| [Story bible](documentation/story_bible.md) | Characters, plot and how people talk |
| [Level design](documentation/level_design.md) | What happens where, and how to add a district |
| [Controls](documentation/controls.md) | Every button on every device, and all moves |
| [Architecture](documentation/architecture.md) | How the code fits together |
| [Testing](documentation/testing.md) and [test report](documentation/test_report.md) | What was tested, and the bug list |
| [Performance](documentation/performance.md) | Measurements, and what still has to be measured |
| [Asset register](documentation/asset_register.md) and [voices](documentation/voices.md) | Where art, sound and voices come from |
| [Build and installation guide](documentation/build_guide.md) and [release checklist](documentation/release_checklist.md) | Getting the game out |

## Licence

MIT, see [LICENSE](LICENSE). Godot Engine has its own notices, which are shown in the game's credits.
