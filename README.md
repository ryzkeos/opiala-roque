# Opiala Roque

The Peso Collector project: a marketplace app for Philippine currency collectors.

## About

This repository holds Peso Collector, the Opiala Roque project. Every collector owns one fixed array of slots, one slot per denomination, and each slot has a fixed number of cells that hold one item each. Items stay in the collection, not for sale, until the owner lists them for sale or for swap. Buyers browse the market, open item details, chat with owners and avail items. The whole app lives in the array folder, with the Flutter code, the unit tests and the Android setup script.

The app is built with Flutter and targets Android. It runs fully on the device: the accounts, the items, the photos and the chats are stored locally, with no server and no mock data. Every account on the same phone shares one marketplace, so a collector can sign up, fill cells, list a few, sign out, and another collector can then sign up and avail them.

There are no roles: everyone collects and anyone can sell. The collection tab shows the twelve slots with their fill counts, and each slot opens to its fixed cells. A cell is claimed by adding an item with its series, year, condition and photos, and it can be kept, listed for sale with a price or listed for swap. The market has the search and the filters, the featured and the rare items, the browse by slot, the item details with the front and back photos, the wishlist, the buy now and the purchases with the payment status. When a sale or swap is completed, the item moves into the first free cell of the buyer's matching slot, and a buyer who already owns that series and year, or whose slot is full, cannot avail it. A collector's profile shows their collection, with empty states for what they do not have yet. The photos come from the camera or the gallery and are stored in the app storage.

The chat is per item, with photo messages, unread dots, the mark as paid and the mark as sold or swapped. The payment is manual, a gcash or a bank transfer arranged in the chat, and the owner confirms it. The forgot password and the change password match the email and the mobile and are stored locally. The light and the dark theme use a deep green and gold palette.

## Sister Apps

- Peso Queue (`queue`): a first in, first out line per item for sale. Buyers join the line and take their turn. Sellers see who is lined up.
- Peso Stack (`stack`): the management information system of peso collections, an old Philippine money catalog with collected marks and progress, walked through with a back stack and a forward stack.
- Peso Graph (`graph`): sellers and buyers on an OpenStreetMap map, with the shortest road path from a buyer to a seller.

They share the Peso Collector accounts and data through its content providers. The plan for all of them is in `plan.md`, and the notes for the next agent are in `finished.md`.

## Credits

- Author: ryzkeos
- Published: November 27, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, SQLite

## Version history

### v0.1 (2026-11-27)

- Added the user interface prototype from the mid fidelity wireframes with the mock data and the apk build workflow.

### v0.2 (2026-11-27)

- Replaced the mock data with the local SQLite data layer, the accounts, the photos, the chat and the payment flow.

### v0.2.1 (2026-11-27)

- Fixed the app name to Peso Collector.
- Added the forgot password and the change password.
- Made the stat tiles and the seller card tappable and added the seller listings screen.

### v0.3.0 (2026-11-27)

- Added the array slots: every seller owns twelve slots and each slot holds one item.
- Added the reserve lock on buy now, with the cancel order flow that releases the item.
- Added the google sign-in button with the not connected toast.

### v0.3.1 (2026-11-27)

- Added the settings screen with edit profile, wishlist, manage purchases, appearance and log out.
- Added the one-line marquee titles, the three-line limits and the title case labels.
- Added the full-width button and filter rows.
- Added the sales tile showing the total in pesos (Sales PHP).

### v0.4.0 (2026-11-29)

- Rebuilt the collection as a real array: twelve slots with fixed cells per series, eighty cells in total, one item per cell.
- Items start as collected and private, and only reach the market when listed for sale or for swap.
- Removed the buyer and seller roles.
- A completed sale or swap moves the item into the buyer's matching cell.

### v0.4.1 (2026-11-30)

- Removed the cell numbers and the preset series from the array. The series is chosen on the item.
- Added the collection showcase on a collector's profile.
