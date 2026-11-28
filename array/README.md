# Peso Collector

Buy and sell Philippine peso bills and coins.

## About

Peso Collector is a marketplace app for collectors of Philippine peso bills and coins. Buyers browse a slotted collection, open item details, chat with sellers and avail items. Sellers post items with real photos, track interested buyers per item and confirm payment from chat.

The app is built with Flutter and targets Android. It runs fully on the device: accounts, listings, photos and chats are stored locally, with no server and no mock data. Every account on the same phone shares one marketplace, so you can sign up as a seller, post items, log out, then sign up as a buyer and avail them.

Features:

- sign up and log in with a local account, salted and hashed password, session kept between launches
- role select (buyer or seller), chosen once per account
- seller: shop dashboard, my collection grid, post, edit, publish drafts, mark sold, delete, buyers per item
- buyer: search and filters, featured and rare items, collection grid by slot, item details with front and back photos, wishlist, buy now, purchases with payment status
- photos from camera or gallery, stored in app storage
- chat per item between buyer and seller, photo messages, unread dots, mark as paid and mark as sold
- payment is manual (gcash or bank transfer arranged in chat), the seller confirms it
- array slots: every seller owns a fixed array of 12 slots and each slot holds exactly one item. a taken slot cannot take a second item until the first is sold or removed
- reserve lock: the first buyer to tap buy now owns the item. everyone else sees it as reserved and cannot avail or chat to buy it. it reopens only if the buyer (before payment) or the seller cancels the order. while reserved, the seller cannot edit or delete the listing
- forgot password (email and mobile match) and change password, all stored locally
- settings screen holds edit profile, wishlist, manage purchases, appearance and log out
- text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions and chat messages stop at three lines with an ellipsis, button and filter rows fill the parent width and scroll sideways when too narrow
- light and dark theme, deep green and gold palette

The code sits in `lib/core` for the data, the database, the security, the storage, the state and the theme, in `lib/features` for the auth, home, collection, listing, chat, profile and shop screens, and in `lib/shell` for the bottom navigation. The unit tests are in `test` and the Android project setup script is in `scripts`.

## Credits

- Author: ryzkeos
- Published: November 28, 2026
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
