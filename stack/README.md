# Peso Stack

Browse the old money of the Philippines and every peso collection, one page at a time.

## About

Peso Stack has two halves. The Catalog is a local management system for old Philippine money to collect: eras, series, classes, denominations and variants, six levels deep, with the years, material, rarity and status of every piece and a collected mark for each one. The collection marks live on the phone in shared preferences, so the catalog works before any account is opened. The second half is the read only viewer for the collections kept in Peso Collector. It is a sister app: it runs on the same phone, signs in with the same Peso Collector account and keeps no collection data of its own. Peso Collector owns the listings and serves them through its content provider, so Peso Stack never writes anything there. Availing, chat and listing stay in Peso Collector.

The app is built on a stack, a last in, first out structure. Every screen you open is pushed on top of the stack and Back pops the top one, so the page opened last is the first one closed. The Stack tab draws the live stack from the top down, and tapping a page pops everything above it. A second stack, Recently Viewed, keeps the items you opened with the newest on top. Peso Queue, the other sister app, shows the first in, first out side of the same idea.

Features:

- the old money catalog: six levels from era to variant, covering the Spanish colonial, American colonial, postwar republic and modern republic issues
- every catalog piece carries its years, material, rarity, status and a collector note, and every era and series shows how much of it is already collected
- collected marks saved on the phone, a catalog progress bar and a hard left count for the rare and very rare pieces
- a profile in the Peso Collector style: avatar, catalog stats, account rows, appearance switch and log out
- sign up and log in with a Peso Collector account. one sign up works in every Peso app
- browse every collector, ten per page, with search and a numbered pager. going back returns to the same page
- open a collector to see the twelve slots with their filled cells, then a slot to see every cell in order, filled or empty
- open an item to see every field and the front and back photos, with a link to its owner and to its slot
- the Stack tab with the live stack, a pop button and a clear button, and the Recently Viewed stack
- clear screens when Peso Collector is missing, not opened yet or too old
- text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions stop at three lines with an ellipsis, rows fill the parent width, and a button shows only its icon when its cell is too short for the label
- light and dark theme, deep green and gold palette

Peso Stack needs Peso Collector 0.6.0 or newer for the viewer, which serves the collection methods of provider contract version 2.

The code sits in `lib/core` for the data, the navigation, the state, the structures, the theme and the shared widgets, in `lib/features` for the catalog, the auth, browse, stack view and profile screens, and in `lib/shell` for the bottom navigation. The unit tests are in `test` and the Android project setup script and the provider channel are in `scripts` and `android_overlay`.

## Usage

Open Peso Stack and land on the Catalog. Pick an era, then a series, a class, a denomination and a variant, and mark the pieces you own. Open the Profile tab to see how much of the catalog is collected. For the sister app viewer, open Peso Collector once and sign up or log in, then open Peso Stack and log in with the same account. Pick a collector, then a slot, then an item. Use Back or the Stack tab to go back up.

## Credits

- Author: ryzkeos
- Published: December 2, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, Kotlin

## Version history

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
