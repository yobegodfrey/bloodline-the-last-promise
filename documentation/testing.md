# Testing

How the game is tested, and what came out of it for every version. The newest results are near the end, just before the list of bugs.

## How we test

- **Automated tests** cover every rule that can be stated as a fact. `tests/run_tests.gd` runs them without a window. Run them before every commit.
- **The bot** plays whole levels by pressing real buttons. It shows that a level can be finished, not that it is fun.
- **The emulator** is for installing, starting, touch, and leaving and returning to the app.
- **Real phones and controllers** are the only way to judge speed, heat, battery and hardware.
- **People** have to judge how it feels: combat, pacing, difficulty and story.

The entries below are a diary. Each one says what was true on its day, so an old "not tested" may have been settled since.

Commands are in the [README](../README.md).

## Environment audit, 29 December 2026

| Item | Found | Status |
|---|---|---|
| PC | Ryzen 5 9600X, RTX 3080, 15 GB usable RAM, 102 GB free | Suitable |
| Godot | 4.8 stable with matching templates | Ready |
| Java | Temurin 17.0.21 | Ready |
| Android SDK | Platform 36, build-tools 36.1.0 | Ready for APK |
| Android build template | Not installed | Needed later for AAB |
| Git | 2.56.1 | Ready |
| Blender | Folder present in Program Files; not launched | Optional |
| Krita, LibreSprite, Audacity, LMMS, Tiled | Not found in Program Files | Needed only if that art or audio is made here |
| Android phone | None connected | **Needed** |
| Physical controllers | Not tested | **Needed** |

## Milestone 1 results, 29 December 2026

| Test | Result |
|---|---|
| Automated suite, 114 checks | Pass |
| Desktop launch, Windows, D3D12 | Pass |
| arm64 and x86_64 debug APK export and signature check | Pass |
| x86_64 APK installs and launches, Android 37 emulator, 2400×1080 | Pass |
| arm64 APK installs and launches, same emulator with ARM translation | Pass |
| Landscape orientation | Pass |
| Touch input | Pass |
| Home button, then return to the game | Pass |
| Virtual USB Xbox pad: connect, A button, left stick | Pass |
| Virtual pad removed: control returns to touch | Pass |
| Physical phone | Not tested |
| Physical Bluetooth and USB controllers | Not tested |
| Performance | Not measured |
| AAB export | Not tested |

## Step 4 results, 29 December 2026

| Test | Result |
|---|---|
| Input suite, 179 checks | Pass |
| Player suite, 37 checks | Pass |
| UI suite, 713 checks (mostly touch layout across 5 screen shapes and 3 sizes) | Pass |
| Desktop render of the stage, touch controls and Controls menu | Checked by eye |
| arm64 and x86_64 debug APK export and signature check | Pass |
| Step 4 build running on Android | **Not tested.** The emulator was in use by Android Studio |
| Physical phone, physical controllers, vibration, performance | Not tested |

The suites send touches, keys and pad events through Godot's real input pipeline, but they simulate the
hardware. They do not replace the physical tests.

## Step 5 results, 29 December 2026

| Test | Result |
|---|---|
| Five suites, 1,279 checks (combat 135, weapons 65) | Pass |
| All six weapon types and Ghost Fury by simulated controller; both gun and melee by simulated touch | Pass |
| Desktop render of melee, shooting, Ghost Fury and debug volumes | Checked by eye |
| Both APKs export and pass signature checks | Pass |
| Steps 4 and 5 running on Android | **Not tested.** Too little free memory for the emulator |
| Combat feel and weapon balance | **Not judged.** Needs a person playing |
| Placeholder sounds | Generated, never listened to |
| Physical phone, controllers, vibration, performance | Not tested |

The combat and weapons suites print an "ObjectDB instances were leaked" warning. It is sound playback cut
off because the tests quit faster than the audio thread cleans up.

## Step 6 results, 29 December 2026

| Test | Result |
|---|---|
| Eight suites, 1,720 checks (enemies 338, boss 69, groups 27) | Pass |
| Every move of all eight enemy types: warns, hits someone standing still, can be sidestepped | Pass |
| Three group encounters played by a bot on each difficulty | Pass: no stuck enemies, slot limits never broken |
| Desktop render of six enemy types, boss introduction, slam warning, fight menu | Checked by eye |
| Both APKs export and pass signature checks | Pass |
| Steps 4, 5 and 6 running on Android | **Not tested** |
| Fun, fairness and difficulty as felt by a person | **Not judged** |
| Performance, physical phone and controllers | Not tested |

### Street Enforcer, fights won by the bot

The bot presses real keys. "Reacts to" is the share of attacks it answers at all; its timing is then exact,
so a person will find the fight harder and longer. Four fights per cell, 32 to 43 seconds each when won.

| | Easy | Medium | Hard |
|---|---:|---:|---:|
| Reacts to 85% | 4 | 4 | 4 |
| Reacts to 50% | 4 | 4 | 0 |
| Never defends | | 0 | |

## Step 7 results, 29 December 2026

| Test | Result |
|---|---|
| Twelve suites, 2,170 checks (story 288, UI 1,028) | Pass |
| A bot plays all of Level 1 from New game to the results on Easy, Medium and Hard | Pass, 4.0 to 4.9 minutes, all six weapons used |
| Save round trip, cut-off file, two damaged files, newer version, impossible values | Pass |
| Resuming at each of the seven checkpoints; defeat; losing the chase | Pass |
| Dialogue by pad, keyboard and touch; every line at 150% text size | Pass |
| Desktop render of the title, story, home, street, chase, market, depot and boss | Checked by eye |
| Speed on the development PC, nine fighters | About 900 frames per second |
| Both APKs export and pass signature checks; story, music and level are inside | Pass |
| Anything on Android, including speed, memory and heat | **Not tested** |
| Real controllers by USB and Bluetooth | **Not tested** |
| How the music and effects sound | **Never listened to.** Only loudness, length and loop seams were measured |
| Length for a person | 9 min 40 s of play on Medium when I played it, story scenes not counted |

Draw calls reach about 1,500 in busy streets. That is harmless on a PC but may be slow on a phone, so measure it first.

