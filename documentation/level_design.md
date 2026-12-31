# Level design

This page shows what each level is about and how to add to it. Encounters are in `resources/encounters/level_XX/`, story in `data/dialogue/level_XX.json`,
layout in `scenes/levels/level_XX.tscn`, and the order of events in `scripts/levels/level_XX.gd`. Every section begins
with a checkpoint.

| # | Place and look | Sections | What only this level has | Boss and what beats them | Music |
|---|---|---|---|---|---|
| 1 | Flat, rainy streets, market, depot | home, aftermath, street, chase, market, yard, boss | Chasing a van on foot | Street Enforcer: dodge slow, heavy swings | street |
| 2 | Orange dawn, pawnshop, elevated railway | trail, ambush, shop, rail, boss | Following drawings; holding a shop for 50 s; a live rail | Gang Lieutenant: shoot or strike when leaning out of cover | rails |
| 3 | Moonlit yard, warehouse, cells | yard, racks, cells, line, boss | Searchlights and patrols; dropping crane loads; steam | Warehouse Boss: drop a load to break the armour | warehouse |
| 4 | Red basement and a caged ring | stairs, lockers, three rounds, boss | Survival against the clock, then an electrified floor | The Butcher: only heavy attacks wear the armour down | club |
| 5 | Steelworks, foundry, motorway | gate, foundry, convoy, lorry, wreck, boss | Grenades; a fight on a moving lorry; jumping a car that runs at him | Rico: close the distance between bursts | industry |
| 6 | Rainy police annex, archive, halls | annex, records, halls, motor_pool, boss | Cameras; working out the right file from three clues; squads | Commander Hayes: get past the shield, which returns with each squad | hideout |
| 7 | Boarded-up old streets and purple roofs | street, block, roofs, tower, boss | Jumping between roofs | Razor: short strings, then parry the answer | rooftops |
| 8 | Harbour, container yard, ship | pier, barges, stacks, ship, valves, boss | Riding barges; swinging containers; sinking a ship | Dockmaster: jump the cargo he swings, or climb out of its way | docks |
| 9 | Red and gold casino, vault, lounge | entrance, floor, vault, lounge, boss | A wheel that changes the rules with every wave | The Collector: attack while the rule favours you | casino |
| 10 | Grey compound, bunker, cells | wall, courtyard, sector, cells, boss | Wall guns, laser gates, and fighting in the dark | Blackout: watch for eyes, listen for warnings | fortress |
| 11 | Old garage, fire, bridge in the rain | reunion, ambush, fire, yard, bridge, boss | A peaceful reunion; an ambush with emptied guns; outrunning a fire | Victor Cross: his own moves and Ghost Fury back at him | betrayal |
| 12 | Marble lobby, lift, burning penthouse, home | lobby, lift, gallery, boss, rescue, escape, home | A fight in a rising lift; leading Nia out; a playable epilogue | Don Alessandro: guards, blade cane, then a burning hall | finale, final_boss, ending |

## Districts

Places between the sections, in `data/stages/level_XX.json`. Each has two to four fights and one kind of work.

