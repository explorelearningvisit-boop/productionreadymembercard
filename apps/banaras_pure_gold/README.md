# Banaras Pure Gold — Plant Intelligence

Separate Flutter application in the shared repository; it does not replace BAD GYM.

## Current stage
Stage 0/1: isolated Flutter scaffold, brand direction, requirements and mobile dashboard shell. Values are DEMO; no plant backend or live data is connected.

## Bootstrap and run
From this directory:
```sh
flutter create --project-name banaras_pure_gold --platforms android .
flutter pub get
flutter run
```

## QA
```sh
dart format lib test
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```
