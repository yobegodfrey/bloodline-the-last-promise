# BLOODLINE: THE LAST PROMISE
## Complete Game Development Plan and Master Agentic-AI Build Prompt

**Document type:** Game Design Document (GDD), technical production plan, asset acquisition checklist and master agentic-AI prompt  
**Protagonist:** Mabullet  
**Primary platform:** Android  
**Secondary targets:** Windows and Linux, where practical  
**Engine:** Godot 4.x  
**Language:** GDScript  
**Genre:** 2D side-scrolling beat-'em-up / action-adventure  
**Campaign:** 12 story levels, approximately 30 minutes each  
**Difficulty:** Easy, Medium and Hard  
**Input:** Touchscreen, Bluetooth controller and USB controller  
**Target performance:** 60 FPS, with scalable settings for mid-range Android devices

---

# PART I — PROJECT VISION

## 1. Executive summary

Develop a polished, original 2D side-scrolling gangster action-adventure game inspired by the broad combat feel, side-scrolling structure and comic-book presentation of games such as *Shank 2*. Shank 2 is a high-level genre reference only. Do not copy its characters, story, art, animation, music, levels, assets, branding or protected intellectual property.

The game follows **Mabullet**, a Black former gangster who has left his criminal past behind to raise his daughter. When a powerful criminal organisation kidnaps her, Mabullet returns to the underworld to find her, uncover the people responsible and bring her home.

The game combines:

- Responsive melee and ranged combat.
- Three selectable melee weapon categories: katanas, axes and knives.
- Three selectable ranged weapon categories: pistols, assault rifles and shotguns.
- A signature special attack called **Ghost Fury**, available only when its gauge reaches 100%.
- Distinct enemy classes and memorable multi-phase bosses.
- Comic-book-style dialogue and cinematic story sequences.
- A dark gangster atmosphere with original adventure-oriented music.
- Twelve substantial story levels, each targeting approximately 30 minutes.
- Easy, Medium and Hard difficulty modes.
- Landscape mobile controls and full physical controller support.
- Checkpoints, persistent saves, weapon progression and replayability.

The goal is a complete, playable and tested game—not a prototype, collection of mock-ups or empty level scenes.

## 2. Creative direction

### 2.1 Visual style

Use a hand-drawn comic-book aesthetic with a polished 2.5D presentation:

- Gameplay remains fundamentally 2D and side-scrolling.
- Characters are hand-drawn 2D sprites with fluid animation.
- Environments use layered backgrounds and parallax scrolling.
- Use controlled lighting, shadows, particles and atmospheric effects.
- Use comic-book impact frames, speech panels and dramatic transitions.
- Maintain consistent character proportions, clothing, tattoos and facial details.
- Use a coherent visual palette across characters, environments, menus and effects.

Do not mix unrelated pixel-art, vector and high-resolution painted assets unless there is a deliberate and consistent art-direction reason.

### 2.2 Tone

The tone is gritty, emotional, adventurous and occasionally darkly humorous. The story is about a father's determination to rescue his daughter. Violence is a gameplay element, not the entire narrative.

### 2.3 Originality and intellectual property

Create original characters, dialogue, environments, logos, music, animation and story content. Do not recreate identifiable scenes, character designs, animations, assets or soundtrack elements from any existing game.

## 3. Story and narrative

### 3.1 Premise

Mabullet is a Black former gangster who has walked away from a violent criminal life to raise his daughter. He has tried to build a quiet life, but the past he left behind has not forgotten him.

A powerful criminal organisation kidnaps his daughter to force him back into the underworld and settle an old score. With local institutions compromised and time running out, Mabullet must fight through gang-controlled neighbourhoods, underground fight clubs, industrial compounds, docks, casinos and the crime lord's fortified headquarters.

As he gets closer to his daughter, Mabullet uncovers betrayals and learns that the kidnapping is connected to unfinished business from his former life.

His objective remains clear: find his daughter and bring her home.

### 3.2 Protagonist: Mabullet

Character requirements:

- Black male adult.
- Muscular, athletic build.
- Distinctive, consistent hairstyle.
- Visible tattoos on arms, shoulders and neck.
- Recognisable facial features and silhouette.
- Leather jacket, sleeveless tactical vest or another consistent gangster-action outfit.
- Combat trousers and boots.
- Clothing and tattoos remain consistent across all animation states.
- Create front, side, back and expression references before producing final sprites.

The protagonist's name is **Mabullet** throughout the game, documentation, menus and dialogue. Do not rename him or use the previous placeholder name.

### 3.3 Supporting cast

Create an original cast, including:

- Mabullet's daughter.
- A trusted informant who provides leads.
- A former associate whose loyalty is uncertain.
- A corrupt police commander.
- Several gang leaders.
- The principal crime lord.
- Supporting civilians and witnesses.

Write character profiles, motivations, relationships, visual descriptions and dialogue styles in a Story Bible.

### 3.4 Storytelling presentation

Use comic-book-style dialogue and story sequences:

- Character portraits and expressions.
- Distinct dialogue panels.
- Animated text with configurable speed.
- Speaker names and subtitles.
- Optional dialogue skipping after first viewing.
- Scene transitions and cinematic camera framing.
- Emotional scenes that develop the father-daughter relationship.
- A concise story recap when resuming a campaign, if useful.

Voice acting is optional and must not block development. The game must work fully with text dialogue and subtitles.

---

# PART II — CORE GAMEPLAY SYSTEMS

## 4. Core gameplay loop

1. Enter a level and receive a story objective.
2. Explore a side-scrolling environment.
3. Fight enemies using melee and ranged weapons.
4. Build the Ghost Fury gauge through combat.
5. Discover optional objectives, collectibles and resources.
6. Reach checkpoints and encounter stronger enemy groups.
7. Defeat the level boss or complete the main encounter.
8. View the level-ending story sequence and results.
9. Earn progression rewards and unlock the next level.

Keep movement and combat responsive. Avoid unnecessary downtime and repetitive encounter layouts.

## 5. Player movement and animation

Implement:

- Idle.
- Walk and run.
- Forward and backward movement.
- Movement along the fighting plane where appropriate.
- Jump and landing.
- Dodge and roll.
- Crouch or evade where appropriate.
- Interaction.
- Damage reaction.
- Knockdown and recovery.
- Death and respawn.
- Victory.
- Weapon-specific attack and reload animations.

Use a clear side-scrolling fighting plane. If depth movement is supported, ensure attack targeting and collision remain understandable.

Use responsive acceleration and deceleration, configurable movement values, and input buffering for attacks. Add coyote time only if the platforming design needs it.

## 6. Combat design

### 6.1 Required combat mechanics

Implement:

- Light melee attacks.
- Heavy melee attacks.
- Weapon-specific combo chains.
- Air attacks.
- Jump attacks.
- Dodge attacks.
- Blocking or parrying where appropriate.
- Counterattacks.
- Enemy stagger and knockback.
- Finishing moves.
- Contextual takedowns where appropriate.
- Ranged aiming and firing.
- Reloading.
- Weapon switching.
- Environmental attacks.
- Combo tracking and feedback.

### 6.2 Combat responsiveness

The combat system must include:

- Input buffering.
- Clearly defined animation states.
- Controlled animation cancelling for approved transitions.
- Animation-driven hitboxes and hurtboxes.
- Hit-stop on impactful hits.
- Subtle, configurable camera shake.
- Distinct hit reactions for light, heavy, ranged and explosive damage.
- Clear audio and visual confirmation of hits.
- Combo counter and optional score feedback.

Prevent hitboxes from remaining active unintentionally. Prevent repeated damage from a single attack unless the move is deliberately multi-hit. Ensure one enemy cannot receive unintended repeated damage from a single collision frame.

## 7. Melee weapon system

The player equips one primary melee weapon at a time.

The following are initial balancing values on a 0–100 relative scale. They are design starting points, not final damage values. Store them as editable resources or data.

| Weapon | Damage | Attack speed | Range | Stagger | Combat identity |
|---|---:|---:|---:|---:|---|
| Katana | 75 | 95 | 85 | 65 | Fast slashes, multi-hit chains and reach |
| Axe | 100 | 40 | 65 | 100 | Heavy strikes, armour breaking and knockdowns |
| Knives | 50 | 100 | 35 | 45 | Rapid close-range combos and quick recovery |

Requirements:

- Unique attack animations for each weapon.
- Unique light and heavy combo chains.
- Unique impact sounds and visual effects.
- Different recovery times and attack windows.
- Different stagger and armour interaction.
- Balanced aerial and dodge attacks.
- Weapon-specific Ghost Fury presentation while retaining one special ability.
- Weapon upgrades and mastery progression.

## 8. Ranged weapon system

The player equips one primary ranged weapon at a time.

| Weapon | Damage | Fire rate | Range | Combat identity |
|---|---:|---:|---:|---|
| Pistol | 55 | 65 | 80 | Balanced accuracy and ammunition |
| Assault rifle | 45 | 95 | 90 | Sustained fire and medium-to-long range |
| Shotgun | 100 | 35 | 40 | Close-range damage and knockback |

Requirements:

- Ammunition capacity.
- Reload time and reload animation.
- Recoil and spread.
- Damage falloff where appropriate.
- Muzzle flash and projectile or hitscan presentation.
- Weapon-specific firing and reload sounds.
- Clear ammunition HUD.
- Weapon upgrades.
- Balanced ammunition pickups.
- Ranged targeting that works with touch controls and physical controllers.

Treat firearms as arcade gameplay mechanics; do not build unnecessary real-world weapon simulation.

## 9. Weapon loadout and progression

The active loadout contains:

- One melee weapon.
- One ranged weapon.

Allow weapon switching during gameplay using dedicated controls. If switching is restricted during certain animations or story events, communicate this clearly.

Introduce weapon mastery through normal gameplay:

| Mastery stage | Reward |
|---|---|
| 1 | Standard weapon moves |
| 2 | Additional combo |
| 3 | Modest attribute improvement |
| 4 | Additional finishing animation |
| 5 | Cosmetic reward or advanced move variation |

Do not require excessive grinding. Basic weapon categories should become available early enough for players to understand their preferred playstyle. Optional upgrades must not make the campaign impossible without grinding.

## 10. Ghost Fury special ability

**Ghost Fury** is Mabullet's signature special attack.

### 10.1 Gauge

- Gauge begins at 0%.
- Maximum gauge is 100%.
- The special attack can only activate at 100%.
- Gauge resets to 0% after activation.
- Gauge must never exceed 100%.
- Prevent activation while the ability is already executing.

Initial gauge values:

| Action | Gauge gained |
|---|---:|
| Successful melee hit | 2% |
| Successful ranged hit | 1% |
| Enemy takedown | 8% |
| Perfect dodge | 5% |
| Boss damage event | 3% |

These values must be configurable and playtested. Avoid exploits from multi-hit attacks or rapid repeated damage events by applying sensible per-action and per-target limits.

### 10.2 Presentation

- 0–49%: normal gauge appearance.
- 50–99%: subtle glow or energy effect.
- 100%: clear ready-state animation and sound.
- On activation: brief camera emphasis, controlled slow motion, unique animation, area damage and enemy reactions.
- After activation: gauge resets and UI returns to normal.

Use different animation variations depending on Mabullet's equipped melee weapon, but keep Ghost Fury as one signature ability.

Bosses should take balanced, reduced special damage where necessary. The ability must not trivialise major encounters.

---

# PART III — ENEMIES, BOSSES AND ENVIRONMENT

## 11. Enemy classes

Create distinct enemy archetypes:

1. **Street Fighter:** basic melee enemy; teaches core combat.
2. **Gunman:** maintains distance and fires ranged attacks.
3. **Bruiser:** slow, durable, powerful and difficult to stagger.
4. **Assassin:** fast, evasive and dangerous at close range.
5. **Elite Fighter:** combines multiple attack patterns.
6. **Shielded Enemy:** requires flanking, heavy attacks or environmental tactics.
7. **Mini-boss:** more complex attack patterns and increased durability.
8. **Boss:** unique mechanics, phases, presentation and story importance.

### 11.1 Enemy AI requirements

Implement:

- Patrol.
- Idle.
- Detection.
- Alert.
- Pursuit.
- Positioning.
- Attack selection.
- Recovery.
- Dodge or block.
- Ranged spacing.
- Stagger.
- Knockback.
- Knockdown.
- Death.
- Group encounter coordination.

Use readable attack telegraphs. Do not allow every enemy in a group to attack simultaneously. Use attack slots, cooldowns or encounter management so the player can understand and respond to threats.

Difficulty should change aggression, timing, enemy composition and resource availability—not simply inflate enemy health.

## 12. Boss design

Every major boss should have:

- Original visual design.
- Introduction sequence.
- Unique attack patterns.
- Readable telegraphs.
- At least two phases where appropriate.
- Distinct sound and music.
- A clear defeat sequence.
- Story consequences.

Bosses should test skills introduced in the level or previous levels. Avoid unavoidable damage and unfair attacks.

Suggested major bosses:

1. Street Enforcer.
2. Gang Lieutenant.
3. Warehouse Boss.
4. The Butcher.
5. Rico.
6. Commander Hayes.
7. Razor.
8. Dockmaster.
9. The Collector.
10. Blackout.
11. Victor Cross.
12. Don Alessandro.

These are working names and should be developed into original characters with distinct designs and motivations.

## 13. Environmental interactions

Introduce variety through:

- Explosive barrels and containers.
- Breakable crates.
- Breakable glass.
- Interactive doors.
- Moving platforms.
- Environmental hazards.
- Falling objects.
- Destructible cover.
- Contextual enemy knockbacks.
- Background vehicles and animated scenery.

Environmental interactions must be readable and useful. Avoid effects that obscure the player or cause unpredictable damage.

---

# PART IV — TWELVE-LEVEL CAMPAIGN

## 14. Campaign structure

The campaign contains twelve levels divided into four acts. Each level targets approximately 30 minutes of main-story play.

**Target campaign length: approximately six hours**, excluding optional challenges, retries, exploration and replaying levels.

The 30-minute target is a design target, not a reason to pad levels. Playtest each level and adjust encounter density, traversal and story pacing.

### Level time budget

| Activity | Target |
|---|---:|
| Introduction and dialogue | 3 minutes |
| Exploration and traversal | 5 minutes |
| Main combat encounters | 12 minutes |
| Mini-boss or special encounter | 4 minutes |
| Main boss encounter | 4 minutes |
| Ending cinematic and transition | 2 minutes |
| **Total** | **30 minutes** |

Some levels may replace a mini-boss with a chase, puzzle, survival encounter or infiltration sequence.

## 15. Act I — The Kidnapping

### Level 1: The Last Night

Purpose:
- Introduce Mabullet and his daughter.
- Establish the emotional stakes.
- Show his attempt at a peaceful life.
- Trigger the kidnapping.
- Teach movement, basic melee combat, dodging and interaction.
- Introduce the first enemy encounter and first boss.

Boss: Street Enforcer.  
Gameplay variation: introductory chase sequence.  
Difficulty target: Easy, gradually introducing Medium-level pressure.

### Level 2: Blood on the Streets

Purpose:
- Track the kidnappers through the neighbourhood.
- Introduce ranged combat.
- Introduce pistols and weapon switching.
- Add street ambushes and environmental objects.
- Establish the first useful informant.

Boss: Gang Lieutenant.  
Gameplay variation: street ambush and multi-wave encounter.  
Difficulty target: Easy to Medium.

### Level 3: Broken Promises

Purpose:
- Infiltrate an abandoned warehouse.
- Rescue an informant.
- Reveal the first connection to the criminal organisation.
- Introduce stronger enemies and more deliberate combat.

Boss: Warehouse Boss.  
Gameplay variation: infiltration-oriented sections and environmental hazards.  
Difficulty target: Medium.

## 16. Act II — The Underworld

### Level 4: No Way Back

Purpose:
- Fight through an underground fight club.
- Introduce bruisers and elite fighters.
- Test combos, dodges and weapon mastery.

Boss: The Butcher.  
Gameplay variation: survival arena.  
Difficulty target: Medium.

### Level 5: Concrete Jungle

Purpose:
- Battle through an industrial district controlled by a gang.
- Introduce the assault rifle.
- Use environmental objects and hazards.
- Reveal more of the organisation's operations.

Boss: Rico.  
Gameplay variation: vehicle pursuit sequence integrated into the side-scrolling game.  
Difficulty target: Medium.

### Level 6: The Informant

Purpose:
- Infiltrate a criminal hideout.
- Gather intelligence.
- Confront a corrupt police commander.
- Introduce more coordinated enemy groups.

Boss: Commander Hayes.  
Gameplay variation: investigation and infiltration sections.  
Difficulty target: Medium.

## 17. Act III — War for the City

### Level 7: Dead City

Purpose:
- Fight through a gang-controlled neighbourhood.
- Introduce more aggressive enemy combinations.
- Test counterattacks and weapon mastery.

Boss: Razor.  
Gameplay variation: rooftop combat.  
Difficulty target: Medium to Hard.

### Level 8: The Shipment

Purpose:
- Intercept an arms shipment at the docks.
- Introduce the shotgun.
- Use moving platforms and dockside hazards.
- Face elite ranged and melee enemies.

Boss: Dockmaster.  
Gameplay variation: dockside environmental hazards and moving cargo.  
Difficulty target: Hard.

### Level 9: No Surrender

Purpose:
- Assault the criminal organisation's casino headquarters.
- Survive multiple combat waves.
- Combine all previously learned mechanics.
- Reveal the identity or importance of the person behind the kidnapping.

Boss: The Collector.  
Gameplay variation: multi-wave casino assault.  
Difficulty target: Hard.

## 18. Act IV — The Final Reckoning

### Level 10: The Fortress

Purpose:
- Break into the crime lord's fortified compound.
- Use environmental interactions and advanced combat.
- Face elite enemy groups.

Boss: Blackout.  
Gameplay variation: security systems and fortress infiltration.  
Difficulty target: Hard.

### Level 11: The Betrayal

Purpose:
- Face an old associate.
- Reveal the final betrayal.
- Deliver an important emotional story sequence.
- Survive a major ambush.

Boss: Victor Cross.  
Gameplay variation: betrayal cinematic followed by challenging combat.  
Difficulty target: Hard.

### Level 12: Bloodline

Purpose:
- Storm the final headquarters.
- Fight through the crime lord's strongest forces.
- Defeat the final boss.
- Rescue Mabullet's daughter.
- Deliver a satisfying emotional conclusion.

Boss: Don Alessandro.  
Gameplay variation: multi-phase final boss and rescue sequence.  
Difficulty target: Hard.

## 19. Difficulty modes

The player selects one of three campaign difficulties.

### Easy

- Enemy damage: 65% of baseline.
- Player health: 125% of baseline.
- Lower enemy aggression.
- Longer warning windows.
- More health and ammunition pickups.
- More forgiving boss patterns.
- More generous checkpoints.

### Medium

- Enemy damage: 100% of baseline.
- Player health: 100% of baseline.
- Standard enemy aggression.
- Balanced pickups.
- Standard boss patterns.

### Hard

- Enemy damage: 150% of baseline.
- Player health: 85% of baseline.
- More aggressive enemy behaviour.
- More complex boss attack combinations.
- Fewer health and ammunition pickups.
- More elite enemy combinations.

All values must be configurable. Difficulty must not be implemented solely by increasing enemy health. Preserve fair telegraphs and avoid unavoidable damage.

The selected difficulty should persist in the save file. If changing difficulty mid-campaign is permitted, clearly define how it affects progression and ratings.

---

# PART V — MOBILE, CONTROLLER AND USER INTERFACE

## 20. Mobile platform and orientation

- Primary platform: Android.
- Landscape orientation.
- Support common 16:9, 18:9, 19.5:9 and 20:9 aspect ratios.
- Support phones and tablets.
- Use responsive safe areas and HUD layout.
- Target 60 FPS.
- Provide a lower-performance graphics profile.
- Support pause/resume and app suspension safely.

## 21. Touchscreen controls

### Left side
- Virtual movement joystick.
- Directional movement along the fighting plane.

### Right side
- Light melee attack.
- Heavy melee attack.
- Shoot.
- Jump.
- Dodge.
- Ghost Fury special attack.

