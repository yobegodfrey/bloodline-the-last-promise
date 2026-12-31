# Voices

Every line of dialogue in the game is spoken, and nobody fights in silence. This page covers how the voices were made, who sounds like what, and how to record a line again after changing it.

## How a line gets its voice

| Step | Where |
|---|---|
| 1. The inventory: story files, districts, last words and phase lines of bosses, headlines, defeat, balloons in menus, and what is shouted in fights | `tools/voice/lines.js` |
| 2. The cast: a blend of base voices, pitch and size, temper, a sample speech written in character | `tools/voice/cast.js` |
| 3. The recording: Kokoro-82M speaks the sample, Chatterbox performs the line in that voice with the feeling its mood asks for | `tools/voice/studio.js`, `record.js` |
| 4. The check: Whisper listens to every take. A take with a missing or invented word, a wrong pitch or a strange length is done again, up to four times | `record.js` |
| 5. The finish: silence cut, the voice brought back to its own pitch, rough throats, masks, radio, hall, one loudness for all, and the movement of the mouth | `finish.js` |
| 6. The packing: `assets/voice/<speaker>/`, listed in `data/voice/voices.json` | `build.js`, `tools/pack_voice.gd` |

The voices are synthetic. No actor was recorded, and none is imitated. The speech models aren't part of the game or this repository; they run on the computer that makes the voices, and no text leaves it.

## Names

- `story_01_opening_3`: level, scene, line, counted from 0. A district adds its name: `story_04_ring_doctor_captain_0`.
- `headline_melt`: words that stand alone.
- `taunt_2`, `hurt_1b`: occasion and take in a fight. A letter means that several cries were made in one breath and cut apart.

In the game a story line has the id `level_01/opening/3`, or `level_04/ring_doctor.captain/0`. Words that stand alone have `headline/` and the words themselves.

## After changing a line

`suite_voice` fails as soon as a line and its recording do not match. The dialogue then shows the new words and ticks, but never speaks the old ones. To record it:

```
node tools/voice/build.js record <studio> builds/voice/takes
node tools/voice/build.js finish builds/voice/takes builds/voice/out
Godot --headless --path . --script res://tools/pack_voice.gd -- builds/voice/out
```

Only new and changed lines are performed. `<studio>` is a folder with the npm packages `kokoro-js`, `@huggingface/transformers` and `onnxruntime-node`, and these models from huggingface.co/onnx-community:
`k/` with Kokoro-82M-v1.0-ONNX (`model.onnx` and the voices), `c/` with chatterbox-ONNX (`language_model_fp16`, `speech_encoder`, `conditional_decoder`, `embed_tokens`) and `w/` with whisper-base.en. That is about 3.3 GB. A line takes
about five seconds with an RTX 3080. The takes made for 0.17.0 (about 190 MB) are in `builds/voice/takes` on the computer that made them, not in the repository. Without them the first run records everything again.

A real actor can replace anybody: put WAV files with these names, 24 kHz mono, into the `out` folder before packing.

## In the game

- `VoiceBank` knows which recording belongs to which words. `AudioManager.say()` speaks a story line, one at a time, on a bus of its own. `AudioManager.cry()` is for fights: six voices from their places, one for each mouth, the more important first.
- `DialoguePlayer` starts the voice with the panel and types the words at its pace. The first press shows all words, the second goes on; skipping and leaving end the voice within 0.07 seconds.
- `Blinker.talk()` gives a drawn head one of three open mouths, twenty times a second. Heads lean into loud words. Masks only move with the head.
- `CombatVoices` decides who cries out, how often, and when somebody may use words. Every take of an occasion is used before one returns. What is said in words is shown in a small balloon.
- Music, effects and surroundings step back while somebody speaks. "Voices volume" in Settings changes voices alone; at zero the words tick as they did before.

## The cast

| Who | Voice |
|---|---|
| Mabullet | Medium deep, smooth and unhurried. Dry humour, never boasts, softens around Nia. |
| Nia | Eleven. Bright, quick, a little cheeky. |
| Dez | Fifties, light and breathless. Talks too much when frightened. |
| Victor Cross | Warm, smooth, nostalgic British baritone with a smile in it. |
| Neighbour | Mrs Okoro. Old, slow, stern and warm underneath. |
| Witness | Shopkeeper. Nervous, plain, brave when it counts. |
| Thug | Cocky and loud, always a step too brave. |
| Officer | Clipped and official. |
| Radio | A dispatcher through a small loudspeaker. |
| Announcer | Ring announcer. Rolls every word, lives for the crowd. |
| Dealer | Polite to the last chip, not a hair out of place. |
| Guard | Barks orders. |
| Street Enforcer | A wall with a grudge. Gravel and slow jokes. |
| Gang Lieutenant | Gold, fur and a voice that likes itself. |
| Warehouse Boss | Huge, slow foreman. Everything is paperwork. |
| Butcher | The deepest voice in the city, through a steel grille. |
| Rico | Fast, wounded pride on wheels. |
| Commander Hayes | Never raised. Cold, exact, British. |
| Razor | Young, sharp and mocking, with an old hurt in it. |
| Dockmaster | Salt, rum and unpaid bills. |
| Collector | Silk and giggles. Savours every word. |
| Blackout | Nearly a whisper. Patient, close to the ear. |
| Don Alessandro | Seventies. Courteous, tired, frightening. |
| Iron | Big Iron Bram. A cheerful cement mixer. |
| Harpoon | Old Harpoon. A sea dog with a wet laugh. |
| Foreman | Foreman Kessler. Dry as a timetable. |
| Stitch | Doctor Stitch. Bedside manner and cold hands. |
| Crucible | Crucible. A furnace that talks. |
| Pike | Sergeant Pike. Tired, decent once. |
| Crow | Crow. Dances on every word. |
| Stoker | The Stoker. Coal dust and loneliness. |
| Croupier | The Croupier. Sleight of tongue. |
| Handler | Handler Brandt. Kind words without kindness. |
| Silas | Silas. A quiet man who drives and listens. |
| Harrow | Mr. Harrow. The butler of the end of the world. |
| Street Fighter | Loud, young, up for it. |
| Gunman | Calm behind a gun. |
| Rifleman | A soldier who counts. |
| Grenadier | Giggles before the bang. |
| Heavy Gunner | A tank with a cigar. |
| Bruiser | Slow, enormous, simple pleasures. |
| Breaker | The hammer. Enjoys his work. |
| Mini Boss | A gang boss of ten men. Very pleased about it. |
| Assassin | A smile in the dark. |
| Knifer | Sharp and jumpy, laughs at the wrong time. |
| Duelist | A fencing master, insulted by your shoes. |
| Elite Fighter | Trained, arrogant, bored. |
| Acrobat | Springs, tumbles, never stops for breath. |
| Warden | Riot shield and regulations. |
| Shield Bearer | Solid, a little smug behind his steel. |
| Ringleader | Voice and chains. Conducts the crowd. |
