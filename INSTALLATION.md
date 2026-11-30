# Installation

How to set up and run each system in this repository.

## Prerequisites

- Flutter 3.27 or newer, the Android SDK and Java 17 for both systems.

Each system is independent. Run only the one you need.

## Peso Collector (array)

```bash
cd array
bash scripts/setup_android.sh
flutter pub get
flutter build apk --release
```

The apk is written to `build/app/outputs/flutter-apk/app-release.apk`. The setup script creates the android project and sets the installed app name to Peso Collector, so always run it instead of calling `flutter create` by hand.

- The GitHub Actions workflow `build array apk` runs the same steps on every push to the `array` branch and uploads the apk as the `PesoCollector-apk` artifact (`PesoCollector.apk`). The workflow file lives at `.github/workflows/` in the repo root because GitHub only reads workflows from there.
- Install the apk on a phone or an emulator and sign up. The accounts, the listings, the photos and the chats are stored on the device.

## Money Collector Queue (queue)

```bash
cd queue/frontend
flutter create --platforms=android --org com.ryzkeos --project-name queue_app .
rm -rf test
flutter pub get
flutter analyze
flutter build apk --debug
```

The apk is written to `build/app/outputs/flutter-apk/app-debug.apk`. Release signing is not set up.

### First run

Open the app and create the admin account. Then log in as the admin, check the settings, add the collectors and the items, and set the items to available. The buyers register in the app on the same phone and wait for the approval.

## Notes

- The queue app keeps everything on the phone. The database is not encrypted, and the login session uses secure storage.
- The rules of the queue app are in `queue/frontend/lib/data`, and the statuses, the forms, the formatting and the queue calling order are in `queue/shared`.
- Check the shared components in `queue/frontend/lib/components/common` before adding new ones. They include the popover, the date and time fields, the dropdown, the full-width rows and grids and the short button labels.
- Database changes go in a new entry in `_MIGRATIONS` in `queue/frontend/lib/data/schema.dart`. It has to work on the older SQLite versions of Android.
- The local files, the databases and the uploads are not committed.
