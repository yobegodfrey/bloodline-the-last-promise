# Release notes

## 0.19.1, 31 December 2026

**Full screen on Windows**
- The game can now fill the whole screen. Go to Settings and set "Window mode" to Window or Full screen, or press F11 or Alt+Enter at any time, even in the middle of a fight.
- Your choice is remembered for the next start. When you leave full screen, the window goes back to the size it had.
- If you would rather use F11 for a move, you can still give it one on the Keyboard page.
- The game still starts in a window until you change it. Phones aren't affected, so there is no new Android version.

**Also new**
- There is a proper Windows installer, with a Start menu entry and an uninstaller. Updating keeps your saves.
- The documentation has been rewritten so that it is easier to read.

## 0.19.0, 31 December 2026

**Controls**
- The controller has its own page now, with a drawing of an Xbox Series X|S pad. Every button says what it does, lights up when you press it, and can be changed. You can also see what is connected, set up the sticks, and try the vibration.
- Keyboard and mouse have pages like it. If a key is already taken, the game asks before giving it away. All changes are saved.
- You can fight with the mouse: left for light attacks, right for heavy ones, the middle button to interact, the side buttons for the next blade and gun, and the wheel to go through the blades. Hold aim, and the gun follows the pointer.
- **Changed:** 1 to 4 take a primary weapon directly: katana, axe, knives, fists. The next blade is on X and the next gun on Z. On a controller LB and RB go back and forth through the blades, and LT with LB changes the gun.
- With a hand on the mouse you can reach a few more keys next to WASD: V dodges, G fires, Ctrl aims. All other keys are where they were.
- Plug a controller in or pull it out whenever you like. The game pauses, and no button gets stuck.
- In menus, holding a direction keeps moving, left and right change values, and the Menu button goes back.

**Credits**
- New credits, as comic panels that roll by. Created by Godfrey Mkandawire, with AI development assistance from Claude.

**Under the hood**
- Menus open faster, and the levels measured load about a third quicker, because a page is only built when you first open it.
- The game does 2 to 11% less work per frame. Health bars and other displays are only redrawn when something on them changes.
- Unused and duplicate code is gone. Fights play exactly as they did in 0.18.0.

## 0.18.0, 31 December 2026

**Fighting**
- Bare fists, a fourth way to fight: jabs, crosses, hooks, knees and kicks, an uppercut that lifts, four blows in the air, a push that sends people down the street, a finisher, mastery and upgrades of their own.
- Every weapon strikes out of a run: light goes right through, heavy comes down from above.
- The chase: when a finishing blow in a hot combo sends somebody flying, light goes after him, and the chain begins again.
- The counter names launches, blows in the air, slams and chases. The strongest blows of a hot combo get a frame of their own.
- Ordinary enemies fall a little sooner, on every difficulty. Heavy ones, captains and bosses stand as before.
- Fixed: a crate that was blown up in the moment it appeared gave nothing and caused an error.

**Bosses**
- Fixed: Mabullet was hurt while standing behind a boss. A blow now lands exactly where it is marked, and only slams and real spins reach behind.
- Bosses flow from one blow into the next, go after a miss, and finish with something big. Captains string fewer blows together, in an order that can be learnt. Every blow is announced, further ones by a rising sound, and the longer the chain, the longer the pause after it. Easy is as it was.
- Every blow of every boss has a movement of its own.

**Warnings**
- Drawn like the sound effects of a comic. Red is a torn blade with a ragged star, yellow a countdown of arrow tiles with a shield. Both point the way, and an arrow up means that it can be jumped.

**Pictures**
- Mabullet holds the mounted gun with both hands, braced behind it, and it kicks. His own weapon goes to his back, belt or thigh first, and whatever he carries is now always seen on him.
- Everybody is painted for both directions. The light no longer turns with them, and scars, patches, medals, armour and holsters stay on their side of the body.

## 0.17.0, 31 December 2026

