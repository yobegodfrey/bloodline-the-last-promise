# Asset register

Third-party assets are listed in `LICENSES/third_party_assets.csv`, one row each, before they are
committed. An asset with an unclear licence is not used.

**Current state:** the game contains no third-party assets. All art and audio is original and made by code written
with Claude (AI) for this project; nothing was sampled or copied. The voices are the exception in how they were made: two open speech models performed them, see the table. Text uses Godot's built-in font.

## Rules

- Accept: original work, CC0, CC BY, or licences that clearly allow commercial use and modification.
- Reject: non-commercial, no-derivatives, "personal use", or unknown origin.
- Record how AI-generated art or audio was made, and check the tool's commercial terms.
- Status is one of `missing`, `placeholder`, `in review` or `approved`. Only `approved` can ship.

## Current assets

Everything here was made for this game by its own code, written with Claude (Anthropic). No third-party asset is used. The owner approved the first
design of the art on 29 December 2026, then asked for bolder characters and stronger sound. On 31 December 2026, with version 0.19.0, the owner approved everything. New assets start as "in review", which means finished but not yet approved. Nothing that players see is a placeholder any more.

| Asset | File | Status | Notes |
|---|---|---|---|
| App icon, Android launcher icons, loading picture | `assets/ui/icon/`, made by `tools/render_art.tscn` | approved | |
| Mabullet | `scripts/art/cast.gd`, `figure_art.gd`, `head_art.gd`, `torso_art.gd`, `scripts/player/player_visual.gd` | approved | See [model sheet](model_sheet_mabullet.png). One three-quarter view; there are no front, side or back views |
| Mabullet's animation | `player_visual.gd` | approved | A stance per blade, three combo finishers, three mastery finishers, reloads per gun, three forms of Ghost Fury |
| Nia, Dez, Victor and others, 16 enemy types, 12 bosses, 10 crews' outfits | `cast.gd`, `enemy_visual.gd` | approved | See [model sheet](model_sheet_cast.png) |
| Portraits, 12 comic pictures, and 61 described in data | `comic_art.gd`, `data/dialogue/pictures.json` | approved | |
| Weapons and props | `prop_art.gd` | approved | |
| Hands, blades, clubs and eight firearms | `hand_art.gd`, `weapon_art.gd`, `gun_art.gd`, `weapon_grip.gd` | approved | Original designs, no real makes or marks |
| 30 kinds of place, redrawn for 0.12: houses, shops, vehicles, street furniture, rooms, skylines, sky, moving lights | `street_art.gd`, `outdoor_art.gd`, `interior_art.gd`, `facade_art.gd`, `shop_art.gd`, `vehicle_art.gd`, `street_kit.gd`, `interior_kit.gd`, `wall_marks.gd`, `skyline_art.gd`, `sky_art.gd`, `scenery_life.gd` and others | approved | Shop, company and place names are invented |
| Impacts, muzzle flashes, explosions, dust, speed lines, comic words | `impact_effect.gd`, `shot_effect.gd`, `speed_lines.gd` | approved | |
| Touch buttons, HUD, key and button prompts, menus, ink wipe | `icon_art.gd`, `prompt_art.gd`, `combat_hud.gd`, `menu_screen.gd` | approved | |
| Comic menus: cover, pages, lettering, cards, symbols, loading picture | `cover_art.gd`, `menu_backdrop.gd`, `ink_letters.gd`, `card_art.gd`, `menu_icons.gd`, `comic_page.gdshader` | approved | |
| Combo counter, interaction balloon, combat words, things to throw and smash, hanging things, machines | `combo_display.gd`, `interact_prompt.gd`, `combat_callouts.gd`, `object_art.gd`, `breakable_art.gd` | approved | |
| 36 pictures for the notes: papers and crayon drawings | `note_art.gd`, `data/missions/notes.json` | approved | |
| 21 pieces of music, 14 of them in three layers | `assets/music/`, made by `tools/audio/music.js` | approved | Synthesised guitars, bass, drums, brass and whistle. Made without hearing them: only measured |
| 1,509 voice recordings of 51 characters, 37 minutes | `assets/voice/`, made by `tools/voice` | approved | Synthetic. Performed on the developer's computer by Kokoro-82M (Apache 2.0) and Chatterbox (MIT) in voices blended for this game. No actor recorded or imitated. See [voices.md](voices.md) |
| 216 sound effects and 27 ambiences, most effects in three to six takes | `assets/sound_effects/`, made by `tools/audio/effects.js` | approved | As above |
| Lettering | Godot's built-in Open Sans, slanted and thickened by code | approved | Licence notice is in Credits |
| Pictures of controller, keyboard and mouse, credit panels | `device_art.gd`, `pad_art.gd`, `keyboard_art.gd`, `mouse_art.gd`, `credit_panel.gd` | approved | Drawn by code. Shapes and button letters only, no maker's logo |
| Movement test stage | `movement_test.tscn` | development only | Reachable from Practice in debug builds only |

## GDD section 54 checklist

| Group | State |
|---|---|
| Mabullet: movement, six weapon sets, reactions, Ghost Fury, finishers, death, victory | Made |
| Mabullet: front, side and back references | Not made. The figure is built for one view |
| Nia, supporting cast, enemies, twelve bosses | Made |
| All eleven environments | Made |
| Effects and interface | Made |
| Audio: themes for menu, story, levels, bosses, ending; all sound groups | Made |
| Voices | Made: every line of dialogue, and cries in fights |

## Making the art files again

```
Godot --path . res://tools/render_art.tscn
```

## Influences

The owner asked for the energy of the video game *Shank 2* as an inspiration. Only general qualities of its genre were taken: heavy, uneven ink,
large shadows, angular bodies with broad shoulders, muted colour with one strong accent, a mix with deep bass, and drums that stand out. No character,
picture, melody, recording or name was copied, and no file from it was used. Mabullet has no headband and wears no red apart from the bracelet,
to stay clearly apart from its hero. All melodies are written in `tools/audio/music.js`.
