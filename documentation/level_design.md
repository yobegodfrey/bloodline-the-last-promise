# Level design

One entry per level. Encounters are in `resources/encounters/level_XX/`, story in `data/dialogue/level_XX.json`,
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

## Terrain

Every level has things to climb: crates, cars, containers, counters, pipes, scaffolds, balconies and catwalks. They give cover from bullets, a way over
rolling and electric dangers, and a height to fight from. Enemies climb after him. Solid pieces keep clear of hazards, gaps and doors; thin platforms may
hang above a hazard as the way out of it. `tests/suite_brawl.gd` checks that every piece can be reached.

Hazards that used to be avoided by stepping aside are now jumped (cars, cargo, flames, drums) or left in time (the wall guns of Level 10, half a yard at a time).

## Pacing

Each level alternates walking, a rule to learn, a fight that uses it, and a story beat. Difficulty changes who
appears in a wave, how fast they act and how much is picked up. Medium and Hard also raise enemy health; Easy does not.

**Length.** The test bot, which reads no text, needs 4 to 6 minutes per level. The owner took 9:40 for Level 1 and 6:28 for
Level 2, about 2.3 and 1.6 times as long as the bot. So a level lasts roughly 5 to 13 minutes and the campaign one and a half to two and a half hours. The GDD aims
for 30 minutes per level but says to lengthen levels only after the shorter version has been reviewed.

## Playtest notes

The owner had played Levels 1 to 4 and reached the boss of Level 5 before version 0.10. Nobody but the bot has played the new combat yet. Boss fights were tuned until it won most attempts on Medium and some on Hard.
Whether the levels are fun, fair and clear to a person is unknown.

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
