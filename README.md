# NINETY — Flutter 90-day life planner

A Persian RTL, premium dark-mode habit and task planner with emerald, gold and purple accents.

## Features
- Dashboard for the 90-day journey
- Physical, mental and financial habit pillars
- Daily habit completion
- Task list with priority, completion and delete
- Progress overview and weekly reflection prompts
- Daily local notification scheduling
- Local persistence with SharedPreferences
- Android and Windows-ready Flutter project

## Run locally
Install Flutter stable and Android Studio (Android SDK), then:

```bash
flutter pub get
flutter run
```

## Build Android APK
```bash
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`

## Build Windows desktop
On Windows with Visual Studio C++ desktop workload:
```bash
flutter config --enable-windows-desktop
flutter build windows --release
```

## GitHub Actions
Push this repository to GitHub. The workflow at `.github/workflows/build-apk.yml` builds a release APK on every push to `main` and uploads it as an artifact. Create a GitHub Release to publish the APK as a downloadable release asset.

## Notes
- User data is stored locally on each device. Cloud sync/account support is not included yet.
- Android notification permission is requested in-app. Some Android versions and device manufacturers may require battery/background settings for reliable delivery.
- This repository contains source code; APK compilation happens through Flutter locally or GitHub Actions.