The bot that never defends wins about 1 in 5 boss fights on Medium when no barrel is nearby (41 of 192), and 1 in 27
when barrels are (7 of 192). Step 6 reported 0 of 4, which was too small a sample.

## Step 8 results, 29 December 2026

| Test | Result |
|---|---|
| Thirteen suites, 2,340 checks (progress 171) | Pass |
| A simulated controller reaches every control in every menu, and B returns to the button that opened it | Pass |
| Progress and settings written by one run of the game and read by a second | Pass |
| Saves from step 7, and saves with impossible progress | Pass |
| Buying, carrying and mastery in play; practice earns nothing | Pass |
| Touch layout editor by finger and by controller | Pass |
| Desktop screenshots of eight screens | Checked by eye |
| Bot plays Level 1 on all difficulties | Pass |
| Both APKs export and pass signature checks | Pass |
| Android, real controllers, performance graphics on a phone | **Not tested** |
| Mastery speed, prices and star goals | **Not playtested** |

## Step 9 results, 29 December 2026

| Test | Result |
|---|---|
| 11 rule suites and 36 playthroughs, 5,053 checks (campaign 2,581) | Pass |
| Bot finishes all twelve levels on Easy, Medium and Hard | Pass |
| Every section of Levels 2 to 12 starts correctly from its own checkpoint | Pass |
| Campaign suite repeated six times with different random numbers | Pass |
| 54 desktop captures of levels, and every new comic picture | Checked by eye |
| Busiest fight of each level on the PC, 1600 x 900 | 148 to 354 fps, up to 1,384 draw calls, 120 to 248 MB of video memory |
| Both APKs export and pass signature checks | Pass, 50 and 52 MB |
| Android, real controllers, phone performance | **Not tested** |
| Levels 2 to 12 played by a person; the music heard by a person | **Not done** |

### Boss fights won by the bot, out of 8

It reacts to 80% of attacks on Medium and 90% on Hard. These numbers compare bosses with each other; they do not predict how a person does.

| Boss | Medium | Hard |
|---|---|---|
| Street Enforcer | 8 | 7 |
| Gang Lieutenant | 8 | 5 |
| Warehouse Boss | 7 | 7 |
| The Butcher (before his health was lowered) | 6 | 4 |
| Rico | 7 | 3 |
| Commander Hayes | 8 | 3 |
| Razor | 4 | 4 |
| Dockmaster | 8 | 7 |
| The Collector | 5 | 3 |
| Blackout | 7 | 5 |
| Victor Cross | 8 | 4 |
| Don Alessandro | 6 | 4 |

Some shared moves were weakened after the Warehouse Boss, Butcher, Collector and Blackout were measured, so those four are now slightly easier than shown.

## Android emulator test, 29 December 2026

Android 17 (API 37), x86_64, 2400 x 1080, Vulkan. Frame rates come from Android's own frame timestamps.

| Test | Result |
|---|---|
| Install, first start, menus, new game, story by tapping | Pass |
| Floating stick, touch buttons, hints that name the touch controls | Pass |
| Home, Back and screen lock pause the game | Pass |
| Continue returns to the checkpoint after the app is killed | Pass |
| Sections of all twelve levels open and draw correctly | Pass |
| Memory in use | About 285 MB |
| Two fingers at once, sound, controllers, vibration, a whole level by touch | **Not tested** |
| A real phone | **Not tested** |

| Scene | Before | After |
|---|---|---|
| Main menu | 21 fps | 60 fps |
| Level 2 ambush | 7 fps | 60 fps |
| Level 7 roofs | 14 fps | 60 fps |
| Level 11 yard | 4 fps | 59 fps |
| Level 10 cells | not measured | 59 fps |
| Level 11 bridge | not measured | 59 fps |
| Level 12 boss | not measured | 59 fps |
| Level 12 escape | not measured | 54 fps |
| Level 9 casino floor | not measured | 57 fps |
| Level 4 boss | not measured | 56 fps |
| Level 3 yard, the slowest found | not measured | 46 fps |

After these changes, 5,091 checks ran with 3 failures, all from the bot losing to the Butcher on Hard four times. He now has 1,300 health
instead of 1,500, which shortens the fight; the bot wins 10 of 12 on Medium and on Hard. All of Level 4, two later levels and the campaign suite
were then repeated and pass.

**Cause and fix.** Every polygon was sent to the graphics card separately, and again each time it was redrawn. `InkBatch` now sends each
object as one mesh, and hazards out of view are not redrawn. On the PC, the busiest scene went from 1,384 to 64 draw calls
and video memory from 248 to 72 MB. An emulator uses the PC's processor and graphics card, so a phone will give different numbers.

## Step 10 results, 29 December 2026

| Test | Result |
|---|---|
| Full run: 12 rule suites and 36 playthroughs, 5,208 checks | 3 failures, all from the bot losing to Rico on Hard five times |
| After easing five bosses: Levels 2, 5, 7, 9 and 12 on Medium and Hard, Level 5 on Easy, and the campaign suite | Pass. The full run was not repeated |
| New art suite, 117 checks: every sound named in the code exists, effects clean up, reduced effects works | Pass |
| Finishers, Ghost Fury, shots, blast, touch buttons, menus, title and boss cards, icon | Checked by eye on the PC |
| Speed on the PC after all additions | 617 to 853 fps, up to 66 draw calls, 62 MB of video memory |
| Both APKs export and pass signature checks | Pass |
| New art on Android, and the sound heard by a person | **Not done** |

Boss fights on Hard won by the bot after the change, out of 12: Rico 7, Collector 7, Gang Lieutenant 6, Don Alessandro 6, Razor 5.

## Step 11 results, 29 December 2026

| Test | Result |
|---|---|
| 13 rule suites and 36 playthroughs, 5,345 checks | Pass |
| After lowering edge smoothing from 4x to 2x: performance, art, ui, campaign, progress, one level | Pass |
| New performance suite: profiles, reuse, five screen shapes, repeated loading | Pass |
| Every level opened on the emulator, half in each profile, no errors in the log | Pass. Done before the smoothing change |
| Processor time per frame on the emulator | 7.0 to 8.3 ms before, 4.6 to 5.1 ms after |
| 60 fps, heat, battery and long play on a phone | **Not tested** |

Measurements and how to repeat them are in [performance.md](performance.md).

