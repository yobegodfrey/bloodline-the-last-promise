# Release checklist

Ticked items were checked on the 0.9.0 release build on the emulator.

## Decisions for the owner
- [x] Final package name: `com.bloodline.thelastpromise`, confirmed by the owner on 29 December 2026.
- [x] Project licence (MIT) and credits.
- [ ] Reference device for the 60 FPS target.
- [ ] Age rating questionnaire.

## Build
- [ ] Release keystore created, backed up and held only by the owner.
- [x] Android build template installed and Gradle build enabled.
- [x] Target SDK 36. The AAB needs Android 10 (29); the APK installs from Android 7 (24) but was only run on Android 17. Confirm the store's requirement on the day of upload.
- [x] Version code 18, version name 0.19.0.
- [ ] APK signed with the owner's key installs and launches. Done with a test key on the emulator, last with 0.19.0.
- [ ] AAB accepted by the store's internal test track.
- [x] No development stage reachable in release builds. Practice arenas are a feature.
- [x] Final app icon, adaptive icon and loading picture.

## Quality
- [ ] All 24 acceptance criteria in GDD section 48 pass. 20 do; see test_report.md.
- [x] No open critical or high-severity bugs.
- [ ] Performance measured on physical phones and recorded.
- [ ] Physical controllers tested over Bluetooth and USB. The owner reported that all tests passed; tick this once controller and connection are noted in controls.md.

## Content and legal
- [x] No asset marked missing, placeholder or in review. The owner approved all of them on 31 December 2026.
- [x] No third-party assets. Every third-party asset would be listed with its licence, and attributions shown in the credits.
- [x] Godot's licence and third-party notices included.
- [ ] Stores ask whether content was made with AI. The voices are synthetic, and art, music and code were made with an AI model: answer yes, and describe it.

## Handover
- [x] Source, documentation, test report, known issues and release notes.