- Everybody speaks. All 556 lines of dialogue have a voice: the story, the districts, what bosses shout and say last, headlines in fights, the call after a defeat, and the balloons in the menus. Mabullet reads the captions.
- 51 characters, 51 voices. Mabullet is calm, deep and dry; Nia is quick and bright; every boss, captain and kind of enemy has a pitch, a pace and a temper of their own, and some a rough throat, a mask, a loudspeaker or an echoing hall.
- Fights are full of voices: 953 shouts, groans, laughs and taunts. Gunmen warn, ringleaders call the others, the knifer giggles, and Mabullet has a word for a good parry. What is said in words also appears in a small balloon.
- Words are typed at the pace of the voice, mouths move with it and heads lean into it. The first press shows all words, the second goes on, and skipping ends the voice at once.
- "Voices volume" is new in Settings. Music, effects and surroundings step back a little for words.

## 0.16.1, 31 December 2026

- The acrobat with the turquoise hair rolls properly: he ducks, goes over shoulder and back along the ground, and comes up in a crouch, to the left and to the right. He used to turn about his own feet, sometimes on the spot and half under the street.
- He rolls under a blow and up behind Mabullet, or away when there is no room and on Easy. Rolling past replaces his jump over Mabullet's head. He cannot be hit until his feet come down, and is open for a moment while he gets up.
- His rolling attack covers the same distance as before, but is only as high as he is, so it can be jumped. The somersault at the end of his string is now a high kick.
- Glowing eyes in the dark sit in the face and follow it through every movement. Doctor Stitch's green eyes light his face a little, so they no longer seem to hang in the air. They fade in with the darkness and close when he blinks.

## 0.16.0, 30 December 2026

**Stages**
- Every stage is more than twice as long. Five new districts lie between the old sections of each, 60 in all, every one a place of its own with its own checkpoint: an arcade, a dead underground station, a laundry, a fish hall, a moving train, a cold store, a scrap press, a chapel, a flooded metro, a sinking ship, a winter garden, a children's ward and many more.
- New things to do: wreck what belongs to the Covenant, hold a place while it fills up, find and pull levers high and low, sneak past lights, outrun water, fire or a falling tunnel, race a clock, cross gaps on beams and on planks that give way.
- Places take part in fights: masonry and glass come down, hooks swing, a sniper takes aim, trains and cars cross, the light goes out, and a van full of friends pulls up when you thought you had won.
- New tools: a mounted gun with one belt, a forklift or car that drives off through everybody, windows, machines, generators and parked cars to smash, barricades to break down.
- Twelve captains, one in each stage, with a look, an entrance and two phases of their own.
- Away from the road: 71 strongboxes with parts, side rooms behind loose bricks, a dare with its own rule in ten stages, and twelve more notes.
- Moving cars, cargo and trains run over enemies too, from Medium on.

**Movement**
- Walking is gone. Mabullet always runs, at full speed however far the stick is pushed, and there is no run button left on any device. His steps follow the ground he covers, and so do their sounds.

**Sound**
- Every sound effect was made again, 216 of them, most in three to six takes. Each blade has its own air, cut and way of being drawn; each gun its own shot, loading and case; enemies are told apart by weapon and voice. Parries ring, blocks knock.
- The loudest moment of a swing falls on the frame of the blow.
- Fists, boots, clubs and blades sound different when they hit Mabullet. Feet sound like what they stand on, crates and scaffolds included.
- Nine new places have a sound of their own, and the city can be heard: traffic, talk, neon, dripping water.
- Sounds come from where they happen. In a crowd the important ones are heard first, and nothing piles up.
- "Surroundings volume" is new in Settings.

**Music**
- A new soundtrack, faster and heavier, 140 to 176 beats a minute. Each stage has three layers that run in step: looking around, fighting, and the last wave. New main theme, boss, final boss, chase, victory and results music. One riff returns in all of them, and so does Nia's lullaby.

## 0.15.0, 30 December 2026

- The Back button stands beside the heading of every menu, outside the part that scrolls. It is always in view and leads back one page, never into the fight.
- Settings are sorted under headings. A swipe may start on a button and still scrolls the page.
- Axe and katana can take off a head, an arm, a hand, a leg or half a man. It depends on the weapon, the direction and strength of the blow, how much was left of him, his size, shield and armour. Many still fall whole, and bosses always do.
- The axe hacks: a new heavy chop, a hard stop, a shaking picture and bone in the sound. The katana slices: one white line, a breath of silence, and then something slides.
- A second finisher for each of the two. They take turns.
- Limbs fly, bounce off crates, roll, bleed and disappear after a few seconds. "Severed limbs" in Settings turns them off, and so does turning off blood.
- Movement control mode in Settings: Analog Joystick or Left/Right Buttons. It changes at once, is remembered, and both are equally fast. The two buttons can be moved and resized like all others.
- The Interact button is there only beside something that can be used. It pops up where you have put it and shrinks away afterwards.
- Mabullet turns round about twice as quickly, on every device.