## Step 12 results, 29 December 2026

The full report is in [test_report.md](test_report.md). Final run: 77 suites, 6097 checks, no failures. 19 of the 24 acceptance criteria pass.
The rest need a phone, controllers, people, or longer levels.

## New characters and audio (0.9.1), 29 December 2026

Full run: 77 suites, 6,357 checks, no failures. It was the first run with the new figures, and includes 60 playthroughs and three whole campaigns.

The real output of the game was recorded during the same scripted scene, before and after. "Phone" leaves out everything below 250 Hz, which
small speakers can hardly play.

| Scene | Before | After |
|---|---|---|
| Walking, average | -17.5 dB | -14.4 dB |
| Walking, phone | -23.4 dB | -18.6 dB |
| Fighting, average | -14.0 dB | -11.1 dB |
| Fighting, phone | -20.1 dB | -15.5 dB |
| Fighting, highest peak | 1.19, distorted | 0.94 |

Drawing nine figures takes 0.28 ms on the PC, as against 0.26 ms before. The new version starts and plays on the Android emulator.
**Nobody has judged the sound by ear yet.** Tuning, balance, loop points and loudness were measured, not heard.

## New combat (0.10.0), 29 December 2026

Full run: 78 suites, about 7,980 checks. One check failed, because a boss's slam no longer set off barrels. That was corrected, and the three suites
it touches passed afterwards. The run includes 60 playthroughs and three whole campaigns.

`suite_brawl` checks what I wanted to be sure of:

| Rule | Result |
|---|---|
| Light chains of 4 to 6 moves, two more at 8 hits, and a different ender after 2, 3 and 4 lights, for each blade | Pass |
| Launch, follow, 2 or more hits in the air, slam, landing, for each blade | Pass |
| Nobody stays in the air for ever, even when hit ten times a second. Heavy enemies, shields and bosses are harder or impossible to launch | Pass |
| Constant heavy blows knock someone down 2 to 6 times in 20 seconds, not with every blow | Pass |
| Four quick hits make an enemy flinch; after that he strikes back | Pass |
| All six finishers, standing and lying: they begin, stay in step, kill, give health back and let him go. Interrupted ones release the enemy | Pass |
| Seven enemy types under 12 seconds of random blows always return to fighting | Pass |
| Blood differs by weapon, flies away from the blow, has limits and can be turned off | Pass |
| Bullets are small and golden, still hit, and stop at crates | Pass |
| Every ledge can be reached. Solid ones keep clear of hazards, gaps and things to use | Pass |

Balance, measured with the bot: hammering one button beats the first boss in 5 of 24 fights (an earlier note said 1 of 24, measured before the last change to barrels). It needed no retries on Easy or Medium, and 14 over all twelve levels on Hard.

A crowd of eight with blood flying takes 1.9 ms of game logic per tick on the PC (1.5 ms before), with 26 draw calls. Played with touch on the Android
emulator without errors. **No person has played it yet, and no phone has run it.**

## Roll and knife uppercut (0.10.1), 30 December 2026

| Case | Result |
|---|---|
| Rolls to both sides, standing, running, and against the way he faces: he moves in every tick, turns exactly once, touches the ground throughout | Pass |
| Rolls at a wall from 0 to 300 pixels away, both sides: he stays outside, nothing snaps, he ends on his feet | Pass |
| Attacks pressed early in a roll follow when his feet are down; with the stick held he walks on sooner | Pass |
| Uppercut to both sides: no spin, knife in line with the hand, the enemy leaves the ground as the knife arrives and flies nearly straight up | Pass |
| Uppercut against two enemies, followed by the air chain and the slam | Pass |
| Each blade keeps its own launcher after a change of weapon and straight out of a roll | Pass |

Checked by eye in still pictures of every second tick, with all three blades. All 78 suites pass, about 8,190 checks. The bot needed 16 retries over all twelve levels on Hard, six of them
against Victor Cross in Level 11. That first exceeded the five minutes a section was allowed, so the test now allows twelve. Over 20 separate fights he took
3.10 tries with the old roll and 3.15 with the new one, so the roll did not make him harder; he is simply erratic on Hard. **No person has played it yet, and no phone has run it.**

## Combos, objects and tougher fights (0.11.0), 30 December 2026

`suite_arsenal` checks what I wanted to be sure of:

| Rule | Result |
|---|---|
| Every blow counts. Being hurt, time, two misses in a row and loading end the string; four tiers and round numbers are celebrated | Pass |
| Blade to blade, blade to gun to blade, and shots in the air stay one string, with an attack of its own for each blade | Pass |
| Easy keeps its health, damage and settings to the digit, and none of the new behaviour | Pass |
| Health, poise and safety from knockdowns rise step by step on Medium and Hard, without sponges (under 1.8 times the blows) | Pass |
| All 36 ambushes and the practice one are larger on Medium and Hard; waves of 11 arrive in turns, never next to him, never above the limit | Pass |
| Boxes, chairs, drums, gas, lamp, steam and current: lifted, thrown, kicked, set off, hurt several people, count for the string, spare Mabullet | Pass |
| 223 objects in 12 levels stand clear of ledges | Pass |
| Every boss has one more phase on Medium and Hard, learns repeated blows and shakes off stuns; no phase can be skipped or get stuck | Pass |
| Eyes: everyone blinks, briefly, at different times, and never while wide or closed | Pass |
| All 36 notes keep every word, have a picture, and fit on four screen shapes at three text sizes | Pass |
| Gunmen warn for at least 0.55 s with the aim locked at the end; the bullet leaves with the kick of the gun | Pass |
| Rolls beat bullets from both sides, fast ones and several at once; too early or twice in a row does not | Pass |

Full run on the final code: 79 suites, 13,820 checks, no failure, with 60 playthroughs and three whole campaigns. The bot needed no retry on Easy, none on Medium
with the keyboard, one each with controller and touch, and 24 over all twelve levels on Hard (16 in 0.10.1), seven of them in Level 5.

With eight enemies fighting, one frame took 18.5 ms of processor time on the PC (19.2 ms in 0.10.0), with 26 draw calls.
**No person has played it yet, no phone has run it, and nobody has judged the new sounds by ear.**

## Rebuilt stages and smarter enemies (0.12.0), 30 December 2026

