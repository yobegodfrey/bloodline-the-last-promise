# Controls

Every button on every device, all the moves, and the rules behind them.

In the code, the game only ever asks for InputMap actions. The defaults are in `project.godot`, `scripts/input/input_manager.gd` keeps track of the device in use, `input_remapper.gd` handles changed buttons and `player_input.gd` the chords.

All of it is covered by tests that send simulated events. I approved the controls on 31 December 2026 after the tests passed, but didn't note which controller and mouse were used.

## One line

Up and down never move Mabullet into or out of the screen. They choose attacks, and down with jump drops off a platform.

## Default bindings

| Action | Keyboard | Mouse | Xbox | PlayStation |
|---|---|---|---|---|
| `move_left/right/up/down` | WASD or arrows | | Left stick, D-pad | Left stick, D-pad |
| `jump` | Space | | A | Cross |
| `attack_light` | J | Left | X | Square |
| `attack_heavy` | K | Right | Y | Triangle |
| `dodge` | L or V | | B | Circle |
| `shoot` | I or G | | RT | R2 |
| `aim` (hold) | U or left Ctrl | then the pointer aims | LT | L2 |
| `aim_left/right/up/down` | | | Right stick | Right stick |
| `blade_1` to `blade_4` | 1 to 4 | | | |
| `switch_melee` | X | Side 3, wheel down | RB | R1 |
| `switch_melee_back` | | Wheel up | LB | L1 |
| `switch_ranged` | Z | Side 4 | LT + LB | L2 + L1 |
| `lock_on` | C | | R3 | R3 |
| `ghost_fury` | Q | | LT + Y | L2 + Triangle |
| `reload` | R | | LT + X | L2 + Square |
| `parry` | F | | LT + B | L2 + Circle |
| `interact` | E | Middle | X near a prompt | Square near a prompt |
| `pause` | Esc | | Menu | Options |
| `objectives` | Tab | | View | Create / Share |

On a computer, F11 or Alt+Enter switches between the window and full screen. F11 can still be given to an action; it then does only that.

**Primary weapons** are the four blades, **secondary weapons** the three guns; all of them are always carried. 1 is the katana, 2 the axe, 3 the knives, 4 the fists. Choosing the one in
his hand does nothing, and is not a "switch attack". The blade keys never touch the gun, and the other way round.

**The second keys** (V, G and Ctrl) are there for people who play with a mouse and only have one hand on the keyboard.

**L3** does nothing by default. Mabullet always runs, so there is no sprint to put on it, but you can give it any action. The game has no map either, so View shows the objective.

## Why there are chords

A controller doesn't have enough buttons for everything. The design document doesn't say where Ghost Fury, reload and parry should go, and LB is needed for the blades. So holding LT turns other buttons into those moves. The list is `InputPrompts.CHORDS`. Chords follow remapped buttons, and a chord disappears once its action gets a button of its own. You never have to reload by hand, since an empty gun does it by itself.

## Mouse

- Godot turns touches into mouse clicks. Those come from `DEVICE_ID_EMULATION` and real clicks from `DEVICE_ID_MOUSE`. Only real ones are bound, so tapping the screen never makes him strike.
- Side buttons don't have the same number on every system. The Mouse page stores whatever button you press, so any number works. On Windows the usual two are 8 and 9, which are the defaults.
- The extra buttons on gaming mice usually act as keyboard keys. Set those on the Keyboard page.
- While aim is held and the mouse was used within three seconds, the gun follows the pointer until it is lowered. With keys alone it aims ahead, as before.
- On Android, some systems turn the side button "back" into the Back gesture before the game sees it.

## Touch layout

- Left: floating joystick for `move_*`. He always runs, however far it is pushed. It starts only inside its own round field.
- Or, with "Movement control mode" set to Left/Right Buttons, two arrows. Holding one runs, as fast as the stick. The arrow pressed last decides, a thumb may slide
  from one to the other, and sliding it up or down on an arrow adds that direction for launchers, low attacks and dropping from platforms.
- Right: light, heavy, shoot, jump, dodge, guard, Ghost Fury, Interact. Light always attacks.
- Interact appears beside something that can be used, at the place chosen in the layout editor, and shrinks away afterwards. While it is not there it takes no finger. Tapping the balloon over the thing does the same.
- Top right: reload, switch melee, switch ranged, pause.
- Dragging from Shoot aims. Tapping Shoot fires at the nearest enemy in front.
- The Ghost Fury button appears only when the meter is at 100% and disappears once it is used. In the layout editor it is always shown, so it can be moved.
- In story scenes, tap anywhere to continue. Scenes seen before have a Skip button (B or Escape on other devices).