## 0.14.2, 30 December 2026

- On a touch screen the Fury button appears only when the meter is full, and disappears as soon as it is used. The layout editor always shows it.
- Fixed: after a restart with an empty meter the button could still look ready.

## 0.14.1, 30 December 2026

- Hands have a grip of their own for each direction. Facing left, only fingers wrap around the weapon, and no thumb is seen. Facing right, the thumb lies against the weapon and only fingertips curl round it.
- This holds for every gun, blade, club and grenade, for both hands, for Mabullet and for his enemies, also while loading and rolling.
- Mabullet's bracelet is seen again when he faces right.

## 0.14.0, 30 December 2026

- New hands for everybody: back, palm, thumb and jointed fingers that close around what is held. Hilts, pistol grips, handguards, front grips and grenades each have their own way of being held; empty hands are fists, hang open, or spread under a load.
- Hands stay on the weapon. One table says where each weapon is held and where its barrel ends, and arms bend to reach it in every animation, facing left or right.
- Eight firearms drawn from scratch. Mabullet: a steel and walnut pistol, an olive assault rifle with a sight, a pump shotgun. Enemies: a nickel revolver (Gunman), a gold hand cannon (Gang Lieutenant), a submachine gun (Rico), a wooden battle rifle (Rifleman), a machine gun (Heavy Gunner).
- Mabullet aims where he shoots, up and down as well, walks while aiming and draws his legs up in the air.
- Drawing a gun and changing weapons can be seen. A shot never waits for it.
- Loading: the old magazine falls, a new one comes from the belt, and the slide is pulled. The shotgun takes shells one by one and is pumped.
- Slides, bolts and the pump move with each shot. Every gun has its own flash at the end of its barrel, cases leave through the side, and shots that strike something throw sparks.
- Enemies carry long guns with both hands. Their aiming line, flash and bullet all leave the drawn barrel. Chest armour no longer covers what they hold.
- New axe head, a longer wrapped hilt for the katana, and guards on the knives.
- Damage, range, rate of fire, ammunition, loading times and enemy attacks are unchanged.

## 0.13.0, 30 December 2026

- Every menu is now a page of a comic: main menu, new game, level selection, weapons and their details, collection, practice, settings, touch controls, credits, pause, results and the page of a defeat.
- The main menu is a cover: the name in cut letters over Nia's thread, Mabullet on a roof in front of the evening sun, and panels with Nia and the Don.
- Lettering of its own, inked buttons with symbols, cards with pictures for levels, weapons, difficulties and enemies, sliders and tick boxes drawn with a pen.
- People breathe, blink, move now and then and say something. Mabullet holds the weapon that is being chosen.
- Strips of colour sweep over the screen between pages. The new page reacts from the first moment. "Reduced effects" turns all of this off.
- Defeat shows Mabullet on the ground and Nia calling him. Stars are hammered on one by one after a level.
- New sounds for choosing, going back, turning pages, balloons and stars, and short voices without words.
- Nothing was taken away: all options, settings, saves and controls work as before.

## 0.12.1, 30 December 2026

- Fixed: on a touch screen, pressing the Interact balloon on the left of the screen moved Mabullet instead of using the thing.
- A real Interact button. It lights up when something can be used. The balloon itself can be tapped, too. The Light button now only attacks.
- Every finger belongs to one control from landing to lifting. The joystick starts only inside its own field.
- Nothing stays pressed after a call, a pause, a scene or a touch that Android takes back.
- New layout screen: move every control and the joystick, change size and opacity one by one, try the layout, then save it or drop it.
- The controls fit every screen shape, notches and tablets, and always keep a gap between each other.

## 0.12.0, 30 December 2026

