# Known issues, version 0.19.1

I don't know of any serious bug right now. This page lists the limits of the game and the things I still want to settle.

## Before I publish

- **Speed on phones hasn't been measured.** I played the build of 31 December 2026 on my own phone and it worked, but I didn't write down the model, the frame rate, the heat or the battery.
- **Controllers.** My tests of 0.19.0 passed, but I didn't note which controller, cable, mouse or phone I used. Until I do, the compatibility log in [controls.md](controls.md) has no real entries.
- **No store build yet.** I still have to create my own signing key, and nothing has been uploaded.
- **Age rating.** Severed limbs may push the rating up, so the IARC questionnaire has to be answered with that in mind. Players can turn off "Severed limbs" or "Blood" in Settings.
- **The Windows installer isn't signed,** so Windows may warn about an unknown publisher.
- **Android's back swipe** can steal a touch that starts at the very edge of the screen. The controls let go when that happens, so nothing gets stuck.

## Different from the design document

- **Length.** A level was meant to take about 30 minutes. The test bot needs 11 to 15 minutes on Medium. In the two levels I timed myself I took 1.6 and 2.3 times as long as the bot, which would make 20 to 35 minutes. That is an estimate: I haven't timed the longer stages. On Easy, a quick player may finish in under 20.
- English only, for text and voices.
- The notes you find aren't read aloud.
- Optional rescues, cosmetic unlocks, a high-contrast mode and manual saving were planned but not built.
- Characters are only seen from the left and the right, never from the front or back.

## Balance

Health, damage, juggling and boss strength were tuned with a bot, not with a group of players. I'm happy with how it plays, but these are the spots to watch:

- Parts are generous. The bot could buy all 18 upgrades in one campaign, and strongboxes and dares add even more.
- By Level 3 I had 250 unspent parts and not a single upgrade, so the Weapons menu may be too easy to miss.
- The bot earned three stars on most levels, even on Hard.
- Hard is demanding. The worst spot is the first section of Level 10: the bot gave up there in 2 of 8 runs and needed up to 14 tries in others.

## Small things

- There is one save slot. New game erases it, after a warning.
- Uninstalling the Android app deletes the save, and Android doesn't back it up. On Windows the save stays.
- The voices are synthetic. A speech recogniser understood 1,159 of the 1,181 takes word for word; nearly all of the rest are single words or cries like "Whee!".
- The Butcher and the Warden talk from behind steel, so you can't see their mouths move.
- Goals for time and damage were raised when the stages got longer. Stars you already had are kept.
- A swipe that starts on a slider moves the slider instead of the page. Start on the words or on a button.
- The people on the pavement are only there for the mood. You can't talk to them or hurt them.