### Who gets a finger

`TouchControls` decides once, when the finger lands: a button or arrow, then the balloon, then the stick. The finger stays with that control until it is lifted, wherever
it slides, and nothing else in the game sees it. A near miss beside a button is ignored instead of starting the stick. Each control keeps its own
fingers and its own presses under a device number of their own, so it never releases a key or pad button. A touch that Android takes back, a pause, a
scene, another app in front or leaving the level releases everything.

### Changing the layout

Settings, "Touch controls: place, size, opacity". Every control, the stick or the arrows included, can go anywhere, from 70% to 160% of its size and from 20% to 100%
opacity. "Try it" shows what each finger presses. Nothing counts until Save; Reset works for one control or all. The sliders in Settings change all controls together.

`TouchLayout.solve` makes any layout fit any screen: places are measured from the nearest corner of the safe area, controls keep a gap between each other and to the
edge, the nearest free place is used when something is in the way, and everything shrinks a little if there is no room. Tablets do not blow the controls up.

## Combat moves

| Input | Move |
|---|---|
| Light, repeated | The weapon's light chain: katana 5, axe 4, knives 6, fists 6. Two more once the combo reaches 8 hits |
| Heavy, repeated | The weapon's two heavy moves |
| 2, 3 or 4 lights, then heavy | Three different enders. The third launches (katana, knives, fists) or shakes the ground (axe) |
| Light out of a run, with room in front | Goes right through: a cut, a charge with the axe, a slide with both knives, a flying knee. The chain goes on from there |
| Heavy out of a run | Comes down from above, or lands with both boots. Knocks down |
| Light after an ender that sent somebody away, from 8 hits on | The chase: he is beside him before he has landed, and the chain begins again |
| Up and heavy | Launcher. Light then follows him into the air |
| Down and light or heavy | A low attack that also reaches people on the ground |
| Light beside someone on the ground | Ground attack |
| Light with an enemy only behind him | Turns and strikes |
| Heavy or shoot beside a red mark | Finisher of the blade or of the gun |
| Light in the air, repeated | Air chain: katana 3, axe 2, knives 4, fists 4 |
| Heavy in the air | Plunge. Slams anyone in the air into the ground |
| Run against a crate, or jump at its edge | Climb |
| Down and jump on a thin platform | Drop through |
| Switch blade during a combo, then light or heavy | A switch attack of the new blade, 25% stronger. The chain goes on from there |
| Shoot during a chain | A stronger first shot, with the blade in the other hand. The next blow is a switch attack |
| Shoot in the air | Up to 3 pistol shots, 6 rifle shots or 1 shotgun shot before landing |
| Switch blade in the air | One more air blow |
| Interact beside a marked box, chair, drum, gas canister, bottle, bin or tyre | Lifts it. Any attack throws it, a roll drops it. With an enemy close by, the button strikes instead |
| Heavy at one of those | Sends it flying |
| Jump and strike, or shoot upward, at a hanging thing | Brings it down |
| Heavy or shoot at a valve, fuse box or hydrant | Steam throws enemies up, current stuns them, water washes them down the street, on the far side |
| Heavy at a shopping trolley | Sends it through a whole row. It is too heavy to lift |
| Any blow at a phone booth, vending machine, stack, shelf, statue or fish tank | Breaks it after two to four light blows, half as many heavy ones. Splinters hurt whoever stands behind it; some drop health or ammunition |
| Knock somebody into one of those | Breaks it, and hurts him more |
| Interact at a shutter | Raises it for good. It can also be climbed |
| Heavy at a red mark with a crate or wall behind the enemy | Finisher against the wall |
| Light, heavy or shoot during a roll | Follows as soon as his feet are down |
| Dodge just before a hit | Perfect dodge: 5% gauge and a counter window |
| Roll under a bullet at the last moment | Perfect: a longer counter window, and the world slows for a moment |
| Parry just before a hit from the front | Staggers the attacker, 5% gauge and a counter window |
| Any melee attack during a counter window | 1.5x damage |
| Shoot held | The assault rifle keeps firing; pistol and shotgun fire once per press |

A dodge can cut in at the very start of a swing. After that only its recovery can be cancelled. A weapon changed during a chain comes in with
the next move, and the HUD dims the names while they are locked.

