# Test report, version 0.9.0, 29 December 2026

Tested on one Windows 11 PC and one Android 17 emulator (x86_64, 2400 x 1080). **No physical phone, no physical controller and no person other
than the owner, who has finished Levels 1 and 2 and begun Level 3 on the PC, has been part of testing.**

**Since then:** the owner used a physical phone, approved everything in 0.19.0 on 31 December 2026 and reported that all tests passed. The devices were not noted. Results of later versions are in [testing.md](testing.md).

## Acceptance criteria (GDD section 48)

| # | Criterion | State | Evidence |
|---|---|---|---|
| 1 | Twelve levels playable from beginning to end | Pass | Bot finishes each on every difficulty, and the whole campaign in one save (`chain`) |
| 2 | About 30 minutes per level, playtested | **Not met** | Level 1 took the owner 9:40 and Level 2 took 6:28. Estimated 5 to 13 minutes each. Levels 4 to 12 were never played by a person |
| 3 | Easy, Medium and Hard as specified | Pass | `enemies`, `groups`, playthroughs. The numbers are not playtested |
| 4 | Three melee categories | Pass | `combat`, `art` |
| 5 | Three ranged categories | Pass | `weapons` |
| 6 | Weapon statistics matter | Pass | `combat`, `weapons`, `progress` |
| 7 | Weapon switching | Pass | `combat`, playthroughs |
| 8 | Ghost Fury not below 100% | Pass | `combat` |
| 9 | Ghost Fury resets | Pass | `combat` |
| 10 | Enemy classes differ | Pass | `enemies` |
| 11 | Bosses have distinct mechanics | Pass | `boss`, `campaign` |
| 12 | Dialogue and comic panels | Pass | `story`, `campaign`, pictures checked by eye |
| 13 | Several soundtracks and transitions | Pass | `story`, `campaign`, `art`. Approved by the owner on 31 December 2026 |
| 14 | Touch controls | Pass on the emulator | All twelve levels finished with touch events only. Two real thumbs not tested |
| 15 | Bluetooth controllers | **To be noted** | The owner reported that all tests passed, without naming a controller |
| 16 | USB controllers | **To be noted** | As above |
| 17 | Controller remapping | Pass, simulated | `input` |
| 18 | Hot-plugging | Pass, simulated | `input`, `fuzz` |
| 19 | Menus by controller only | Pass, simulated | `ui`, `progress`. All twelve levels finished with controller events only |
| 20 | Save and load across restarts | Pass | `story`, `chain`, and killed and reopened on the emulator |
| 21 | Checkpoints restore the right state | Pass | `story`, `campaign`: every section of every level |
| 22 | Android builds install and launch | Pass on the emulator | Release build with the optimised engine, signed with a test key |
| 23 | Measured on actual devices | **Not met** | Emulator only. See [performance.md](performance.md) |
| 24 | No critical or blocking defects open | Pass, as far as tested | [Known issues](known_issues.md) |

**20 of 24 pass. Two are not met (2, 23), and two wait for the controller and connection to be noted (15, 16).**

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
77 suites started at the same version: 14 rule suites, 60 single-level playthroughs and three whole campaigns. **6097 checks, no failures.**
