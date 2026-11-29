# Peso Collector

Buy and sell Philippine peso bills and coins.

## About

Peso Collector is an app for collecting Philippine peso bills and coins, and for trading the ones you choose to let go. Every collector owns one fixed array of 80 cells. Each cell is one denomination in one series, it holds exactly one item, and nobody else can touch it. Items stay private as part of your collection until you decide to list them for sale or for swap.

The app is built with Flutter and targets Android. It runs fully on the device: accounts, items, photos and chats are stored locally, with no server and no mock data. Every account on the same phone shares one marketplace, so you can sign up, fill your cells, list a few, log out, then sign up as another collector and avail them.

Features:

- sign up and log in with a local account, salted and hashed password, session kept between launches. there are no roles: everyone collects and anyone can sell
- the collection array: 12 slots (PHP 1000, 500, 200, 100, 50 and 20 bills, 20, 10, 5 and 1 peso coins, commemorative and error / misprint) with fixed cells inside each slot. bills have 6 cells (English, Pilipino, Ang Bagong Lipunan, New Design, New Generation, Polymer), coins have 5 (Pilipino, Ang Bagong Lipunan, Flora and Fauna, BSP, New Generation Coin), commemorative and error / misprint have 12 numbered cells. cells are addressed like `[1][3]`
- one item per cell: a filled cell never takes a second item, and the database enforces it. each slot shows how full it is, like 3/6
- items start as collected and private. each item can be kept, listed for sale with a price, or listed for swap. only listed items show on the market
- when a sale or swap is completed in chat, the item moves into the buyer's matching cell as collected. you can only avail an item whose cell is empty in your own array, so nobody ends up with duplicates
- market: search and filters (including swap), featured and rare items, browse by slot, item details with front and back photos, wishlist, buy now or request swap, purchases with payment status
- photos from camera or gallery, stored in app storage
- chat per item, photo messages, unread dots, selling and buying filters, mark as paid and mark as sold or swapped
- payment is manual (gcash or bank transfer arranged in chat), the seller confirms it
- reserve lock: the first buyer to tap buy now owns the item. everyone else sees it as reserved. it reopens only if the buyer (before payment) or the owner cancels the order. while reserved, the owner cannot edit, unlist or remove the item
- forgot password (email and mobile match) and change password, all stored locally
- settings screen holds edit profile, wishlist, manage purchases, appearance and log out
- text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions and chat messages stop at three lines with an ellipsis, button and filter rows fill the parent width and scroll sideways when too narrow
- light and dark theme, deep green and gold palette

The code sits in `lib/core` for the data, the database, the security, the storage, the state and the theme, in `lib/features` for the auth, home, collection, listing, chat, profile and shop screens, and in `lib/shell` for the bottom navigation. The unit tests are in `test` and the Android project setup script is in `scripts`.

## Credits

- Author: ryzkeos
- Published: November 28, 2026
- Updated: November 29, 2026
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

### v0.3.1 (2026-11-28)

- Added the settings screen with the edit profile, the wishlist, the manage purchases, the appearance and the log out.
- Added the one-line marquee titles, the three-line limits and the title case labels.
- Added the full-width button and filter rows.
- Added the sales tile showing the total in pesos.
- Fixed the shop app bar and removed the unused imports.

### v0.4.0 (2026-11-29)

- Rebuilt the collection as a real array: twelve slots with fixed cells per series, eighty cells in total, one item per cell.
- Items now start as collected and private. They only reach the market when the owner lists them for sale or for swap.
- Removed the buyer and seller roles. Everyone collects and anyone can sell.
- A completed sale or swap moves the item into the buyer's matching cell. A buyer whose cell is already filled cannot avail it.
- Merged the shop dashboard into the profile and added the selling and buying chat filters.
- Added a database upgrade that places existing items into their cells.
