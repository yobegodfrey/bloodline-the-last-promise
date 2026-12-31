# Test report, version 0.9.0, 29 December 2026

This is the report for the first complete version, tested on my Windows 11 PC and an Android 17 emulator. At that point I had finished Levels 1 and 2 myself and started Level 3; everything else was played by the test bot, and no real phone or controller had been used.

Since then I have run the game on my phone, and on 31 December 2026 I approved version 0.19.0 after its tests passed. The table is updated where that changed something. Results of later versions are in [testing.md](testing.md).

## Acceptance criteria (GDD section 48)

| # | Criterion | State | Evidence |
|---|---|---|---|
| 1 | Twelve levels playable from beginning to end | Pass | Bot finishes each on every difficulty, and the whole campaign in one save (`chain`) |
| 2 | About 30 minutes per level, playtested | **Not met** | Level 1 took me 9:40 and Level 2 took 6:28. The stages are more than twice as long since 0.16.0, but I haven't timed them again |
| 3 | Easy, Medium and Hard as specified | Pass | `enemies`, `groups`, playthroughs. The numbers were tuned with the bot |
| 4 | Three melee categories | Pass | `combat`, `art` |
| 5 | Three ranged categories | Pass | `weapons` |
| 6 | Weapon statistics matter | Pass | `combat`, `weapons`, `progress` |
| 7 | Weapon switching | Pass | `combat`, playthroughs |
| 8 | Ghost Fury not below 100% | Pass | `combat` |
| 9 | Ghost Fury resets | Pass | `combat` |
| 10 | Enemy classes differ | Pass | `enemies` |
| 11 | Bosses have distinct mechanics | Pass | `boss`, `campaign` |
| 12 | Dialogue and comic panels | Pass | `story`, `campaign`, pictures checked by eye |
| 13 | Several soundtracks and transitions | Pass | `story`, `campaign`, `art`. I approved the sound on 31 December 2026 |
| 14 | Touch controls | Pass on the emulator | All twelve levels finished with touch events only. Also used on my phone |
| 15 | Bluetooth controllers | **Open** | My tests passed, but I didn't note the controller |
| 16 | USB controllers | **Open** | As above |
| 17 | Controller remapping | Pass, simulated | `input` |
| 18 | Hot-plugging | Pass, simulated | `input`, `fuzz` |
| 19 | Menus by controller only | Pass, simulated | `ui`, `progress`. All twelve levels finished with controller events only |
| 20 | Save and load across restarts | Pass | `story`, `chain`, and killed and reopened on the emulator |
| 21 | Checkpoints restore the right state | Pass | `story`, `campaign`: every section of every level |
| 22 | Android builds install and launch | Pass on the emulator | Release build with the optimised engine, signed with a test key |
| 23 | Measured on actual devices | **Not met** | Runs on my phone, but only the emulator was measured. See [performance.md](performance.md) |
| 24 | No critical or blocking defects open | Pass, as far as tested | [Known issues](known_issues.md) |

**20 of 24 pass.** Length (2) and measurements on real devices (23) aren't met yet. For the controllers (15, 16) I still have to write down which ones I used.

## What was run

| Test | Amount | Result |
|---|---|---|
| Rule suites | 14, with the random-press suite | See the final run below |
| Playthroughs by keyboard, all levels and difficulties | 36 | Pass |
| Playthroughs by controller only, all levels on Medium | 12 | Pass |
| Playthroughs by touch only, all levels on Medium | 12 | Pass |
| Whole campaign in one save, reopened after every level | 3 difficulties | Pass |
| Random presses in every section, with interruptions, pauses and lost controllers | 7 different sets | Pass |
| 420 random touches on the release build, on the emulator | 1 | No crash |
| AAB built and signed with a test key, checked with Google's bundletool, turned into an app and started on the emulator | 1 | Pass. This also ran the phone (arm64) version of the engine |

## Found and fixed in this step

| Severity | Problem |
|---|---|
| High | Story scenes ignored taps while another finger rested on the screen, so the game seemed frozen |
| High | The same in menus: Resume did nothing with a thumb still on the stick |
| Medium | Controller vibration could not work on Android: the permission was missing |
| Low | A development test stage was reachable from Practice |
| Low | Hazards could connect to a level that was closing |

## Final run

77 suites on the same version: 14 rule suites, 60 playthroughs of single levels and three whole campaigns. 6,097 checks, no failures.
