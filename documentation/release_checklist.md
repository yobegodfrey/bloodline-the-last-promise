# Release checklist

Nothing here is ticked until it has been checked on the actual release build.

## Decisions for the owner
- [ ] Final package name. `com.bloodline.thelastpromise` is provisional and cannot change after publishing.
- [ ] Project licence and credits.
- [ ] Reference device for the 60 FPS target.
- [ ] Age rating questionnaire.

## Build
- [ ] Release keystore created, backed up and held only by the owner.
- [ ] Android build template installed and Gradle build enabled. Required for an AAB.
- [ ] Target SDK meets the store's current requirement.
- [ ] Version code raised and version name set.
- [ ] Signed APK installs and launches.
- [ ] AAB accepted by the store's internal test track.
- [ ] No debug tools or test scenes reachable.
- [ ] Final app icon, adaptive icon and splash screen.

## Quality
- [ ] All 24 acceptance criteria in GDD section 48 pass.
- [ ] No open critical or high-severity bugs.
- [ ] Performance measured on physical phones and recorded.
- [ ] Physical controllers tested over Bluetooth and USB.

## Content and legal
- [ ] No asset marked missing, placeholder or in review.
- [ ] Every third-party asset listed with its licence, and attributions shown in the credits.
- [ ] Godot's licence and third-party notices included.

## Handover
- [ ] Source, documentation, test report, known issues and release notes.