| # | After | Place | Work | The place takes part with | Also there |
|---|---|---|---|---|---|
| 1 | street | Lucky Stars arcade | wrecking | crash | dare |
| 1 | chase | Flood Street station | levers | train, blackout | side room |
| 1 | market | Nite Owl Laundry | holding, captain | none |  |
| 1 | yard | The back courts | wrecking, talk or use | glass |  |
| 1 | yard | The impound lot | wrecking | van, drum | dare, vehicle |
| 2 | trail | The night market | wrecking | none | dare |
| 2 | ambush | Harpoon's fish hall | captain | hook |  |
| 2 | shop | Over the pawnshop | fights | sniper | gaps |
| 2 | shop | The 23:10 to the yards | holding | blackout |  |
| 2 | rail | Signal house 4 | levers | train, van |  |
| 3 | yard | The night canteen | fights | crash | dare |
| 3 | racks | Cold store 9 | wrecking | glass |  |
| 3 | racks | Under the cranes | levers | hook, container |  |
| 3 | cells | The foreman's floor | captain | glass |  |
| 3 | line | The storm drain | escape | rubble |  |
| 4 | stairs | The betting hall | wrecking | crash | dare |
| 4 | lockers | The ring doctor | captain | spark, blackout |  |
| 4 | round_one | Behind the curtain | levers | glass, blackout |  |
| 4 | round_two | The holding pens | wrecking | spark |  |
| 4 | round_three | The champion's walk | holding | none |  |
| 5 | gate | The picket line | holding | drum | mounted gun |
| 5 | gate | The scrap press | levers | van | dare, vehicle |
| 5 | foundry | Furnace row | captain | spark |  |
| 5 | foundry | The rolling mill | wrecking, race | drum, spark |  |
| 5 | foundry | The loading yard | fights | container, sniper, van | vehicle |
| 6 | annex | The evidence room | stealth | none |  |
| 6 | halls | The firing range | holding | none | dare, mounted gun |
| 6 | halls | The front desk | captain | blackout |  |
| 6 | records | The server room | talk or use, holding | spark |  |
| 6 | motor_pool | The press gate | wrecking | sniper, van | vehicle |
| 7 | street | St. Brigid's | holding | glass, crash |  |
| 7 | block | The flooded metro | fights | blackout, spark | gaps |
| 7 | roofs | The Palace Theatre | captain | rubble |  |
| 7 | roofs | The broken skyway | fights | sniper, rubble | gaps |
| 7 | tower | The dead station | wrecking, talk or use | spark |  |
| 8 | pier | The auction shed | wrecking | hook | dare |
| 8 | barges | Dry dock 2 | levers | hook, container |  |
| 8 | stacks | The reefer stack | wrecking | glass, spark |  |
| 8 | ship | The engine room | captain | spark |  |
| 8 | valves | Out of the sinking ship | escape | rubble, container |  |
| 9 | entrance | The slot hall | wrecking | crash | dare |
| 9 | floor | Room service | levers | glass | side room |
| 9 | vault | The winter garden | holding | glass, sniper |  |
| 9 | lounge | The Croupier's stage | captain | blackout |  |
| 9 | lounge | Valet parking | wrecking | car | vehicle |
| 10 | courtyard | The motor shed | wrecking | van | vehicle |
| 10 | courtyard | The outer fence | stealth, levers | sniper |  |
| 10 | sector | Ward 7 | wrecking | spark, blackout |  |
| 10 | sector | The generator shaft | levers | spark |  |
| 10 | cells | The armoury | holding, captain | none | dare, mounted gun |
| 11 | fire | Under the garage | escape | rubble |  |
| 11 | yard | The chop shop | wrecking | van | vehicle |
| 11 | yard | The fuel depot | holding | none | mounted gun |
| 11 | yard | The toll plaza | fights | car, van |  |
| 11 | bridge | The unfinished span | captain | rubble | gaps |
| 12 | lobby | The tradesmen's entrance | holding | van | dare, mounted gun, vehicle |
| 12 | lobby | The banquet kitchen | talk or use, race | spark |  |
| 12 | lift | The hanging garden | fights | glass, sniper | gaps |
| 12 | gallery | The Don's chapel | levers | glass, blackout |  |
| 12 | gallery | Mr. Harrow's library | captain | crash |  |

### Writing a district

Places are pixels from its left end. A block is 1600 wide. He starts at 420.

| Key | Meaning |
|---|---|
| `id`, `after`, `title` | Its name, the section it follows, and what the checkpoint calls it |
| `blocks` | One `painter:theme` for each 1600 pixels. `local` holds the nine themes made for districts |
| `style`, `props` | Changes to the look of the level, and pieces that tell its story |
| `terrain`, `objects`, `hazards`, `barrels`, `pickups` | As in the tables of the levels. A hazard with `event` works only during fights |
| `gaps`, `platforms`, `lights`, `loads`, `guns`, `rams` | Holes, barges, searchlights, crane loads, mounted guns, vehicles to start |
| `stashes` | `[x, height, cover]`. The cover has to be broken first |
| `challenge`, `rooms`, `notes`, `people`, `talks` | A dare, side rooms, notes, bystanders, story scenes |
| `steps` | What happens, one after the other |

