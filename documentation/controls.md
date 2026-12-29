# Controls

Game code reads InputMap actions only. Bindings live in `project.godot`; device tracking lives in
`scripts/input/input_manager.gd`.

**Status:** keyboard and controller bindings exist and are tested for presence and duplicates.
Touch controls, chords, remapping and gameplay responses are phase 3 and 4 work.

## Default bindings

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| `move_left/right/up/down` | WASD or arrows | Left stick, D-pad | Left stick, D-pad |
| `jump` | Space | A | Cross |
| `attack_light` | J | X | Square |
| `attack_heavy` | K | Y | Triangle |
| `dodge` | L | B | Circle |
| `shoot` | I | RT | R2 |
| `aim` (hold) | U | LT | L2 |
| `aim_left/right/up/down` | none | Right stick | Right stick |
| `switch_melee` | 1 | RB | R1 |
| `switch_ranged` | 2 | LB | L1 |
| `sprint` | Shift | L3 | L3 |
| `lock_on` | C | R3 | R3 |
| `ghost_fury` | Q | LT + Y | L2 + Triangle |
| `reload` | R | LT + X | L2 + Square |
| `parry` | F | LT + B | L2 + Circle |
| `interact` | E | X near a prompt | Square near a prompt |
| `pause` | Esc | Menu | Options |
| `objectives` | Tab | View | Create / Share |

## Decision: actions the GDD mapping leaves out

GDD section 22.1 uses every standard button but gives none to Ghost Fury, reload, parry or
interact. The proposal is to treat the aim button (LT) as a modifier, because light, heavy and
dodge are not needed while aiming. It works on pads without L3/R3 and leaves the GDD's own
mappings unchanged. The player input component will resolve these chords in phase 3.
**Needs the owner's confirmation before phase 3 ends.**

An empty magazine will also reload automatically, so manual reload is never mandatory.

## Mouse

Mouse buttons are deliberately unbound. Godot emulates a mouse click from each touch, so binding
`shoot` to the left mouse button would fire the gun on every tap.

## Planned touch layout

- Left: floating joystick for `move_*`.
- Right: light, heavy, shoot, jump, dodge, Ghost Fury.
- Top: pause, plus tappable weapon icons for switching and reloading.
- Shooting without a manual aim targets the nearest enemy in front. Dragging from the shoot button aims.

## Device rules

- The device that last sent input is active, and prompts follow it.
- A stick must pass 50% travel to take over, so drift cannot steal control.
- A second controller becomes active only when it is used.
- If the active controller disconnects, touch becomes active at once, or keyboard on a PC without a touchscreen.
- A controller with an unrecognised name gets position prompts such as "Bottom button".

## Compatibility log

Record only physical tests here.

| Controller | Connection | Device and OS | Result | Date |
|---|---|---|---|---|
| None tested yet | | | | |
