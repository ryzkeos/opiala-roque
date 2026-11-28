# Installation

How to set up and run each system in this repository.

## Prerequisites

- Flutter 3.27 or newer, the Android SDK and Java 17 for both systems.
- Dart 3.5 or newer for the Money Collector Queue server, with the sqlite3 and openssl libraries.
- The Money Collector Queue server runs on Linux, macOS or Termux. There is no Windows support yet.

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

### Server

```bash
cd queue/backend
dart pub get
dart run bin/create_admin.dart
dart run bin/server.dart
```

- The server listens on `0.0.0.0:8080`.
- The settings come from environment variables. The example file is `backend/.env.example` and it is not loaded automatically, so export the values or use your own loader.
- The data is saved in `backend/data/`.
- Back up with `dart run bin/backup.dart`. It copies the database, and `data/uploads/` has to be copied too. To restore, stop the server, put the backup at `data/queue.db` and delete `queue.db-wal` and `queue.db-shm`.

### App

```bash
cd queue/frontend
flutter create --platforms=android --org com.ryzkeos --project-name queue_app .
rm -rf test
flutter pub get
flutter analyze
flutter build apk --debug --dart-define=API_URL=http://192.168.1.10:8080
```

- The default address is `http://10.0.2.2:8080` for the Android emulator, and it can also be changed on the log in screen.
- Debug builds allow plain http for local network testing.
- Release builds need https: put the server behind an https reverse proxy, set `TRUST_PROXY=true` (only behind your own proxy), block the direct access to port 8080, then run `flutter build apk --release --dart-define=API_URL=https://your.domain`.
- Release signing is not set up.

### First run

Log in as the admin, check the settings, add the collectors and the items, and set the items to available. The buyers register in the app and wait for the approval.

## Notes

- The phone database is not encrypted. The session token uses secure storage.
- The queue numbers, the boards and the call order come from the shared package in `queue/shared`, which both the server and the app use.
- Check the shared components in `queue/frontend/lib/components/common` before adding new ones. They include the popover, the date and time fields, the dropdown, the rows, the card grids and the short button labels.
- Database changes go in a new entry in `_MIGRATIONS`.
- The local files, the databases and the uploads are not committed.
