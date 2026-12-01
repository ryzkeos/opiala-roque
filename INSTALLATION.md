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

## Sister apps (queue, stack, graph)

Peso Queue, Peso Stack and Peso Graph are separate apks. They share the accounts and the data of Peso Collector through its content providers, so install Peso Collector first, open it once, then install the sister app and log in with the same account.

```bash
cd queue
bash scripts/setup_android.sh
flutter pub get
flutter build apk --release
```

Use `stack` or `graph` in place of `queue` for the other apps. Each setup script creates the android project, sets the app name and copies the Android overlay, so always run it instead of calling `flutter create` by hand.

- The workflows `build queue apk`, `build stack apk` and `build graph apk` run the same steps and upload `PesoQueue-apk`, `PesoStack-apk` and `PesoGraph-apk`.
- Peso Queue and Peso Stack need a Peso Collector build that includes the queue provider (0.5.0 or newer, 0.6.0 for Peso Stack). Peso Graph also needs the places provider.
- A sister app shows an update screen when Peso Collector is too old, and an open screen when Peso Collector has not been opened yet.