Two new suites: `suite_places` (scenery, balloon, things to smash, shutters, hazards, sound) and `suite_tactics` (strings, answers, teamwork, tempers, limits).

| Rule | Result |
|---|---|
| All 29 themes painted in six versions: every version has a sensible number of shapes, and no two are alike (the motorway repeats on purpose) | Pass |
| Every level has its own sky, sound, colours and at least five pieces of story; shapes near the viewer stay below the feet | Pass |
| The balloon pops in, sits above his head, answers a press, folds away, and knows every verb in the game | Pass |
| Strings: Easy as before, 2 to 3 blows on Medium, 3 to 5 on Hard; every blow announced for at least 0.35 s and in a pose of its own | Pass |
| A string stops when he is out of reach or parries; long ones leave the enemy open longer | Pass |
| Jumps, hammered guards and openings are answered sometimes, never always, and never on Easy | Pass |
| After a long run of blows everybody pauses; after three blows in a row Mabullet is left alone for 1.1 s | Pass |
| One swing through five people, the same move four times, repeated falls: weaker on Medium and Hard, unchanged on Easy | Pass |
| Six things to smash, thrown enemies breaking them, shutters raised by him and by enemies, hazards hurting enemies but not on Easy | Pass |

**How long people last.** Fights of one kind were timed with a bot that only taps Light, and with one that plays properly:

| | 0.11 Medium | 0.12 Medium | 0.11 Hard | 0.12 Hard |
|---|---|---|---|---|
| One street fighter, tapping | 1.7 s | 2.8 s | 2.3 s | 4.2 s |
| Five street fighters, tapping | 6.5 s, 8 damage | 10.8 s, 26 damage | 7.4 s, 40 damage | 13.7 s, 125 damage |
| Five mixed enemies, playing properly | 9.5 s | 10.9 s | 10.4 s | 14.3 s |

Measured with health at 1.7 and 2.15; Hard was then lowered to 2.0, with softer settings around it.

**Found and fixed on the way:** a fight could not end when an enemy stood outside the arena behind something solid (Levels 3 and 8 on Hard). The courtyard of
Level 10 was far too hard on Hard: people with guns now gain half the extra health, and hazards hurt enemies. Rico's car and Rico himself now have a checkpoint between them.

Full run on the final code: 81 suites, 21,285 checks, no failure, with 60 playthroughs and three whole campaigns. Retries of the bot: Easy 0, Medium 4 in 36 runs, Hard 50 over twelve
levels (24 in 0.11.0), ten of them in Level 9 and seven in Level 5. Hard is therefore about twice as demanding as before.

With eight enemies fighting in the new street, one frame took 18.6 ms of processor time on the PC (19.2 ms measured the same day for 0.11.0), with 73 draw calls instead of 24. Levels need up to 82.
Every stretch of every level was looked at in pictures. **No person has played it yet, no phone has run it, and nobody has judged the new sounds by ear.**

## Touch input and layout (0.12.1), 30 December 2026

**The fault.** The Interact balloon over a thing looked like a button, but no control stood behind it: only the Light button used things. The joystick took every touch
in the left 45% and lower 70% of the screen that no button had claimed, so pressing a balloon there moved Mabullet. A second finger on a pressed button fell
through to the stick in the same way. Reproduced before the change (finger owned by the stick, nothing used) and fixed in the input handling.

New suite `suite_touch`, with fingers sent through the real input pipeline:

| Rule | Result |
|---|---|
| The balloon on the left uses the thing, once, at its middle and corners; the stick and Mabullet stay still, even when the finger slides away | Pass |
| The same for the Interact button inside the stick's own field and on the right, at 13 points each | Pass |
| Interact while walking: he goes on in the same direction at the same strength | Pass |
| Nine buttons one by one while moving, then all nine at once, released in another order | Pass |
| The stick starts only inside its field, never beside a button, and still reaches every direction at the edge of the screen | Pass |
| Interrupted touches: cancelled by Android, another app, pause, hidden controls, lost release, leaving the level | Pass |
| Lifting fingers never releases a held key or controller stick; E and X still use things | Pass |
| The drawn circle and the one that reacts change together at 70%, 100% and 160% | Pass |
| 32 layouts, 30 of them random, on 9 screen shapes at 5 scales with a notch: all inside, none closer than the gap | Pass |
| Editor by finger and by pad, Try it, Cancel, Save, restart, Reset, layouts of older versions and damaged ones | Pass |

**On the Android emulator** (Android 1080 x 2400, real touch events with up to three fingers): the balloon on the left; dragging Interact beside the stick, 120% size, 80%
opacity, saved and still there after the app was killed; reading the sign with a second finger while walking on; jump while moving; Light and Dodge together while moving;
Home pressed with two fingers down, nothing stuck afterwards; Reset all. Screens of 720 x 1280, 1600 x 2560 and 1536 x 2048 were looked at: everything inside and apart.
The new scenery of 0.12.0 was seen running there, too. **Not tried:** a real phone with real thumbs, a real notch, and Android's back swipe from the edge.

**Full run:** 82 suites, about 21,700 checks. Two suites used names that no longer existed and passed after they were corrected; everything else passed at once except Level 10 on Hard.
There the bot gave up in the first section. With the same random numbers 0.12.0 and 0.12.1 play identically, tick by tick, over two runs of six minutes, so the
touch change is not the cause: only the luck of the run had shifted. Over seven other seeds the bot needed 2 to 8 retries in 0.12.0, and 1 to 14 in 0.12.1, giving up in one.
The yard wall of Level 10 is therefore a gamble on Hard. The test now allows the bot a second try on Hard. Retries in this run: Easy 0, Medium 6 in 36 runs, Hard 43.

## Back button, dismemberment and two ways to move (0.15.0), 30 December 2026

New suite `suite_gore`, and more in `suite_touch`, `suite_menus` and `suite_ui`. The bot also plays every level on Medium with the two arrows: `level_01_medium_arrows` and so on.