- Every stage has been redrawn: houses with lit rooms, shops of many trades, alleys, fire escapes and rooftops; cars, vans, lorries, buses and wrecks; street furniture, rooms full of furniture and machines.
- Each level has its own sky, colours, buildings, words on the walls and pieces of story. Three rows of city move behind the street at their own speeds, with traffic, boats, trains or a helicopter, and dark shapes pass in front.
- Neon, smoke, candles, screens, machines, rain on puddles and people on the pavement move. People run when a fight begins.
- A new comic balloon shows what can be used. It pops in, answers the press and shrinks to the key during a fight.
- Enemies fight in strings of blows on Medium and Hard, with a mark for every blow that may follow. Some answer a jump, a hammered guard, an opening or a roll behind them.
- They follow one another without a pause, attack faster or stand more when badly hurt, and learn what you always do.
- Five new fighters from Level 2 on, on Medium and Hard: Knife Fighter, Acrobat, Warden, Breaker and Ringleader.
- Ordinary enemies withstand more on Medium and Hard. One swing hurts a crowd less, and the same move again and again loses its strength.
- Bottles, bins, tyres and shopping trolleys to use as weapons; phone booths, vending machines, crates, shelves, statues and fish tanks to smash; hydrants to open; shutters to raise.
- From Medium on, fire, steam, current, lasers and wall guns hurt enemies too.
- Places have a sound of their own, with distant sirens, foghorns, dogs or bells. Footsteps fit more kinds of ground, and every boss has an entrance.
- Mabullet and his enemies shift, stretch, taunt, tire and change their faces.
- Fixed: a fight could never end when an enemy was shut out of the arena by something solid.
- Easy keeps its enemies, their health, damage and numbers.

## 0.11.0, 30 December 2026

- A combo counter with four tiers, a time bar, sounds, and an ending for good and broken combos.
- Switch blades or fire a gun in the middle of a combo: each blade has its own switch attack. Guns also work in the air.
- Boxes, chairs, drums and gas canisters to throw, lamps, engines and signs to bring down, steam valves and fuse boxes to set off, and a finisher against walls.
- Ambushes have about half as many fighters again on Medium and three quarters more on Hard. They arrive in turns.
- Enemies and bosses withstand more on Medium and Hard. Every boss has a last stand there, with new attacks. Easy is unchanged.
- Gunmen aim visibly: a sight, a line that locks, and a warning sound. Bullets rolled under at the last moment slow the world and open a counter.
- Everybody blinks.
- Notes open as comic pages, each with a picture of its own.

## 0.10.1, 30 December 2026

- A new combat roll. Mabullet ducks, goes over shoulder and back along the ground, and comes up on his feet. Before, he wheeled around his own feet.
- The knives now launch enemies with a rising uppercut instead of a backflip kick.
- Attacks pressed at any moment of a roll are remembered and follow as soon as his feet are down.

## 0.10.0, 29 December 2026

The combat has been rebuilt.

- Strictly side-scrolling: everybody fights on one line. Crates, cars, scaffolds and balconies to climb, jump onto and drop from.
- Longer chains with several enders for each blade, attacks for every direction, and moves that open as the combo grows.
- Launch enemies, follow them up, keep hitting, and slam them down.
- Six finishers, one for each blade and gun.
- Enemies withstand more, stagger in different ways, show their wounds, fall according to the weapon, and shake off mindless hammering.
- Blood that follows the blow. It can be turned off in Settings.
- Small golden bullets.
- Each weapon has its own sounds for swinging, hitting, heavy hits and its finisher.

## 0.9.1, 29 December 2026

- Every character redrawn with bolder shapes, heavier ink and moving cloth. Each boss has a design of their own.
- All music made again with guitars, bass, drums, brass and whistle, and all sound effects with more body. Frequent sounds vary.
- Shouts, effort, a deep impact when someone is knocked down, and a strike of the guitar when a fight begins.
- Blows cut through the music, and loud moments no longer distort.
- Level 5: the background no longer jumps. Scenery no longer goes missing behind story scenes.

## 0.9.0, release candidate, 29 December 2026

The first complete version of BLOODLINE: THE LAST PROMISE.

- Twelve levels in four acts, from the kidnapping to the epilogue, each with its own place, rules, boss and music.
- Three blades and three guns with mastery and upgrades, and Ghost Fury.
- Easy, Medium and Hard, optional objectives, hidden notes and drawings, star ratings and level selection.
- Touch, controller and keyboard, with remapping and movable touch buttons.
- Quality and Performance graphics, battery saver, text size, reduced effects and further accessibility settings.
- Works offline. It collects nothing and asks for no permission except vibration.

Read [known issues](known_issues.md) before giving it to anyone.