Steps: `objective`, `hint`, `say`, `talk`, `reach`, `use`, `fight`, `captain`, `wreck`, `hold`, `switches`, `sneak`, `escape`, `race`, `chase`, `dark`, `sound`, `shake`, `wait`, `music`, `leave`.
A wave is a line: `*2` is how many, `+` from Medium on, `++` only on Hard, `-` only on Easy. `suite_stages` checks every file: that everything can be reached, nothing stands inside something else, nobody fights across a gap, and every word is known.

## Terrain

Every level has things to climb: crates, cars, containers, counters, pipes, scaffolds, balconies and catwalks. They give cover from bullets, a way over
rolling and electric dangers, and a height to fight from. Enemies climb after him. Solid pieces keep clear of hazards, gaps and doors; thin platforms may
hang above a hazard as the way out of it. `tests/suite_brawl.gd` checks that every piece can be reached.

Hazards that used to be avoided by stepping aside are now jumped (cars, cargo, flames, drums) or left in time (the wall guns of Level 10, half a yard at a time).

## Pacing

Each level moves between exploring, a rule to learn, a fight that uses it, and a piece of story. Difficulty changes who appears in a wave, how fast they act and how much there is to pick up. Medium and Hard also raise enemy health; Easy doesn't.

**Length.** On Medium the test bot needs 11 to 15 minutes per level; before 0.16.0 it was 4 to 6. The bot reads nothing, looks for no secrets and takes no dares. When I timed Levels 1 and 2, I took 2.3 and 1.6 times as long. If that still holds, a level lasts 20 to 35 minutes and the whole campaign four and a half to six hours, but I haven't timed the longer stages myself. The numbers for each level are in [testing.md](testing.md).

## Playtest notes

Before version 0.10 I had played Levels 1 to 4 and got to the boss of Level 5. Boss fights are tuned so that the bot wins most of them on Medium and some on Hard. I approved the game as it is in 0.19.0, without notes on single levels. If you playtest a level, this is the place to write down what felt unfair, slow or unclear.

## What each place tells

Set in `data/levels/scenery.json`. None of it needs words from the characters.

| # | Identity | Clues in the scenery |
|---|---|---|
| 1 | Neon and rain | Tyre marks of the van, a crashed car, "THEY TOOK A KID" on a wall, a wrecked stall, van 6 standing open at the depot |
| 2 | Dusk over the market | Police tape and a chalk outline, missing-person sheets, "ASK DEZ", a trail of blood to the railway |
| 3 | Moonlit harbour | Van 6 again, suitcases and a bear, Nia's drawings, "SHE WAS HERE" |
| 4 | Red cellar | Fight posters with Mabullet's name, a stretcher, "NOBODY WINS" |
| 5 | Steel and smoke | A strike, the convoy's lorries, a wreck on the road |
| 6 | Cold blue offices | "WHO GUARDS US", a case board with a yellow coat, an open safe at the commander's |
| 7 | Ruins | A bus marked EVACUATION, loaded cars, shrines for the dead of Flood Street, "MABULLET DID THIS" |
| 8 | Containers and rain | Crates marked TOOLS beside a rack of rifles |
| 9 | Red and gold | Gold, open deposit boxes, a chair knocked over and blood beside it |
| 10 | Concrete and pines | Nine days of drawings, toys nobody touched, "HE IS NEARLY HERE" |
| 11 | Garage and bridge | "C + M '09", trophies of two friends, cars left on the bridge |
| 12 | Marble and glass | Portraits of the Don, a table laid for guests, presents, Nia's drawings beside the fire |