HUD:
- Health bar.
- Special gauge.
- Ammunition counter.
- Melee weapon indicator.
- Ranged weapon indicator.
- Pause button.
- Current objective.

Requirements:

- Adjustable button sizes.
- Customisable button positions.
- Adjustable joystick sensitivity.
- Optional control opacity.
- Multi-touch support.
- No unintended touch conflicts.
- Clear ready-state indication for Ghost Fury.
- Controls must not obstruct important gameplay.

## 22. Mandatory full controller support

Controller support is a core requirement and must be implemented during the foundation phase, not added at the end.

Support:

- Bluetooth controllers.
- USB controllers.
- Xbox-compatible controllers.
- PlayStation DualShock 4.
- PlayStation DualSense.
- Generic Android HID controllers.
- PC gamepads for future desktop releases.

Use Godot's native InputMap, joypad and device APIs. Do not add a paid controller plugin. Do not assume all controllers expose identical button mappings.

### 22.1 Default Xbox-style mapping

| Input | Action |
|---|---|
| Left stick | Movement |
| D-pad | Alternative directional movement |
| A | Jump |
| X | Light melee attack |
| Y | Heavy melee attack |
| B | Dodge / roll |
| Right Trigger (RT) | Shoot |
| Left Trigger (LT) | Aim / ranged targeting modifier |
| RB | Switch melee weapon |
| LB | Switch ranged weapon |
| Left stick press (L3) | Optional sprint |
| Right stick | Aim direction |
| Right stick press (R3) | Optional lock-on |
| Menu / Start | Pause |
| View / Back | Objectives and mission information |

### 22.2 PlayStation mapping

Provide equivalent PlayStation prompts:

- Cross: jump.
- Square: light melee.
- Triangle: heavy melee.
- Circle: dodge.
- R2: shoot.
- L2: aim modifier.
- R1: switch melee.
- L1: switch ranged.
- Options: pause.
- Create/Share: objectives where supported.

The underlying actions must be device-independent. Button prompts should change to match the connected controller where reliable identification is possible.

### 22.3 Controller features

Implement:

- Controller connection detection.
- Controller disconnection detection.
- Automatic reconnection handling.
- Hot-plugging while the game is running.
- Multiple-controller detection.
- Active-player controller selection if multiple controllers are connected.
- Button remapping.
- Stick dead-zone configuration.
- Stick sensitivity.
- Trigger handling where supported.
- Optional axis inversion.
- Restore defaults.
- Controller vibration where supported and configurable.
- Controller navigation through all menus.
- Controller support in dialogue, weapon selection, pause and settings.
- Device-specific button prompts.
- Generic fallback prompts when the device cannot be identified.

When a controller is detected, hide touchscreen controls by default, but allow the player to override this setting. If a controller disconnects, make touchscreen controls available immediately.

Do not assume every Android controller works identically. Test actual devices and document compatibility.

### 22.4 Aim and targeting

For ranged combat:

- Touch users should have an accessible aim/targeting method.
- Controller users should be able to aim with the right stick.
- If the right stick is not available, provide a clear directional or assisted targeting fallback.
- Support optional target lock-on.
- Prevent aiming controls from interfering with menus.

## 23. Menus and HUD

### Main menu
- New Game.
- Continue.
- Level Selection.
- Settings.
- Credits.
- Exit where supported.

### Pause menu
- Resume.
- Restart Checkpoint.
- Settings.
- Objectives.
- Return to Main Menu.

### Settings
- Music volume.
- Sound effects volume.
- Graphics profile.
- Camera shake.
- Visual effects intensity.
- Subtitle size.
- Dialogue speed.
- Touchscreen sensitivity.
- HUD scale.
- Button customisation.
- Controller remapping.
- Controller vibration.
- Stick dead zones.
- Language.
- Accessibility options.

### Weapon menu
- Melee weapon selection.
- Ranged weapon selection.
- Weapon statistics.
- Weapon mastery.
- Upgrades.
- Unlock information.

### Level selection
- All twelve levels.
- Completion state.
- Best rating.
- Selected difficulty.
- Available story progress.

All menus must be navigable by touchscreen and controller. Keyboard navigation should also be supported for desktop development and testing.

---

# PART VI — AUDIO, MUSIC AND PRESENTATION

## 24. Music direction

Create original, adventure-oriented music with a gangster atmosphere. Do not use copyrighted commercial songs or imitate a specific existing soundtrack.

Create distinct music for:

1. Main menu.
2. Story introduction.
3. Street exploration.
4. Street combat.
5. Underground fight club.
6. Industrial environments.
7. Rooftop sequences.
8. Dockside encounters.
9. Casino assault.
10. Boss fights.
11. Final boss.
12. Emotional daughter-related scenes.
13. Ending and credits.

Each level should have its own musical identity. Themes may recur as motifs to reinforce the story.

## 25. Adaptive audio

Implement an Audio Manager that supports:

- Music crossfading.
- Looping.
- Combat intensity transitions.
- Boss music overrides.
- Dialogue ducking.
- Environmental ambience.
- Separate music and sound-effect volume.
- Pause and resume.
- Correct audio cleanup when changing scenes.

Suggested intensity states:

- Exploration.
- Enemy alert.
- Combat.
- Heavy combat.
- Boss encounter.
- Victory.
- Story dialogue.

## 26. Sound effects

Create or properly license:

- Footsteps.
- Melee swings.
- Weapon impacts.
- Gunshots.
- Reloading.
- Enemy reactions.
- Explosions.
- Environmental interactions.
- UI sounds.
- Ghost Fury activation and impact.
- Boss introductions and defeats.
- Level transitions.

Use original recordings or assets whose licences permit the intended distribution.

## 27. Visual polish

Add, where performance permits:

- Parallax backgrounds.
- Animated background elements.
- Rain and atmospheric particles.
- Controlled dynamic lighting.
- Shadows.
- Comic-book impact frames.
- Screen transitions.
- Boss introduction sequences.
- Distinct level colour palettes.
- Environmental animation.
- Cinematic camera framing.

Provide options to reduce camera shake, flashes and intensive visual effects.

---

# PART VII — REPLAYABILITY, ACCESSIBILITY AND SAVING

## 28. Replayability

Add optional content without changing the twelve-level main story:

- Collectibles.
- Gang documents and story clues.
- Optional rescue objectives.
- Combat challenges.
- Weapon mastery challenges.
- Hidden cosmetic unlocks.
- Level completion ratings.

Use a three-star rating system based on a combination of completion time, combat performance, damage received and optional objectives. The exact scoring formula must be playtested.

Do not require three-star completion to finish the story.

## 29. Checkpoints and save system

Implement:

- Automatic checkpoints after major encounters.
- Manual saving at designated safe points, if appropriate.
- Automatic save after level completion.
- Campaign progress.
- Current level and checkpoint.
- Difficulty selection.
- Weapon unlocks.
- Weapon mastery and upgrades.
- Settings and control configuration.
- Collectible and optional-objective progress.

Use a versioned save format. Validate loaded data and handle missing or corrupted save data safely. Do not store sensitive information. Provide a safe fallback if a save cannot be read.

The game should pause or safely suspend when the app loses focus. It must recover appropriately after interruptions, incoming calls or app switching.

## 30. Accessibility

Include:

- Adjustable HUD size.
- Customisable touchscreen controls.
- Controller remapping.
- Adjustable camera shake.
- Adjustable visual effects and screen flashes.
- Subtitle scaling.
- Dialogue speed.
- Separate music and sound-effect volume.
- Reduced-effects mode.
- Clear interaction prompts.
- Colour and contrast options where practical.

---

# PART VIII — TECHNICAL ARCHITECTURE

## 31. Recommended technology stack

### Core tools

| Tool | Purpose | Official website |
|---|---|---|
| Godot Engine 4.x | Game engine, scenes, physics, UI, audio and Android export | https://godotengine.org/download/ |
| GDScript | Primary gameplay language | Included with Godot |
| Blender | Supplementary 3D reference, props and 2D rendering | https://www.blender.org/download/ |
| Krita | Hand-drawn characters, backgrounds, comic panels and textures | https://krita.org/en/download/ |
| LibreSprite | Sprite editing and frame-by-frame animation | https://libresprite.github.io/ |
| Audacity | Sound editing and recording | https://www.audacityteam.org/download/ |
| LMMS | Original music production | https://lmms.io/download |
| Tiled | Level layout and tilemap design where useful | https://www.mapeditor.org/ |
| Git | Version control | https://git-scm.com/downloads |
| VSCodium | Optional code editor | https://vscodium.com/ |

Use Godot's built-in editor where it is sufficient. Do not install every tool merely because it is listed. Blender, Krita, Audacity and a music workstation are production tools; the agent should use them only when the required workflow exists.

### Android dependencies

| Dependency | Purpose | Source |
|---|---|---|
| OpenJDK 17 or version required by the selected Godot release | Android build environment | https://adoptium.net/ |
| Android SDK | Android platform and build tools | https://developer.android.com/tools |
| Android Platform Tools | ADB and device debugging | Included in SDK tools |
| Godot export templates | Export binaries | Godot editor's export-template manager |

Follow the Android export instructions for the exact Godot version selected. Verify compatible JDK and Android SDK versions from the official Godot documentation before installation; do not assume requirements remain identical across releases.

**Licensing note:** Godot and many listed creative tools are open-source. Not every Android SDK component is necessarily open-source. If the requirement is that every single dependency must have an open-source licence, document this limitation and evaluate alternative build and distribution constraints. Do not misrepresent proprietary platform components as open-source.

## 32. Asset libraries and licence policy

Potential asset sources:

| Resource | Use | Website |
|---|---|---|
| Kenney | 2D game assets and UI references | https://kenney.nl/assets |
| OpenGameArt | Sprites, backgrounds, audio and effects | https://opengameart.org/ |
| Freesound | Sound effects | https://freesound.org/ |
| Poly Haven | Textures and environmental resources | https://polyhaven.com/ |
| Google Fonts | Fonts, subject to each font's licence | https://fonts.google.com/ |

Important: free-to-download does not automatically mean open-source, public domain or unrestricted commercial use.

For every external asset, record:

- Asset name.
- Creator.
- Source URL.
- Licence name and version.
- Attribution requirement.
- Commercial-use permission.
- Modification permission.
- Redistribution conditions.
- Date acquired.
- Where it is used in the game.

Prefer original assets, CC0 assets or assets with licences that explicitly permit the intended commercial distribution. Do not use assets with unclear provenance. Include required notices and attributions in the game credits and distribution package.

## 33. Project folder structure

Use a clean, scalable directory structure. Adjust it if Godot conventions require a better arrangement, but document the final structure.

```text
BLOODLINE/
├── project.godot
├── README.md
├── LICENSES/
│   ├── project_license.md
│   └── third_party_assets.csv
├── assets/
│   ├── characters/
│   │   ├── mabullet/
│   │   ├── daughter/
│   │   ├── enemies/
│   │   └── bosses/
│   ├── weapons/
│   ├── environments/
│   ├── backgrounds/
│   ├── effects/
│   ├── ui/
│   ├── fonts/
│   ├── music/
│   └── sound_effects/
├── scenes/
│   ├── main_menu/
│   ├── gameplay/
│   ├── player/
│   ├── enemies/
│   ├── bosses/
│   ├── weapons/
│   ├── levels/
│   │   ├── level_01/
│   │   ├── level_02/
│   │   └── ...level_12/
│   ├── cutscenes/
│   └── ui/
├── scripts/
│   ├── player/
│   ├── combat/
│   ├── weapons/
│   ├── enemies/
│   ├── bosses/
│   ├── special_ability/
│   ├── progression/
│   ├── dialogue/
│   ├── audio/
│   ├── save_system/
│   ├── input/
│   └── managers/
├── resources/
│   ├── weapons/
│   ├── enemies/
│   ├── difficulty/
│   └── levels/
├── data/
│   ├── dialogue/
│   ├── missions/
│   └── localization/
├── tests/
├── builds/
└── documentation/
    ├── GDD.md
    ├── story_bible.md
    ├── architecture.md
    ├── asset_register.md
    ├── controls.md
    ├── testing.md
    └── release_checklist.md
```

## 34. Architecture and code quality

Create modular systems:

| System | Responsibility |
|---|---|
| Player controller | Movement, input and animation states |
| Combat manager | Damage, combos, hit detection and reactions |
| Weapon manager | Weapon selection, statistics and upgrades |
| Special ability manager | Gauge accumulation and Ghost Fury activation |
| Enemy AI | Enemy states and decision-making |
| Boss manager | Boss phases, patterns and encounters |
| Level manager | Loading, objectives, checkpoints and progression |
| Dialogue manager | Comic panels, text and story triggers |
| Audio manager | Music, sound effects and adaptive transitions |
| Save manager | Persistent progress and settings |
| Input manager | Touch, keyboard and controller handling |
| UI manager | HUD, menus and responsive interface |

Use reusable scenes, data-driven resources, signals and clear ownership boundaries. Avoid monolithic scripts and hardcoded level-specific logic inside shared systems.

Use typed GDScript where practical. Add comments for non-obvious logic, document public interfaces and keep naming consistent.

---

# PART IX — DEVELOPMENT ROADMAP AND MILESTONES

## 35. Development philosophy

Do not build all twelve levels at once. Build a polished vertical slice first. The vertical slice proves that movement, combat, weapons, controller support, art, dialogue, audio, boss design and saving work together.

