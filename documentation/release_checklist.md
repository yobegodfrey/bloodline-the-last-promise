# Release checklist

What has to be true before the game goes to a store. Most ticked items were checked with the 0.9.0 release build on the emulator.

## My decisions

- [x] Package name: `com.bloodline.thelastpromise`. Decided on 29 December 2026, and final.
- [x] Licence (MIT) and credits.
- [ ] Which phone is the reference for 60 frames per second?
- [ ] Age rating questionnaire.

## Build

- [ ] Create my signing key, back it up twice, and keep it to myself.
- [ ] Install and start an APK signed with that key. So far only the test key was used, most recently for 0.19.0 on the emulator.
- [ ] Get the AAB through the store's internal test track.
- [x] Android build template installed, Gradle build switched on.
- [x] Target SDK 36. The AAB needs Android 10; the APK installs from Android 7 on, but was only tried on newer versions. Check what the store asks for on the day of the upload.
- [x] Version 0.19.1, version code 19.
- [x] No development stage can be reached in a release build. The practice arenas are meant to be there.
- [x] Final app icon, adaptive icon and loading picture.

## Quality

- [x] No serious bug open.
- [ ] All 24 acceptance criteria from section 48 of the GDD. 20 pass; the [test report](test_report.md) lists the others.
- [ ] Measure speed, heat and battery on real phones.
- [ ] Write down which controllers work over USB and Bluetooth. My tests passed, but I didn't note the devices.

## Content and legal

- [x] All art, music, sound and voices approved on 31 December 2026.
- [x] No third-party art, music or sound in the game. If that changes, it gets a line in `LICENSES/third_party_assets.csv` and in the credits.
- [x] Godot's licence and the notices of the software inside it are in the credits.
- [ ] Stores ask whether AI was used. The answer is yes: the voices are synthetic, and code, art and music were made with the help of an AI model.

## Handover

- [x] Source, documentation, test report, known issues and release notes.
