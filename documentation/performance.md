# Performance

**Target:** 60 frames per second on an agreed reference phone. **The game runs on the owner's phone (31 December 2026), but no frame rate was noted and no reference phone is agreed, so the target is not confirmed.**

## Profiles (Settings, "Graphics")

| | Quality | Performance |
|---|---|---|
| Edge smoothing | 2x | None |
| Glows, rain, embers, dust, mist, moon | Yes | Simplified or none |
| Resolution | The screen's own | At most 1080 lines |
| Enemy poses redrawn | Every picture | Every second picture. Movement stays smooth |

A phone reporting less than 3 GB of memory starts with Performance. "Save battery" limits either profile to 30 pictures a second. On screens faster
than 75 Hz the limit is 60, because the game advances 60 times a second. "Show frame rate" displays the average and the slowest frame.

## Processor time per frame

Same casino fight on Hard, on the Android emulator (debug build). One frame at 60 per second may take 16.7 ms.

| Build | Processor | Graphics |
|---|---|---|
| Step 10 | 7.0 to 8.3 ms | about 2 ms |
| Step 11, Quality | 4.6 to 5.1 ms | 5 to 7 ms with 4x smoothing, since lowered to 2x and not measured again |
| Step 11, Performance | 3.0 to 4.3 ms | 1 to 2 ms |

**What made the difference:** heads, bodies, limbs and weapons are stored once drawn and then only moved (`InkBatch.stamp`); the HUD goes out as one mesh with
its text on top, every second picture; enemies outside the view are not redrawn; impact and shot effects are reused.

## Version 0.19.0, on the PC, without graphics

| | 0.18.0 | 0.19.0 |
|---|---|---|
| Building the main menu | 36 ms | 2 ms |
| Building the pause menu | 11 ms | 1 ms |
| Opening Level 2 and Level 5 | 27 ms | 16 to 18 ms |
| One frame: boss of Level 12 | 1.24 ms | 1.10 ms |
| One frame: slot hall of Level 9 | 1.07 ms | 1.04 ms |
| One frame: yard of Level 3 | 1.18 ms | 1.16 ms |

The frame times compare the same code before and after the optimisation, three runs each. Most of a frame is drawing the figures, and that was already stored and only moved. Storing the
names of body parts as well was tried and left out: 0.3 of 2.4 microseconds.

**Proof that nothing changed:** `run_tests.gd -- trace_12_hard_boss` plays with fixed luck and prints a fingerprint of all positions, health and states. Run it on two versions and compare.

## Memory and loading, on the emulator

| | Result |
|---|---|
| Whole app | 285 to 300 MB, of which the game's own data is about 115 MB |
| Video memory | About 90 MB, including edge smoothing |
| All twelve levels opened twice in a row | No growth, nothing left behind |
| Opening a level | About 0.1 s; the first one after starting the app 0.45 s |
| Starting the app | About 2.6 s |

Levels load on another thread behind the ink wipe.

## Frame rate on the emulator is not a reliable measure

The same build and scene gave 30 or 58 fps on different launches, and exactly 30 even when paused with nothing on screen. After hours of
use the emulator fell from 55 to 24 fps in one scene, for this build and step 10's alike. Compare processor time instead, and judge frame rate on phones only.

## Phone measurements, still to do

1. Agree a reference phone and note model, Android version and memory.
2. Turn on "Show frame rate" and play Levels 2, 9 and 12 in both profiles.
3. Play for 20 minutes and note whether it gets hot or slower.
4. Record the results here.