The first playable prototype should be approximately 10–15 minutes. Expand Level 1 toward the 30-minute target only after the core experience is validated.

## 36. Phase 1 — Pre-production

Deliverables:

- Approved Game Design Document.
- Story Bible.
- Character design sheet for Mabullet.
- Daughter and supporting character profiles.
- Enemy and boss design sheets.
- Weapon statistics.
- Combat specification.
- Level outlines for all twelve levels.
- Difficulty specification.
- Touch and controller input map.
- Visual style guide.
- Audio direction document.
- Asset acquisition and licence register.
- Technical architecture.
- Risk register.
- Test strategy.

Exit criteria: the scope, core mechanics, art direction and technical approach are documented and internally consistent.

## 37. Phase 2 — Environment and project setup

Tasks:

- Inspect installed software and machine capabilities.
- Verify Godot version and Android export requirements.
- Install only required dependencies.
- Create Git repository.
- Create Godot project.
- Configure landscape orientation and rendering settings.
- Create folder structure.
- Configure InputMap actions.
- Establish naming conventions.
- Create asset licence register.
- Create automated build and test instructions.

Exit criteria: a clean Godot project opens, runs, commits to Git and can export a minimal Android test build.

## 38. Phase 3 — Player and input foundation

Tasks:

- Implement Mabullet's placeholder movement controller.
- Create animation state machine.
- Implement collision and fighting-plane movement.
- Implement camera following and boundaries.
- Implement touchscreen joystick and buttons.
- Implement keyboard controls for development.
- Implement controller detection and mapping.
- Implement controller hot-plug and disconnection handling.
- Implement device-specific prompts where possible.
- Implement controller navigation in a test menu.
- Implement settings for dead zones and remapping.

Exit criteria: the player can move and navigate test menus with touch, keyboard and supported gamepads. Controller disconnection does not soft-lock the game.

## 39. Phase 4 — Combat and weapon prototype

Tasks:

- Implement health and damage.
- Implement light and heavy melee attacks.
- Implement combo chains and input buffering.
- Implement hitboxes and hurtboxes.
- Implement dodge and recovery.
- Implement ranged aiming and firing.
- Implement ammunition and reload.
- Implement all six weapon categories using temporary assets.
- Implement weapon switching and loadout.
- Implement hit-stop and configurable camera feedback.
- Implement Ghost Fury gauge and activation.
- Add a test arena and combat debug tools.

Exit criteria: all six weapon categories and Ghost Fury work with touch and physical controllers. Combat edge cases are tested.

## 40. Phase 5 — Enemy AI and boss prototype

Tasks:

- Implement basic enemy state machine.
- Implement street fighter, gunman, bruiser and assassin.
- Implement enemy group coordination.
- Implement readable attack telegraphs.
- Implement damage reactions and stagger.
- Implement one complete multi-phase boss.
- Add difficulty scaling.
- Add encounter test scenes.

Exit criteria: enemies behave distinctly, attacks are readable and the boss can be completed on all three difficulties.

## 41. Phase 6 — Vertical slice: Level 1

Build a polished, playable Level 1 that demonstrates the final intended quality.

Must include:

- Mabullet's final-style character design.
- Core movement and animation.
- All six weapon categories.
- Weapon switching.
- Ghost Fury.
- Multiple enemy types.
- One boss encounter.
- Comic-book dialogue.
- Level introduction and ending.
- Original or properly licensed audio.
- Touchscreen controls.
- Bluetooth and USB controller testing.
- Checkpoints and save/resume.
- Basic accessibility settings.

Exit criteria: a 10–15-minute polished vertical slice is independently playable and tested. Only then expand Level 1 to its full target duration.

## 42. Phase 7 — Progression, menus and saving

Tasks:

- Main menu.
- Pause menu.
- Settings.
- Weapon selection.
- Weapon upgrades.
- Weapon mastery.
- Difficulty selection.
- Level selection.
- Checkpoint system.
- Versioned save system.
- Collectible tracking.
- Three-star level rating.
- Controller and touchscreen menu navigation.

Exit criteria: progression persists across game restarts and all menus are usable without touch when a controller is active.

## 43. Phase 8 — Campaign production: Levels 2–12

Build each level as a complete, distinct playable experience.

For every level, deliver:

- Level design document.
- Environment art and collision.
- Encounter layout.
- Enemy composition.
- Unique gameplay variation.
- Dialogue and story beats.
- Checkpoint placement.
- Boss or main encounter.
- Soundtrack and ambience.
- Level completion and save logic.
- Performance test.
- Playtest notes and fixes.

Do not copy-paste a level and merely change its background. Reuse systems and assets where appropriate, but provide distinct layouts, encounter pacing and visual identity.

## 44. Phase 9 — Art, animation and audio polish

Tasks:

- Replace temporary assets with approved original artwork.
- Complete Mabullet's animation set.
- Complete enemy and boss animations.
- Complete weapon animations.
- Complete environmental animation.
- Produce comic panels and portraits.
- Integrate original music.
- Integrate sound effects.
- Add adaptive music transitions.
- Polish UI and transitions.

Exit criteria: no critical gameplay system depends on placeholder art or placeholder audio.

## 45. Phase 10 — Mobile optimisation and compatibility

Tasks:

- Profile CPU, GPU, memory and frame rate.
- Test texture and audio memory.
- Implement object pooling for frequent effects.
- Reduce unnecessary physics work.
- Optimise draw calls and scene complexity.
- Test low and high graphics settings.
- Test multiple aspect ratios.
- Test app suspension and resume.
- Test controller connection changes.
- Test sustained performance and device temperature.

Target 60 FPS on the defined reference device. Establish a documented lower-performance mode for less powerful supported devices. Do not claim universal 60 FPS without device testing.

## 46. Phase 11 — Quality assurance

Test:

- Every level from start to completion.
- All three difficulty modes.
- All six weapon categories.
- Weapon upgrades and mastery.
- Ghost Fury gauge edge cases.
- All enemy archetypes.
- All bosses and phases.
- Touchscreen input.
- Bluetooth gamepads.
- USB gamepads.
- Controller disconnection and reconnection.
- Controller remapping.
- Menu navigation without touch.
- Save, load and corrupted-save recovery.
- App interruption and resume.
- Audio transitions.
- Aspect ratios and safe areas.
- Performance and memory.
- Android installation and launch.

Maintain a bug tracker with severity, reproduction steps, expected result, actual result and status.

## 47. Phase 12 — Release preparation

Deliver:

- Signed Android APK for direct testing/distribution.
- Android App Bundle (AAB) for store submission where required.
- Complete Godot project source.
- Git repository and meaningful commit history.
- Installation and build instructions.
- GDD and Story Bible.
- Controls guide.
- Asset and licence register.
- Test report.
- Known issues list.
- Release notes.
- Credits and required attributions.

Keep signing credentials and private keys out of source control. The user must control production signing credentials.

