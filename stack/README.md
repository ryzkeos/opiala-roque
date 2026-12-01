# Peso Stack

Browse every peso collection, one page at a time.

## About

Peso Stack is a read only viewer for the collections kept in Peso Collector. It is a sister app: it runs on the same phone, signs in with the same Peso Collector account and keeps no data of its own, only the theme choice and the login session. Peso Collector owns the data and serves it through its content provider, so Peso Stack never writes anything. Availing, chat and listing stay in Peso Collector.

The app is built on a stack, a last in, first out structure. Every screen you open is pushed on top of the stack and Back pops the top one, so the page opened last is the first one closed. The Stack tab draws the live stack from the top down, and tapping a page pops everything above it. A second stack, Recently Viewed, keeps the items you opened with the newest on top. Peso Queue, the other sister app, shows the first in, first out side of the same idea.

Features:

- sign up and log in with a Peso Collector account. one sign up works in every Peso app
- browse every collector, ten per page, with search and a numbered pager. going back returns to the same page
- open a collector to see the twelve slots with their filled cells, then a slot to see every cell in order, filled or empty
- open an item to see every field and the front and back photos, with a link to its owner and to its slot
- the Stack tab with the live stack, a pop button and a clear button, and the Recently Viewed stack
- clear screens when Peso Collector is missing, not opened yet or too old
- text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions stop at three lines with an ellipsis, rows fill the parent width, and a button shows only its icon when its cell is too short for the label
- light and dark theme, deep green and gold palette

Peso Stack needs Peso Collector 0.6.0 or newer, which serves the collection methods of provider contract version 2.

The code sits in `lib/core` for the data, the navigation, the state, the structures, the theme and the shared widgets, in `lib/features` for the auth, browse, stack view and profile screens, and in `lib/shell` for the bottom navigation. The unit tests are in `test` and the Android project setup script and the provider channel are in `scripts` and `android_overlay`.

## Usage

Open Peso Collector once and sign up or log in. Open Peso Stack and log in with the same account. Pick a collector, then a slot, then an item. Use Back or the Stack tab to go back up.

## Credits

- Author: ryzkeos
- Published: December 1, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, Kotlin

## Version history

### v0.1.0 (2026-12-01)

- Added the read only collection viewer: collectors, slots, cells and items with photos.
- Added the page stack that drives the navigation and the Recently Viewed stack.
- Added the sign in with the Peso Collector accounts through the content provider.
