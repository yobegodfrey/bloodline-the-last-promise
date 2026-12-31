# Performance

The goal is 60 frames per second on a normal phone. The game runs on mine, but I haven't measured the frame rate there yet, or picked a reference phone, so I can't say the goal is met. All numbers below come from the PC and the emulator.

## Profiles (Settings, "Graphics")

| | Quality | Performance |
|---|---|---|
| Edge smoothing | 2x | None |
| Glows, rain, embers, dust, mist, moon | Yes | Simplified or none |
| Resolution | The screen's own | At most 1080 lines |
| Enemy poses redrawn | Every picture | Every second picture. Movement stays smooth |

Phones with less than 3 GB of memory start with Performance. "Save battery" caps both profiles at 30 frames per second. Fast screens are capped at 60, because the game itself only moves 60 times a second and anything more would just drain the battery. "Show frame rate" shows the average and the slowest frame.

## Processor time per frame

The same casino fight on Hard, in a debug build on the Android emulator. At 60 frames per second, one frame has 16.7 ms.

| Build | Processor | Graphics |
|---|---|---|
| Step 10 | 7.0 to 8.3 ms | about 2 ms |
| Step 11, Quality | 4.6 to 5.1 ms | 5 to 7 ms with 4x smoothing, since lowered to 2x and not measured again |
| Step 11, Performance | 3.0 to 4.3 ms | 1 to 2 ms |

What helped most: heads, bodies, limbs and weapons are drawn once, kept, and then only moved around (`InkBatch.stamp`). The HUD goes out as one mesh with its text on top. Enemies outside the view aren't redrawn, and hit and shot effects are reused instead of created again.

## Version 0.19.0, on the PC, without graphics

| | 0.18.0 | 0.19.0 |
|---|---|---|
| Building the main menu | 36 ms | 2 ms |
| Building the pause menu | 11 ms | 1 ms |
| Opening Level 2 and Level 5 | 27 ms | 16 to 18 ms |
| One frame: boss of Level 12 | 1.24 ms | 1.10 ms |
| One frame: slot hall of Level 9 | 1.07 ms | 1.04 ms |
| One frame: yard of Level 3 | 1.18 ms | 1.16 ms |

The menu and loading times compare the two versions. The frame times compare 0.19.0 before and after the optimisation, three runs each. The gain per frame is small because most of the time goes into drawing the figures, and that was already optimised. Caching the names of body parts was tried too, but it saved next to nothing, so it was dropped.

To make sure an optimisation doesn't change the fights, run `run_tests.gd -- trace_12_hard_boss` on both versions. It plays the same fight with the same luck and prints a fingerprint of every position, health bar and state. The two have to match.

## Memory and loading, on the emulator

| | Result |
|---|---|
| Whole app | 285 to 300 MB, of which the game's own data is about 115 MB |
| Video memory | About 90 MB, including edge smoothing |
| All twelve levels opened twice in a row | No growth, nothing left behind |
| Opening a level | About 0.1 s; the first one after starting the app 0.45 s |
| Starting the app | About 2.6 s |

Levels load on another thread behind the ink wipe.

## Don't trust the emulator's frame rate

The same build and scene ran at 30 fps on one launch and 58 on the next, and sat at exactly 30 even when paused with nothing on screen. After a few hours it dropped from 55 to 24 fps in one scene, with an older build as well. Compare processor time instead, and judge the frame rate only on a real phone.

## Still to do on a real phone

1. Pick a reference phone and note its model, Android version and memory.
2. Turn on "Show frame rate" and play Levels 2, 9 and 12 in both profiles.
3. Play for 20 minutes and see whether it gets hot or slows down.
4. Write the results here.