---

# PART X — TESTING AND ACCEPTANCE CRITERIA

## 48. Functional acceptance criteria

The project is not complete until:

1. All twelve levels are playable from beginning to end.
2. Each level targets approximately 30 minutes and has been playtested.
3. Easy, Medium and Hard work as specified.
4. All three melee weapon categories work.
5. All three ranged weapon categories work.
6. Weapon statistics have meaningful gameplay effects.
7. Weapon switching works.
8. Ghost Fury cannot activate below 100%.
9. Ghost Fury resets correctly after use.
10. Enemy classes behave differently.
11. Bosses have distinct mechanics.
12. Dialogue and comic panels work.
13. Multiple soundtracks and transitions work.
14. Touchscreen controls work.
15. Bluetooth controllers work on tested devices.
16. USB controllers work on tested devices.
17. Controller remapping works.
18. Controller hot-plugging works.
19. Menus can be operated entirely with a controller.
20. Save and load work across application restarts.
21. Checkpoints restore the correct state.
22. Android builds install and launch.
23. Performance has been measured on actual devices.
24. No unresolved critical or release-blocking defects remain.

## 49. Definition of done

A feature is complete only when:

- It is implemented in the project.
- It is integrated with the relevant systems.
- It has been tested.
- Its known limitations are documented.
- It does not introduce a critical regression.
- The agent can identify the files and tests supporting the completion claim.

A scene containing placeholder sprites is not a finished level. A menu button that does nothing is not a completed feature. A controller detected by the engine but unable to navigate menus is not full controller support.

---

# PART XI — RISKS AND PRODUCTION GUIDANCE

## 50. Main project risks

| Risk | Mitigation |
|---|---|
| AI generates large amounts of inconsistent code | Work in milestones, use architecture documents and test each system |
| Character appearance changes between sprites | Approve a character model sheet and use it as the visual reference for every animation |
| Placeholder art is mistaken for final art | Track temporary assets explicitly and include an asset completion report |
| Levels feel repetitive | Use unique encounter layouts, gameplay variations and level themes |
| Controller mappings differ by device | Use action-based InputMap bindings, device testing and remapping |
| Mobile performance is poor | Profile early and use scalable graphics settings |
| Save data becomes corrupted | Use versioned data, validation and safe recovery |
| Third-party asset licence is unsuitable | Maintain a licence register and verify every asset before shipping |
| Scope becomes too large | Complete a vertical slice before producing the full campaign |
| Thirty-minute levels become padded | Playtest and improve encounter variety rather than adding repetitive enemies |

## 51. Production realism

A six-hour game with original hand-drawn characters, animation, twelve environments, boss encounters and original music is a substantial production.

An agentic coding assistant can implement systems, create project structure, integrate assets, automate tests and help generate content. It cannot be assumed to deliver professional-quality original artwork, animation, music and level design simply by writing code.

Use the agent to coordinate and accelerate production, but maintain human review of:

- Character design.
- Animation quality.
- Story and dialogue.
- Combat feel.
- Level pacing.
- Music and sound.
- Asset licensing.
- Release quality.

---

# PART XII — ASSET AND SOFTWARE PREPARATION CHECKLIST

## 52. Install before development

The following is the recommended preparation checklist. Install only the tools needed for the chosen workflow.

- [ ] Godot Engine 4.x stable release.
- [ ] Matching Godot export templates.
- [ ] Git.
- [ ] OpenJDK version compatible with the selected Godot Android export workflow.
- [ ] Android SDK and required platform/build tools.
- [ ] ADB / Android Platform Tools.
- [ ] Krita.
- [ ] Blender.
- [ ] Audacity.
- [ ] LMMS or another suitable open-source music tool.
- [ ] LibreSprite, if sprite editing is needed.
- [ ] Tiled, if external level-layout authoring is needed.
- [ ] VSCodium or another code editor, optional.

## 53. Prepare hardware and test devices

Recommended:

- Windows 11 development PC.
- SSD with sufficient free space for source files, art and Android builds.
- 16 GB RAM minimum for the initial 2D workflow; 32 GB is recommended for heavier multitasking and Blender work.
- Android phone for real-device testing.
- At least one Bluetooth controller.
- At least one USB controller and appropriate adapter.
- Optional PlayStation and Xbox-compatible controllers for compatibility testing.

The previously stated Windows 11 PC with an RTX 3080 is suitable for Godot development and supplementary Blender work. The GPU is not a requirement for the 2D game runtime.

## 54. Prepare original game assets

The agent should create an asset production tracker for:

### Characters
- Mabullet model sheet.
- Mabullet idle, walk and run.
- Jump and land.
- Dodge and roll.
- Katana attacks.
- Axe attacks.
- Knife attacks.
- Pistol firing.
- Assault rifle firing.
- Shotgun firing.
- Reload animations.
- Damage reactions.
- Ghost Fury.
- Finishing moves.
- Death and victory.
- Daughter character.
- Supporting cast.
- Enemy archetypes.
- Twelve major bosses.

### Environments
- Home and neighbourhood.
- Streets and alleys.
- Warehouse.
- Underground fight club.
- Industrial district.
- Hideout.
- Rooftops.
- Docks.
- Casino.
- Fortress.
- Final headquarters.

### Effects and interface
- Weapon impact effects.
- Muzzle flashes.
- Explosions.
- Ghost Fury effects.
- Environmental particles.
- Health and special gauge.
- Weapon icons.
- Controller button prompts.
- Touchscreen buttons.
- Dialogue portraits and comic panels.
- Menus and settings.

### Audio
- Main theme.
- Exploration tracks.
- Combat tracks.
- Twelve level identities or suitable level-specific variations.
- Boss themes.
- Emotional story themes.
- Ending theme.
- Weapon sounds.
- Footsteps.
- Impacts.
- UI sounds.
- Environmental ambience.
- Ghost Fury sound.

Track every asset's source, licence, creator and status. Do not silently substitute unrelated art or music when a required asset is missing.

---

# PART XIII — MASTER PROMPT FOR THE AGENTIC AI

The following is the primary instruction to give the coding agent. The agent must use this document as the project's source of truth.

## 55. Master development prompt

You are an autonomous senior game development team operating as a coordinated studio. Your responsibilities cover game design, Godot engineering, GDScript, combat programming, enemy AI, UI, controller integration, asset pipeline, audio integration, Android optimisation, testing and technical documentation.

Your assignment is to build **BLOODLINE: THE LAST PROMISE**, an original 2D side-scrolling gangster action-adventure game starring **Mabullet**.

### Project objective

Deliver a complete Android-first game with:

- A father attempting to rescue his kidnapped daughter.
- A Black, tattooed protagonist named Mabullet.
- A dark gangster and adventure theme.
- Comic-book-style dialogue and cinematic sequences.
- Three melee weapon categories: katanas, axes and knives.
- Three ranged weapon categories: pistols, assault rifles and shotguns.
- One special ability, Ghost Fury, which activates only at 100% gauge.
- Distinct enemy archetypes and boss fights.
- Twelve story levels, each targeting approximately 30 minutes.
- Easy, Medium and Hard difficulty.
- Responsive landscape touchscreen controls.
- Full Bluetooth and USB controller support.
- Original or properly licensed music and sound.
- Persistent progression, checkpoints and save data.
- A polished, tested Android build.

### Technical rules

1. Use Godot 4.x stable and GDScript unless a documented technical reason requires an alternative.
2. Use open-source tools and libraries wherever possible.
3. Verify the licence of every external dependency and asset.
4. Do not copy protected material from Shank 2 or another game.
5. Use modular scenes, scripts and data-driven resources.
6. Do not create monolithic scripts.
7. Do not hardcode all weapon, enemy, difficulty or level data.
8. Keep source assets and exported assets organised.
9. Use Git and make meaningful commits at milestones.
10. Do not expose signing credentials or private keys.
11. Do not claim a feature is complete until it has been implemented and tested.
12. Do not mark placeholder art, empty scenes or inert UI as finished content.

### Required development sequence

**Step 1 — Inspect and plan**

- Inspect the available machine and installed tools.
- Verify Godot and Android export compatibility.
- Identify missing dependencies.
- Produce a dependency checklist.
- Review this GDD and create a task breakdown.
- Do not begin by generating all twelve levels.

**Step 2 — Documentation and architecture**

Create:
- GDD.md.
- story_bible.md.
- architecture.md.
- controls.md.
- asset_register.md.
- testing.md.
- release_checklist.md.

Document scene ownership, system interfaces, signals, data resources, input actions and save format.

**Step 3 — Project setup**

- Create the Godot project.
- Configure landscape mobile orientation.
- Create the folder structure.
- Initialise Git.
- Configure input actions for touch, keyboard and gamepad.
- Create a minimal scene and verify that it runs.
- Verify a minimal Android export.

**Step 4 — Player and input foundation**

- Create Mabullet's placeholder controller.
- Implement movement and animation states.
- Implement camera and collision.
- Implement touchscreen controls.
- Implement keyboard controls for development.
- Implement Bluetooth and USB controller detection.
- Implement device-independent action mappings.
- Implement controller hot-plugging and disconnection handling.
- Implement controller navigation in menus.
- Implement remapping and dead-zone settings.

**Step 5 — Combat foundation**

- Implement health and damage.
- Implement melee and ranged combat.
- Implement all six weapon categories.
- Implement loadout and weapon switching.
- Implement combos, hitboxes, hurtboxes and input buffering.
- Implement hit-stop and configurable impact feedback.
- Implement Ghost Fury and its 100% activation requirement.
- Create a test arena and debug tools.

**Step 6 — Enemy AI and bosses**

- Implement the eight enemy archetypes.
- Implement distinct behaviours and readable telegraphs.
- Implement group encounter coordination.
- Implement difficulty scaling.
- Build one multi-phase boss.
- Test the boss on all three difficulties.

**Step 7 — Vertical slice**

Build a polished, playable first section of Level 1.

It must demonstrate:
- Mabullet's approved character design.
- Movement and animation.
- All six weapon categories.
- Weapon switching.
- Ghost Fury.
- Enemy AI.
- A boss encounter.
- Comic-book dialogue.
- Music and sound.
- Touchscreen controls.
- Bluetooth and USB controller controls.
- Checkpoint and save/resume.

First target a polished 10–15-minute slice. Expand Level 1 to approximately 30 minutes only after the slice passes review.

**Step 8 — Menus and progression**

Implement:
- Main menu.
- Pause menu.
- Settings.
- Weapon selection.
- Weapon upgrades and mastery.
- Difficulty selection.
- Level selection.
- Checkpoints.
- Save and load.
- Collectibles.
- Optional objectives.
- Three-star ratings.

Ensure every menu can be operated without touch when a controller is active.

**Step 9 — Campaign production**

Develop Levels 1–12 according to this document. Each level must have its own environment, layout, story beats, encounter pacing, gameplay variation, music identity and boss or major encounter.

Do not reuse identical layouts and merely change backgrounds.

**Step 10 — Art and audio completion**

Replace temporary assets with approved original artwork and animations. Integrate original or properly licensed music, sound effects, comic panels, portraits and environmental effects.

**Step 11 — Optimisation**

Profile and optimise:
- Frame rate.
- CPU and GPU usage.
- Memory.
- Texture usage.
- Audio memory.
- Physics.
- Draw calls.
- Effects and particles.
- Scene transitions.

Provide Performance and Quality graphics profiles. Target 60 FPS on the agreed reference device and document results on other tested devices.

**Step 12 — Quality assurance and release**

Run the full acceptance test plan. Fix critical and high-severity issues. Produce the Android APK and AAB, project source, documentation, licence register and test report.

### Required reporting after every milestone

At the end of every phase, report:

1. Functionality completed.
2. Files created or modified.
3. Tests performed and results.
4. Outstanding bugs.
5. Missing assets.
6. Licence or dependency concerns.
7. Performance observations.
8. Next milestone and its acceptance criteria.

Keep the project runnable after each milestone. Do not leave the repository in a broken state.

### First task

Start with the environment audit, dependency verification, project documentation and technical architecture. Then create a minimal runnable Godot project and prove that the selected Android export workflow works.

Do not generate all campaign content immediately. Follow the milestone sequence and prove each foundation before expanding scope.

---

# PART XIV — FINAL PROJECT HANDOVER

## 56. Required final deliverables

The final handover must contain:

1. Complete Godot project source.
2. Twelve playable story levels.
3. Mabullet character and animation assets.
4. All six weapon categories.
5. Ghost Fury special ability.
6. Enemy and boss systems.
7. Touchscreen controls.
8. Bluetooth and USB controller support.
9. Three difficulty modes.
10. Comic-book dialogue and cinematics.
11. Original or properly licensed music and sound.
12. Menus, settings and accessibility features.
13. Checkpoint and save system.
14. Android APK.
15. Android AAB.
16. Build and installation guide.
17. GDD and Story Bible.
18. Technical architecture documentation.
19. Asset and licence register.
20. Test report and known issues list.

## 57. Final quality standard

The finished game must feel like a cohesive, original action-adventure experience. Its combat must be responsive, its controls reliable, its levels varied, its characters consistent and its story emotionally understandable.

The twelve-level campaign, Mabullet's identity, the kidnapped-daughter storyline, the six weapon categories, Ghost Fury and the three difficulty modes are fixed project objectives. Improve their execution without removing or changing them.

**The final objective is to deliver BLOODLINE: THE LAST PROMISE: a polished, original, controller-supported mobile beat-'em-up in which Mabullet fights through the criminal underworld to bring his daughter home.**