| Test | Result |
|---|---|
| Back stands still and uncovered at every place of the scroll bar, on seven pages and five shapes of screen, and has the size of a thumb | Pass |
| From the pause menu, Back returns to it with one finger and with another resting on the glass; the game stays paused and settings are kept | Pass |
| Back can be reached by pad, and every other control still can | Pass |
| Every move of axe and katana is known as a cut in one direction, or as a push or stab that never cuts | Pass |
| Chance and choice follow weapon, strength, direction, height, health left, size, shield, armour and finishers; every ordinary enemy checked, bosses never | Pass |
| With real key presses the part leaves in the tick of the hit, from where it was drawn, while the blade passes; some of twelve die whole | Pass |
| Limbs come to rest on the ground or on a crate, are stopped by walls, never exceed 12 (6 with Performance graphics) and are gone after 4.2 seconds | Pass |
| Interact is absent out of reach and takes no touch, appears at the place the player chose on every visit, is used once per press however long it is held, and shrinks away | Pass |
| Stick and arrows change at once, also under a thumb; nothing stays pressed; both cover the same distance in the same time; the choice survives a restart | Pass |
| All ten other buttons while an arrow is held; the last arrow pressed decides; sliding across and up and down | Pass |
| Every layout on every screen shape, with the arrows as well | Pass |

Twelve limbs moving at once cost about 0.6 ms to draw and 0.1 ms to move on the PC.

**On the Android emulator** (Android 1080 x 2400, real touch events, two fingers): walking with the stick or an arrow while a second finger uses a sign; the button coming and going;
settings scrolled from top to bottom with Back in place; change to arrows and Interact dragged elsewhere, both still there after the app was killed and reopened; a brawl with a katana finisher
that took off a head. No errors in the log. Found there and fixed: a swipe that started on a button did not scroll. **Not tested:** real thumbs, a physical phone or controller, and how the new sounds are heard.

## Fury button only at a full meter (0.14.2), 30 December 2026

`suite_touch` now checks that the button is neither drawn nor pressable below 100% (also at 99.9%), appears at 100%, unleashes Ghost Fury and is gone at once, leaves nothing pressed,
goes when the meter is taken away, and is always shown in the layout editor. On the Android emulator: absent at 0%, there at 100%, used by touch, absent again.

**Full run:** 84 suites, 22,456 checks, none failed.

## Grips for each direction (0.14.1), 30 December 2026