## What changes on Medium and Hard

- A swing does its full damage to the first two people it hits and less to the others.
- A move used more than twice among the last fourteen loses 15% on Medium and 28% on Hard. "SAME MOVE: WEAKER" says so.
- After three blows in a row he always gets a moment in which nothing can hurt him.
- After a long run of blows all enemies draw breath for 1.3 seconds. That is the time to strike.

## Combo

The number under the weapons counts hits that follow one another; the bar shows the time left, 2.4 seconds at first and 1.9 at the highest tier. Blows, shots, air
attacks, finishers, thrown and falling things, blasts, steam and current all count. Tiers at 8, 18, 32 and 50 hits. It ends when time runs out, when he is
hurt or falls, when he swings at nothing twice in a row, and when he reloads.

## Mastery moves

| Input | Move | Needs |
|---|---|---|
| Heavy, heavy, light | Extra combo | Mastery 2 |
| The whole light chain, then heavy | Second finisher | Mastery 4 |

## Menus

- D-pad or left stick moves, and goes on while it is held. A accepts, B goes back one page. The Back button beside the heading does the same and never scrolls away; it is reached by going up from the first row.
- Left and right change sliders, switches and the difficulty.
- The Menu button goes back like B, closes the pause menu, and on the cover presses what is chosen.
- Every control of every page can be reached this way: `suite_controls` walks through all of them.
- The touch layout can be changed by pad as well: pick a control with < and >, then "Move with arrows".

## Reading enemy attacks

| Warning | Meaning | Answer |
|---|---|---|
| Yellow shield, row of arrow tiles on the ground | Can be parried. The tiles light up like a countdown | Parry, dodge, or get behind him |
| Red star, torn blade on the ground | Cannot be parried | Dodge, or get behind him |
| Arrows to both sides, rings round his feet | A spin or a slam. It hits behind him as well | Get away, or jump when an arrow points up |
| Small dots beside the warning | That many more blows may follow. A parry ends the whole string |
| "COUNTER!", "RAGE!", "GET HIM!" | He answers a hammered guard; he hits through light blows; he sends the others at you, unless you stop him |
| Gun sight over the head, dashed line | Somebody is aiming, and still follows you | Get ready, or take cover |
| Red sight, solid line, two beeps | His aim is fixed: he fires in a moment | Roll now, jump, or parry the bullet back |
| Sight at the edge of the view | Somebody out of view is aiming | The same |

The shaded ground shows the area about to be hit. Shields and raised guards stop light attacks and bullets.
Use heavy attacks, explosions, an attack from behind, or wait until the enemy strikes.

## Remapping

Settings has a page each for controller, keyboard and mouse. A picture of the device shows what every button does; the button of the chosen row lights up, and so does any button that is held.

- Choose a row, then press the new button. If it is in use, the game says by what and asks: Replace or Cancel. The other action then gets the old button, or loses it if there was none.
- On the mouse, and for actions that are chords on a controller, pressing the button it already has takes it away.
- Changes are saved at once. Each page can be reset by itself.
- Menu confirm and back always stay on A and B, Enter and Esc, so remapping can never lock the player out. Sticks and D-pad keep movement and aiming.
- Listening ends after five seconds. Esc or a tap cancels sooner.
- Settings of 0.18.0 and before are understood. Keys 1 and 2 and the button LB get their new meaning unless the player had changed them, and an action whose key is taken gets a free one.

## Device rules

- The device that last sent input is active, and prompts follow it. Keyboard and mouse are one device; its prompts show mouse buttons after a click and keys after a key that does the same.
- A mouse has to travel 90 pixels to take over from a controller. The pointer is hidden while a controller is used.
- Pads are known by name, then by the maker's number: Xbox, PlayStation, Nintendo (letters swapped), others.
- A stick must pass 50% travel to take over, so drift cannot steal control.
- A second controller becomes active only when it is used.
- If the active controller disconnects, its held inputs are released, the game pauses, and touch becomes
  active at once, or keyboard on a PC without a touchscreen.
- Phone volume keys do not count as a keyboard.
- Android's Back gesture pauses the game, or closes the current menu.
- A controller with an unrecognised name gets position prompts such as "Bottom button".

## Compatibility log

Only tests with real hardware belong here. If you try one, add the model, how it was connected, and what happened.

| Controller | Connection | Device and OS | Result | Date |
|---|---|---|---|---|
| Not noted | Not noted | Not noted | My tests of 0.19.0 passed | 31 December 2026 |
