# Peso Stack

The management information system of peso collections.

## About

Peso Stack is a local management system for old Philippine money to collect: eras, series, classes, denominations and variants, six levels deep, with the years, material, rarity and status of every piece and a collected mark for each one. The collection marks live on the phone in shared preferences, so the catalog keeps its data on the device. The app is a sister app of Peso Collector: it runs on the same phone and signs in with the same Peso Collector account, and Peso Collector keeps the account.

Features:

- the old money catalog: six levels from era to variant, covering the Spanish colonial, American colonial, postwar republic and modern republic issues
- every catalog piece carries its years, material, rarity, status and a collector note, and every era and series shows how much of it is already collected
- collected marks saved on the phone, a catalog progress bar and a hard left count for the rare and very rare pieces
- a profile in the Peso Collector style: avatar, catalog stats, account rows, appearance switch and log out
- sign up and log in with a Peso Collector account. one sign up works in every Peso app
- clear screens when Peso Collector is missing, not opened yet or too old
- text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions stop at three lines with an ellipsis, rows fill the parent width, and a button shows only its icon when its cell is too short for the label
- light and dark theme, deep green and gold palette

Peso Stack needs Peso Collector 0.6.0 or newer for the sign in.

The code sits in `lib/core` for the data, the state, the theme and the shared widgets, in `lib/features` for the catalog, the auth and profile screens, and in `lib/shell` for the bottom navigation. The unit tests are in `test` and the Android project setup script and the provider channel are in `scripts` and `android_overlay`.

## Usage

Open Peso Stack, log in with your Peso Collector account and land on the Catalog. Pick an era, then a series, a class, a denomination and a variant, and mark the pieces you own. Open the Profile tab to see how much of the catalog is collected.

## Credits

- Author: ryzkeos
- Published: December 2, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, Kotlin

## Version history

### v0.3.0 (2026-12-02)

- Removed the Browse and Stack tabs and the code behind them. The app is now the catalog and the profile.

### v0.2.2 (2026-12-02)

- The profile photo refreshes when the app resumes.

### v0.2.1 (2026-12-02)

- Centered profile header matching Peso Collector, with the photo avatar, edit badge and photo upload wired into Peso Collector.

### v0.2.0 (2026-12-02)

- Added the old money catalog: six levels of Philippine numismatics with years, material, rarity, status and collector notes.
- Added collected marks, catalog progress, a hard left count and the catalog entry in the bottom navigation.
- Rebuilt the profile screen in the Peso Collector style with catalog stats and account rows.

### v0.1.0 (2026-12-01)

- Added the read only collection viewer: collectors, slots, cells and items with photos.
- Added the page stack that drives the navigation and the Recently Viewed stack.
- Added the sign in with the Peso Collector accounts through the content provider.
