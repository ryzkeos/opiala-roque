# Peso Queue

Line up for the pesos you want.

## About

Peso Queue is a sister app of Peso Collector. It runs on the same phone, signs in with the same Peso Collector account and keeps no data of its own, only the theme choice and the login session. Peso Collector owns the data and serves it through its content provider.

The app is built on a queue, a first in, first out structure. Every item for sale or swap has its own line. A buyer joins the line and waits. The person at the front gets the turn, which lasts 24 hours. During the turn only that buyer can avail the item in Peso Collector. If the turn passes, the next person moves up. The people ahead and behind are counted by `LineView`, which walks a linked `LineQueue`.

Features:

- sign up and log in with a Peso Collector account. one sign up works in every Peso app
- Market tab: search, All, Bills and Coins filters, every item with the length of its line
- item screen: front and back photos, details, the line with your position, people ahead and behind, join and leave line
- Lines tab: every line you are in, with your turn and the time left, and a button to open Peso Collector to avail
- Selling tab: the items you sell, each with a Serve Queue button. An item opens its own queue page with the buyers in order, and a buyer opens a details modal with message, offer, Approve, Reject and Message
- clear screens when Peso Collector is missing, not opened yet or too old
- text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions stop at three lines with an ellipsis, rows fill the parent width, and a button shows only its icon when its cell is too short for the label
- its own launcher icon, a cream tile with a line of coins and a gold coin at the front
- light and dark theme, deep green and gold palette

The code sits in `lib/core` for the data, the structures, the state, the theme and the shared widgets, in `lib/features` for the auth, market, item, lines, selling and profile screens, and in `lib/shell` for the bottom navigation. The unit tests are in `test` and the Android setup script and the provider channel are in `scripts` and `android_overlay`.

## Usage

Open Peso Collector once and sign up or log in. Open Peso Queue and log in with the same account. Pick an item in the Market and tap Join Line. When the Lines tab says Your Turn, open Peso Collector and avail the item before the time runs out.

## Credits

- Author: ryzkeos
- Published: December 1, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, Kotlin

## Version history

### v0.3.1 (2026-12-03)

- Selling is now a list of your items. Each item has a Serve Queue button that opens a page with its queue.
- Serve First In Line opens a modal with the buyer's details, message and offer, and Approve, Reject and Message buttons. Approve and Reject ask for confirmation.
- Tap any buyer in the queue to see the same details.

### v0.3.1 (2026-12-02)

- Added a launcher icon for the phone home screen: a cream tile with a line of coins and a gold coin at the front.

### v0.3.0 (2026-12-02)

- Joining a line opens a sheet for a message and an offer in pesos, or a swap description for swap items.
- The seller card shows the item photo, price, each buyer with their message and offer, and how the offer compares with the asking price.
- Sellers can approve, reject or send a message to the first buyer, and message anyone else in line.
- Requires Peso Collector 0.8.0.

### v0.2.1 (2026-12-02)

- Selling shows who a reserved item is for instead of serving the next buyer.
- Profile photos refresh when the app resumes.
- Requires Peso Collector 0.7.1.

### v0.2.0 (2026-12-02)

- Selling tab shows a serve panel: only the first buyer in line, with an optional message and Approve or Reject buttons. Approve confirms the buyer and opens payment, Reject sends a message and moves the line on.
- Centered profile header matching Peso Collector, with the photo avatar, edit badge and photo upload wired into Peso Collector.
- Requires Peso Collector 0.7.0.

### v0.1.0 (2026-12-01)

- Added the first in, first out line per item with the join, leave and turn flow.
- Added the market, item, lines and selling screens.
- Added the sign in with the Peso Collector accounts through the content provider.
