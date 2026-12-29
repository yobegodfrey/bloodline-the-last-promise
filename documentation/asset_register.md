# Asset register

Third-party assets are listed in `LICENSES/third_party_assets.csv`, one row each, before they are
committed. An asset with an unclear licence is not used.

**Current state:** the game contains no third-party assets. All art and audio is original and made by code written
with Claude (AI) for this project; nothing was sampled or copied. Text uses Godot's built-in font.

## Rules

- Accept: original work, CC0, CC BY, or licences that clearly allow commercial use and modification.
- Reject: non-commercial, no-derivatives, "personal use", or unknown origin.
- Record how AI-generated art or audio was made, and check the tool's commercial terms.
- Status is one of `missing`, `placeholder`, `in review` or `approved`. Only `approved` can ship.

## Current assets

| Asset | File | Status | Notes |
|---|---|---|---|
| App icon | `icon.svg` | placeholder | Godot's default icon; must be replaced before release |
| Mabullet, Nia, Amara, Dez, Victor, 11 enemy types, 12 bosses, 10 crews' outfits | `scripts/art/cast.gd`, `figure_art.gd` | in review | Needs the owner's approval as the final style |
| Portraits, 12 comic pictures, and 61 described in data | `scripts/art/comic_art.gd`, `data/dialogue/pictures.json` | in review | |
| Weapons and props | `scripts/art/weapon_art.gd`, `prop_art.gd` | in review | |
| 30 kinds of place | `home_art.gd`, `street_art.gd`, `interior_art.gd`, `outdoor_art.gd`, `skyline_art.gd`, `ride_art.gd` | in review | Shop names are invented |
| 19 music themes | `assets/music/`, made by `tools/generate_audio.gd` | in review | Never listened to |
| 50 sound effects | `assets/sound_effects/`, made by the same script | in review | Never listened to |
| Impact bursts, muzzle flash, trails | drawn in code | placeholder | |
| Touch buttons | `scripts/ui/touch_button.gd` | placeholder | Text labels instead of icons |
| Movement test stage | `movement_test.tscn` | placeholder | Development only |

## Production tracker

| Group | Needed | Status | First needed |
|---|---|---|---|
| Mabullet model sheet | Front, side, back, expressions | missing | Before phase 6 |
| Mabullet animation | Movement, six weapon sets, reactions, Ghost Fury, finishers | missing | Phase 6 |
| Nia, Dez, Victor, Hayes, Don Alessandro | Portraits and sprites | missing | Phases 6–8 |
| Enemy archetypes | Six regular types, plus mini-boss variants | missing | Phase 6 onward |
| Bosses | 12 | missing | One in phase 6, the rest in phase 8 |
| Environments | 11 sets listed in GDD section 54 | missing | Home and streets in phase 6 |
| Effects | Impacts, muzzle flash, explosions, Ghost Fury | missing | Phase 6 |
| Interface | Icons, prompts, touch buttons, panels, menus | missing | Phases 6–7 |
| Music | 13 themes listed in GDD section 24 | missing | Four in phase 6 |
| Sound effects | Sets listed in GDD section 26 | missing | Phase 6 |
