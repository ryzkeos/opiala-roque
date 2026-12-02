# Peso Stack

The management information system of peso collections.

## About

Peso Stack is a local management system for old Philippine money to collect: eras, series, classes, denominations and variants, six levels deep, with the years, material, rarity and status of every piece and a collected mark for each one. The marks live on the phone in shared preferences. It is a sister app of Peso Collector: it runs on the same phone and signs in with the same Peso Collector account, and your profile, photo and shelf counts come from there. Peso Stack never writes anything to Peso Collector.

The catalog is built on a stack, a last in, first out structure. Every page you open is pushed on top of the back stack. Prev pops the top page and puts it on a second stack, the forward stack, and Forward pops it from there and puts it back. Opening a new page clears the forward stack, the same way a browser does. The layers button opens the live stack, drawn from the top down, and tapping a page pops down to it.

Features:

- the old money catalog: six levels from era to variant, covering the Spanish colonial, American colonial, postwar republic and modern republic issues
- a Prev and Forward bar on every catalog page, backed by two stacks, with the stack size on the middle button
- a stack sheet that lists the back stack and the forward stack, a page at a time, with tap to jump and a clear button
- breadcrumbs and a home button that return to any level without losing the way forward
- featured pages: every page opens with a featured 16:9 card for the level you are on, with its years, piece count and progress, and the next level is listed right below it, so the catalog reads top down: catalog and eras, an era and its series, a series and its classes, and so on down to the variants
- information cards: every card shows its level, piece count, years, rarity mix bar, missing and hard left counts, the rarest rarity, a short description and a progress bar. piece cards carry years, material, rarity, status, a collector note and a quick collected mark
- filters on every list: All, Missing, Collected and Hard Left
- a Next To Find list on the catalog home and on the profile, and the other pieces of the same series on every piece page
- a profile in the Peso Collector style: avatar, catalog progress, collected, listed and sold counts from Peso Collector, hard pieces left, next to find, open pages and a settings screen
- settings with the account rows, the appearance switch and log out
- sign up and log in with a Peso Collector account. one sign up works in every Peso app
- clear screens when Peso Collector is missing, not opened yet or too old
- text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions stop at three lines with an ellipsis, rows fill the parent width, and a button shows only its icon when its cell is too short for the label
- its own launcher icon, a dark green tile with a stack of gold coins
- light and dark theme, deep green and gold palette

Peso Stack needs Peso Collector 0.6.0 or newer.

The code sits in `lib/core` for the data, the navigation, the state, the structures, the theme and the shared widgets, in `lib/features` for the catalog, the auth and profile screens, and in `lib/shell` for the bottom navigation. The Android project setup script and the provider channel are in `scripts` and `android_overlay`.

## Usage

Open Peso Stack and land on the Catalog. Pick an era, then a series, a class, a denomination and a variant, and mark the pieces you own. Use Prev to go up one page and Forward to come back down. Tap the layers button to see the whole stack and jump to any page. Open the Profile tab to see how much of the catalog is collected, and the gear for settings. Log in with the account you made in Peso Collector.

## Credits

- Author: ryzkeos
- Published: December 2, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, Kotlin

## Version history

### v0.4.0 (2026-12-02)

- Catalog pages now open with a featured 16:9 card and list the next level below it. The breadcrumb row and the long header card were replaced by the card and a compact list with a progress ring.

### v0.3.1 (2026-12-02)

- Added a launcher icon for the phone home screen: a dark green tile with a stack of gold coins.

### v0.3.0 (2026-12-02)

- The catalog now runs on a back stack and a forward stack, with a Prev and Forward bar, a stack sheet, breadcrumbs and a home button.
- Richer catalog cards with rarity mix, years, counts, progress and filters.
- Profile rebuilt to match Peso Collector, with a settings screen.
- Removed the Browse and Stack tabs. The app now has Catalog and Profile.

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