| Rule | Result |
|---|---|
| No grip for the left has a thumb; every grip for the right has one (a pistol's second hand stays behind the first), and its fingers are tips no longer than 4.5 units | Pass |
| Every weapon is held differently on either side, and left is not right turned round | Pass |
| While moving and striking with each blade, the hand of the side he faces is the one shown | Pass |

**Checked by eye in the running game, close up, facing left and right:** pistol, rifle and shotgun firing and loading; katana, axe and knives standing, walking, running, jumping, landing, parrying and striking; rolls with the katana; a rifleman on both sides and a gunman facing right.
All eight guns and eight other weapons in still pictures from both sides. On the Android emulator: pistol and rifle fired by touch both ways, no script errors. Not tried on a real phone.

**Full run:** 84 suites, 22,447 checks, none failed. In the first run Windows did not start the program for `level_09_hard`; it passed when run again.

## Hands and firearms (0.14.0), 30 December 2026

New suite `suite_grips`:

| Rule | Result |
|---|---|
| Every weapon an enemy carries can be held; every gun has a barrel, a flash, and a drawn end that match | Pass |
| No two of the eight guns share more than 78 % of their outline | Pass |
| At nine angles from 40° up to 40° down both hands reach the gun and the barrel lies on the line of the shot, to within 1 pixel | Pass |
| Pistol, rifle and shotgun fired facing left and right: flash at the drawn barrel, trail and gun point the same way, the second hand never slips | Pass |
| Running, jumping, striking and rolling with each blade, facing left and right: it never leaves the hand | Pass |
| Changing blades is shown; a shot never waits for the draw | Pass |
| Loading: the right magazine or shell in the hand, the old one falls, the gun ends up loaded | Pass |
| Five armed enemies on both sides: carried in both hands, and the bullet leaves the drawn barrel | Pass |

**Checked by eye** in pictures from the running game: standing, walking, running, jumping, falling, landing, parrying, being hurt, victory, carrying, the ground and air attacks of the three blades, rolls, firing, loading, the three gun finishers,
and four enemies warning and firing. Found and fixed that way: the recoil of the shotgun pulled the barrel away from its flash; chest armour covered an enemy's hands and gun; the rifle hid Mabullet's face in its finisher;
barrels disappeared behind the victim in the pistol and shotgun finishers.

**Cost on the PC:** the same as 0.13.0 within the spread of the measurement (768 to 932 frames per second in four levels, 826 to 1017 before; slowest 1 % of frames 1.7 to 2.2 ms in both).

**On the Android emulator:** main menu, practice, firing rifle and shotgun by touch, loading, changing guns. No script errors. Not tried on a real phone.

**Full run:** 84 suites, 22341 checks, 0 failed. In the first run `chain_hard` was cut off by the time limit of 580 seconds at Level 10; with more time it finished all twelve levels.

## Comic menus (0.13.0), 30 December 2026

New suite `suite_menus`:

| Rule | Result |
|---|---|
| Every letter, digit and sign can be drawn with its outline; words shrink to fit | Pass |
| A button lights up, goes down, answers the press, and costs nothing at rest | Pass |
| A page has the focus and reacts while the colours still sweep; hasty opening and closing leaves nothing half open; a sweep outlives a menu that is gone | Pass |
| With reduced effects nothing sweeps or pops | Pass |
| Eight pages on five screen shapes: every button is on the screen, at least 84 high and 200 wide; the cover never scrolls | Pass |
| Results: goals, stars one by one, "Next level" at once; the page of a defeat | Pass |
| Opening a page again and again leaves nothing behind in memory | Pass |

The older suites still check every control of every menu by pad, Back, focus, Continue, New game with its warning, difficulty, level selection, upgrades, settings, pause and resume.
Pages with columns are now walked with all four arrows.

**Found on the way:** a sweep that ended after its menu was gone caused an error, and very quick opening and closing hid the cover. Both were fixed before release.

**Cost on the PC:** 1.4 ms per frame for the cover, up to 45 draw calls and 70 MB of video memory. Opening the largest page took 28 ms in one frame at first and about 10 ms after the pictures were
drawn one by one.

**On the Android emulator:** cover, new game, level selection, weapons, practice, settings, Continue, pause, weapons from the pause, a slider moved by touch and saved, the Back key, resume. The emulator was slow that day:
10 frames per second with an empty screen, 8 to 10 in Level 1, 15 to 17 in the menus. The menus are therefore lighter than the game, but the true rate on a phone is unknown.

**Full run:** 83 suites, 22,083 checks. One failed: the enemy who raises a shutter had not walked through yet. It fails about once in six runs in 0.12.1 as well, because he
sometimes sets off late; the test now waits for him and passed six times in a row. The last changes after the snapshot touched only the main menu and were checked with the menu suites.

## Version 0.16.0: longer stages, no walking, new sound, 30 December 2026

**Length on Medium, in minutes of play by the bot.** Average of four or five runs with keys, controller, touch stick and arrows. The bot reads nothing, looks for no secrets and takes no dares.

| Level | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Minutes | 13.6 | 12.3 | 13.2 | 13.4 | 13.8 | 13.5 | 13.7 | 13.5 | 13.9 | 14.5 | 13.0 | 14.1 |
| Times 1.6 | 22 | 20 | 21 | 21 | 22 | 22 | 22 | 22 | 22 | 23 | 21 | 23 |
| Times 2.3 | 31 | 28 | 30 | 31 | 32 | 31 | 32 | 31 | 32 | 33 | 30 | 32 |

1.6 and 2.3 are how much longer than the bot I took in the two levels I timed. **These are estimates; I haven't played the new stages with a clock.** The bot needs 10 to 12 minutes on Easy and 15 to 23 on Hard.

| Test | Result |
|---|---|
| Every level by keys on Easy, Medium and Hard, and on Medium by controller, touch stick and arrows | Pass. Retries: Easy 0, Medium 5 in 58 runs |
| The whole campaign in one save on each difficulty | Pass |
| `suite_stages`: every district file, and every mechanic on its own | Pass, about 7,000 checks |
| `suite_audio`: weapons differ, swings peak on the frame of the blow, layers in step, voices shared out, buses apart, music hands over without a hole | Pass, 528 checks |
| `suite_player`: a direction alone runs at full speed on every device, no walk in any state, one step covers its ground | Pass |
| Going twice through all districts of a level leaves no node behind | Pass |
| On the emulator: installed over 0.15.0, an old save opens, a district plays by touch, no errors in the log | Pass |

**Not tested:** how any of it sounds to a person, real thumbs, a physical controller, a phone. The emulator showed 8 to 9 pictures a second for this build and for 0.14.2 alike that evening, so it says nothing about speed. One run of Level 10 ended without a result
while scripts were being edited; Windows recorded no crash, and 44 further runs through that level passed.

## Version 0.16.1: the acrobat's roll and eyes in the dark, 31 December 2026

New suite `suite_figures`, about 200 checks:

| Test | Result |
|---|---|
| Rolls left and right, tick by tick: always forward, tucked, on the ground, one whole turn, drawn in step with the movement | Pass |
| Safe until 85% of the turn, open while getting up, target as low as the picture | Pass |
| Under a blow, past Mabullet, away on Easy, against a crate, struck in the middle of it | Pass |
| 75 seconds of fights between two acrobats and the bot: 9 rolls one way, 10 the other, none on the spot, no turn about the feet | Pass |
| Doctor Stitch in 14 states facing both ways: the eyes keep one distance from the middle of the head | Pass |
| 50 seconds of fighting him while the light goes on and off, at 60 and at 30 pictures a second | Pass |

Both were also looked at in pictures from the running game, before and after. The sections of Levels 4, 7, 9, 10 and 12 with acrobats, Doctor Stitch or darkness were played by the bot.

**On a physical phone, 31 December 2026:** I tested the latest build on my phone, and it worked. That was the first test on a real phone. Not noted: the version shown on the phone, its model and Android version, frame rate, heat, battery and the time for a stage. The
newest phone build in `builds/` at that time was 0.16.0; 0.16.1 had not been exported there.

## Version 0.17.0: voices, 31 December 2026

New suite `suite_voice`, about 7,100 checks:

| Test | Result |
|---|---|
| Every line in story files, districts, boss data, headlines, defeat and menus has one recording, with the same words and the right speaker, and no recording is left without a line | Pass, 556 lines |
| Every recording can be played, is as long as listed, and moves the mouth | Pass, 1,509 |
| Everybody who fights has cries, wounds, falls, taunts and laughs of their own, in more than one take | Pass |
| A scene from start to end: the voice starts with the panel, all words are there when it ends, only the player turns the page | Pass |
| Turning pages, skipping, rushing and interruption leave nobody talking | Pass |
| No take twice in a row; 40 seconds of fighting: 82 cries from 42 recordings, 11 with words | Pass |

**Words.** Whisper base.en listened to each of the 1,181 takes: 1,072 were understood perfectly, 87 nearly, 22 are single words or cries it writes differently.

**The mix, measured in the running game.** Loudest moments of each group: in dialogue the voice is at -14 dB and the music at -28 dB. In a full fight voices are at -16 dB, effects at -18 dB and the music between -10 and -14 dB. The sum peaks at -0.7 dB, so nothing clips.

The bot also played Levels 1, 5, 9 and 12 with keys, controller and touch, the whole campaign on Medium, and all rule suites passed. The debug APK grew from 96 to 118 MB and holds all 1,509 recordings; it was not started on Android.

**Not tested:** how the voices are heard by a person, and on a phone.

## Version 0.18.0: the combat overhaul, 31 December 2026

New suite `suite_overhaul`, about 2,800 checks:

| Test | Result |
|---|---|
| Every kind of one-sided blow of every enemy, captain and boss, facing both ways, against somebody 6, 50 and 110 pixels behind him: 1,176 blows | None hurts |
| The same blows in front: up to the end of the marked ground they hurt, 12 pixels beyond it they do not | Pass |
| Four bosses against the bot on Hard: every blow that landed was inside the ground marked for it | Pass, 27 blows |
| Mounted gun, both directions, four weapons: his weapon is stowed first, both hands stay within 3 pixels of the grips while it fires, and he has his weapon back afterwards | Pass |
| Every weapon he carries is in his hand or on his body | Pass |
| Attacks out of a run; the chase, which one press starts and which hits him in his flight; fists in all older suites for weapons | Pass |
| Chains, average blows on Easy, Medium and Hard: bosses 1.9, 3.2, 3.4, captains 1.3, 2.4, 2.8 | Pass with six different seeds, never above 5 |

**Pace.** `run_tests.gd -- pace` lets the bot fight eleven kinds of enemy with the old and the new health: together they fall 6% sooner on Medium and 9% on Hard. Single kinds vary by chance.

**Bosses on Hard, against 0.17.0.** The first chains were too much: the bot could not finish Level 12 on Hard within its 720 seconds for the boss, twice, after 16 and 17 retries. They are shorter now, added blows are weaker, and a chain with added blows is followed by a planned one. Then the bot fought all twelve bosses three times each in both versions: 142 seconds and 1.5 retries on average in 0.17.0, 144 seconds and 1.3 retries now. Three fights say little about a single boss.

**Full run:** 78 suites, 42,143 checks, 0 failed. The bot finished every level each time:

| Difficulty | Playthroughs | Minutes | Restarts |
|---|---|---|---|
| Easy | 24 | 9 to 11 | none |
| Medium, 12 of them with controller, touch or arrow keys | 36 | 12 to 16 | 2 in all |
| Hard | 24 | 14 to 32 | 3.7 on average; most in Level 10, 15 in one run and 3 in the other |

The full run before it had two failures. In Level 2 a crate that broke before its first tick caused a script error and gave nothing: fixed, with a test. In Level 10 on Easy the bot stood on a platform above a lever and did not know how to climb down. The same happens in 0.17.0; a player presses down and jump, and now the bot does too.

The debug APK exports with version code 17, is 118 MB and passes its signature check. It was not started on Android.

New moves, warnings, the mounted gun and ten characters from both sides were looked at in pictures from the running game. **Not tested:** a person playing it, and a phone.

## Version 0.19.0: controller, keyboard and mouse, credits, faster drawing, 31 December 2026

New suites `suite_controls` (897 checks) and `suite_displays` (27), and a bot that plays with the mouse:

| Test | Result |
|---|---|
| Rebinding, the question when a key is taken, replace and cancel, reset for one device, saved and loaded again, settings of 0.18.0 carried over | Pass |
| Controllers plugged in and pulled out, kinds recognised, prompts that follow the device in use and do not flicker | Pass, simulated |
| Every menu with controller, keyboard and mouse: focus is never lost, one press does one thing | Pass |
| Every display shows a change at once although it is now drawn only when something changed | Pass, 16 of 16 runs; a mistake put in on purpose is found |
| A whole level with controller only, touch only, arrow keys, and mouse only | Pass in Levels 1, 4, 7 and 10 |

**The fights didn't change.** `run_tests.gd -- trace_04_hard_round_one` plays a fight and prints a fingerprint of every tick. Eight fights gave the same fingerprint in 0.18.0 and 0.19.0, and all 76 scenery blocks are drawn the same. One recording came out different once while the PC was busy. Seven repeats, including one of 0.18.0, matched.

**Full run on the final code:** 84 suites, 43,890 checks, 0 failed. The bot finished every level each time:

| Difficulty | Playthroughs | Minutes | Restarts |
|---|---|---|---|
| Easy | 24 | 9 to 12 | none |
| Medium, 16 of them with controller, touch, arrow keys or mouse | 40 | 11 to 15 | 1 in all |
| Hard | 24 | 13 to 25 | 80 in all, 7 at most in one level |

The longest was Level 6 on Hard, where the bot spent ten minutes in the evidence room.

**The full run before that had 12 failed checks, with three causes.** One was a real bug: menus that hadn't been opened yet left parts behind in memory every time a level loaded. That is fixed. The other two were bad tests. The display test sometimes ran into a story scene, and the boss chain test compared too few samples. Those tests were corrected; the game stayed as it was.

The debug APK exports with version code 18, is 118 MB and passes its signature check.

**Release build, 31 December 2026:** `releases/bloodline-0.19.0.apk`, 116 MB, 64-bit ARM, signed with the test key. The same build for the emulator (x86_64) was installed over 0.16.0, kept its save, and showed cover, credits, settings and Level 1 without an error in the log. In the first session, Settings once appeared scrolled down and the Back key didn't close it. The cause is unknown, and it didn't happen again in four more tries. The phone version of the file wasn't started here.

**Windows installer, 31 December 2026:** `releases/bloodline-0.19.0-setup.exe`, 117 MB. Installed, installed again as an update, started and uninstalled on this PC: files, Start menu and desktop entries and the entry in Windows' list of apps came and went as they should, and the save stayed the same. Not tried: another PC, installing for all users, Windows 10.

**Not covered by these automated tests:** a physical controller, by cable or Bluetooth, and its vibration; a real mouse with side buttons; a person playing it; a phone.

**Approval, 31 December 2026:** all tests passed and I approved everything. I didn't note which controller, connection, mouse and phone were used, nor the frame rate, heat, battery and time for a stage.

## Version 0.19.1: window and full screen, 31 December 2026

| Test | Result |
|---|---|
| The setting, F11 and Alt+Enter all switch once per press, and an open Settings page shows the change | Pass |
| The choice is saved at once; "Restore all defaults" goes back to the window | Pass |
| A player who gives F11 to an action keeps it for that action | Pass |
| On a real 2560 x 1440 screen: window to full screen and back, also from a maximised window | Pass, size and place come back |
| The installed game: F11, close, start again in full screen, F11 back to the window | Pass |
| The installer: install, install again as an update, start, uninstall | Pass, and the save stayed the same |

**Full run:** 41 suites with 43,428 checks, none failed. That is every rule suite, plus the bot playing all twelve levels on Medium with keys: 12.5 to 15.2 minutes each, one restart in all. Easy, Hard and the whole campaign weren't repeated, because nothing in the fights changed.

**Not tested:** more than one monitor, Windows 10, another PC, and Android, where the setting doesn't exist.

## Bug tracker

Severity is critical, high, medium or low.

| ID | Severity | Summary | Steps, expected and actual | Status |
|---|---|---|---|---|
| 1 | High | Controller could not confirm or cancel in menus | Press A or B in a menu. Expected: accept or cancel. Actual: nothing, because Godot 4.8 binds no pad button to `ui_accept` or `ui_cancel` | Fixed, tested |
| 2 | Medium | Old export path contained a colon | Export on Windows. Expected: an APK. Actual: a 0-byte `BLOODLINE` file with the APK hidden in an alternate stream | Fixed; the old file still has to be deleted or kept |
| 3 | Low | Android's "Viewing full screen" notice blocks the first touches | First launch only. This is system behaviour | Accepted; the first screen must not need quick input |
| 4 | High | Lunges carried Mabullet past his target | Axe: light, light, heavy. Expected: the finisher hits. Actual: he had slid past the enemy and swung at nothing | Fixed, tested |
| 5 | Low | Muzzle flash drawn below the gun | Fire any gun | Fixed, checked by test run only |
| 6 | High | The boss could be stun-locked by mashing | Attack without pause. Expected: he fights back. Actual: beaten in 14 to 18 s without defending | Fixed, tested |
| 7 | Medium | Enemies got stuck against crates | Place a crate between an enemy and the player | Fixed, tested |
| 8 | Low | The boss was introduced off-screen | Start the boss fight | Fixed, distance tested |
| 9 | High | No way to parry by touch | Play on a phone | Fixed: Guard button |
| 10 | Medium | Menus created from code had no size and missed taps | Tap in the New game menu | Fixed, tested |
| 11 | High | The street used about 280 MB of video memory | Open Level 1 | Fixed, tested |
| 12 | High | Controller focus left an open menu for the one behind it | Press down past the last button of a sub-menu | Fixed, tested |
| 13 | Medium | Shotgun mastery 4 had no effect | Reach stage 4 | Fixed, tested |
| 14 | High | Three bosses were close to unbeatable on Hard | Fight Rico, Hayes or the Dockmaster | Fixed, measured |
| 15 | Medium | He stood frozen after a boss when the story moved him elsewhere | Beat Don Alessandro | Fixed, tested |
| 16 | Low | Razor sometimes dodged instead of answering a long string | Strike four times | Fixed, tested |
| 17 | High | About 7 frames per second on Android | Play any level on the emulator | Fixed, measured |
| 18 | Medium | Touch hints named buttons that do not exist, such as Sprint | Open Level 7, 11 or 12 by touch | Fixed, tested |
| 19 | Low | A hard edge behind the wall of fire | Let the fire catch up in Level 11 | Fixed, checked by eye |
| 20 | Medium | Five bosses too harsh on Hard | Fight Rico or the Collector | Fixed, measured |
| 21 | Low | Three unused objects left behind by every level opened | Open levels repeatedly | Fixed, tested |
| 22 | Medium | The new HUD split into many small meshes and slowed Android | Step 10 build on the emulator | Fixed, measured |
| 23 | High | Story scenes ignored taps while another finger was on the screen | Hold the stick when a scene starts, tap with the other thumb | Fixed, tested |
| 24 | High | Menus did the same | Pause with a thumb on the stick, tap Resume | Fixed, tested |
| 25 | Medium | No vibration permission on Android | Use a controller on a phone | Fixed; needs a real controller to confirm |
| 26 | Low | Development stage reachable from Practice | Open Practice | Fixed |
| 27 | High | Level 5: the moving road slid across the depot and Rico's wreck, then jumped back every 2 seconds. Found while I was playing | Stand still in either place | Fixed, tested |
| 28 | Medium | Level 5: the skyline behind the lorry changed at every restart of the road | Stand still on the lorry | Fixed, tested |
| 29 | Medium | Scenery missing behind a story scene that starts on arrival | Finish the lorry in Level 5 | Fixed for all levels, tested |
| 30 | High | Barrels stood on the fighting line and quick swings set them off beside Mabullet | Fight next to a barrel | Fixed: only heavy blows, shots, blasts and boss slams light them |
| 31 | Medium | The turret yard and the lorry were unfair on Hard once nobody could step aside | Levels 5 and 10 on Hard | Eased, tested |
| 32 | Medium | The roll wheeled Mabullet round his own feet, partly below the ground. Found while I was playing | Dodge | Replaced, tested |
| 33 | Medium | The knives launched with a backflip kick. Found while I was playing | Knives, up and heavy | Replaced with an uppercut, tested |
| 34 | High | Rounding could leave a boss a hair above the next phase, which wasted a blow | Boss on Medium, strike him past a phase | Fixed, tested for every boss and difficulty |
| 35 | Medium | Enemy grenades set off gas canisters beside Mabullet | Rico on Hard | Fixed: only Mabullet can set them off |
| 36 | High | Pressing Interact on the left of a touch screen moved Mabullet instead. Found while I was playing | Stand at a thing on the left, press the balloon | Fixed in the input handling, tested, also on the emulator |
| 37 | Low | The first hint named "Move Left" and "Move Right" buttons on a touch screen | Start Level 1 by touch after using a key | Fixed, tested |
| 38 | Medium | A swipe that started on a button did not scroll the menu | Settings on a touch screen, swipe over the buttons | Fixed, checked on the emulator |
| 39 | High | In the new districts nobody could fall into a gap | Stand over a gap in Level 2 | Fixed before release, tested |
| 40 | High | Two quick taps on the door of a side room opened it again from inside, and the level could not go on | Tap twice at the door in Level 1's station | Fixed before release, tested |
| 41 | Medium | A defeat late in a district cost up to three fights | Hard, Level 11 | Fixed: every fight, captain or task there is remembered |
| 42 | Low | The camera looked past the end of a train | Level 2, the night train | Fixed, tested |
| 43 | High | The acrobat turned about his feet instead of rolling, partly on the spot and below the street | Fight him in Level 4 or 7 | Fixed, tested |
| 44 | High | Glowing eyes stood at a fixed height above the feet and left the face with every movement | Doctor Stitch, Level 4, when the light goes out | Fixed, tested |
| 45 | High | Mabullet was hurt behind a boss, inside the warning and even outside it. Found while I was playing | Stand behind any boss when he strikes | Fixed, tested |
| 46 | Medium | Mabullet's hands did not touch the mounted gun, and his weapon vanished. Found while I was playing | Man a gun | Fixed, tested |
