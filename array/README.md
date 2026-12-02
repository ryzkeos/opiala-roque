# Peso Collector

Buy and sell Philippine peso bills and coins.

## About

Peso Collector is an app for collecting Philippine peso bills and coins, and for trading the ones you choose to let go. Every collector owns one fixed array of slots, one slot per denomination, and each slot has a fixed number of cells that hold one item each. Items stay in your collection, not for sale, until you decide to list them for sale or for swap.

The app is built with Flutter and targets Android. It runs fully on the device: accounts, items, photos and chats are stored locally, with no server and no mock data. Every account on the same phone shares one marketplace, so you can sign up, fill your cells, list a few, log out, then sign up as another collector and avail them.

Features:

- sign up and log in with a local account, salted and hashed password, session kept between launches. everyone collects and anyone can sell. one admin account (admin@local.com) is created on the first launch
- the collection array: 12 slots (PHP 1000, 500, 200, 100, 50 and 20 bills, 20, 10, 5 and 1 peso coins, commemorative and error / misprint) with fixed empty cells inside each slot, 6 per denomination and 12 for the two special slots. a cell shows nothing until you add an item, and the series comes from the item itself
- one item per cell: a filled cell never takes a second item, and you cannot keep the same series and year twice in a slot. each slot shows how full it is, like 3/6
- items start as collected and are not for sale. each item can be kept, listed for sale with a price, or listed for swap. only listed items show on the market, and a collector's profile shows their collection with empty states for what they do not have yet
- when a sale or swap is completed in chat, the item moves into the first free cell of the buyer's matching slot as collected. you cannot avail a series and year you already own, or an item for a slot that is full
- market: search and filters (including swap), featured and rare items, browse by slot, item details with front and back photos, wishlist, buy now or request swap, purchases with payment status
- photos from camera or gallery, stored in app storage
- chat per item, photo messages, unread dots, selling and buying filters, mark as paid and mark as sold or swapped
- payment is manual (gcash or bank transfer arranged in chat), the seller confirms it
- reserve lock: the first buyer to tap buy now owns the item. everyone else sees it as reserved. it reopens only if the buyer (before payment) or the owner cancels the order. while reserved, the owner cannot edit, unlist or remove the item
- forgot password (email and mobile match) and change password, all stored locally
- settings screen holds edit profile, wishlist, manage purchases, appearance and log out
- profile has a meeting point card where a seller sets a name, latitude and longitude. Peso Graph shows it on its map
- text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions and chat messages stop at three lines with an ellipsis, button and filter rows fill the parent width and scroll sideways when too narrow
- its own launcher icon, a gold tile with a grid of coin slots
- light and dark theme, deep green and gold palette
- admin role: the admin signs in and finds Mockup Data in Settings. Generate fills the database with ten collectors, items with generated photos, chats, pending, paid and completed orders, queues with a buyer on turn, wishlists and meeting points around Valenzuela, and gives the admin a collection with orders of their own. Reset removes only the generated data. every mock account uses the password shown on that screen

The code sits in `lib/core` for the data, the database, the security, the storage, the state and the theme, in `lib/features` for the auth, home, collection, listing, chat, profile and shop screens, and in `lib/shell` for the bottom navigation. The unit tests are in `test` and the Android project setup script is in `scripts`.

## Credits

- Author: ryzkeos
- Published: November 28, 2026
- Updated: December 1, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, SQLite

## Version history

### v0.9.1 (2026-12-02)

- Added a launcher icon for the phone home screen: a gold tile with a grid of coin slots.

### v0.9.0 (2026-12-02)

- Added the admin role with a seeded admin account and a Mockup Data screen with Generate and Reset buttons for demonstrations (database version 7, `is_mock` on listings).
- Field labels are title case and read like Enter Email. Example hints were removed from every input.

### v0.8.0 (2026-12-02)

- Availing an item in Peso Collector now puts the buyer in the seller's queue. A buyer who avails while others wait joins the line, and a direct avail shows as availed in Peso Queue.
- Line entries store a buyer message and offer (database version 6). The provider reads them on join and returns them to the seller.
- New provider method `send_message` lets a seller message any buyer in line. `ping` returns 4.

### v0.7.1 (2026-12-02)

- A buyer whose turn is rejected cannot join the line or avail that item for 24 hours.
- Approve is blocked while another buyer holds an open order.
- Profile photos now show on the seller card, chats, buyers and pending orders.
- Changing or resetting the password ends sister app sessions.
- Removed the unused `set_avatar` provider method and the duplicate remove photo button.

### v0.7.0 (2026-12-02)

- Centered profile header with a photo avatar, an edit badge at the lower right of the circle and a photo upload sheet, rewired into every sister app.
- New provider APIs for every sister app: `approve_buyer`, `reject_buyer` and an `avatar/<user_id>` photo path.
- FIFO serving is now explicit in Peso Queue: only the first buyer in line can be approved or rejected, each action sends a chat message, and a `rejected` line status was added.
- The `users` table gains an `avatar` column, database version 5.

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

### v0.4.1 (2026-11-30)

- Removed the cell numbers from the array.
- Cells no longer come with preset series. The series is chosen on the item, and empty cells stay empty.
- A collector's profile now shows their collection, with empty states for the slots they have nothing in.
- Shortened the Edit and Private buttons on the item screen so they fill the width evenly.

### v0.5.0 (2026-12-01)

- Added a content provider so Peso Queue, a second app on the same phone, can use your Peso Collector account and the items for sale.
- Each item for sale now has a first-come line. Whoever is at the front has 24 hours to avail it, and nobody else can avail it in that time.
- Availing an item with a line is blocked until it is your turn. The cancel and sale flows move the line along.
- The item screen shows how many people are in line and who is next.
- The database moves to version 3 with the line, session and sign-in attempt tables.

### v0.6.0 (2026-12-01)

- Upgraded the queue content provider to contract version 2 for Peso Stack: added `list_collectors`, `get_collection`, `get_slot`, `total` and `owner_id` filtering on `list_items`, `status` and `cell_index` on items, and read-only `get_item` and photo access for collected items.
- Added `owner_lines` on the queue content provider so Peso Queue sellers can see everyone lined up per active item.
- Integrated `PlacesProvider` and database version 4 (`places` table) so Peso Graph can read and store seller meeting points.
- Added `CollectionCounts` and `SlotCount` models with unit tests for collection counts.

