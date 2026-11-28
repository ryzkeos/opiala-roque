# Opiala Roque

Two projects for Opiala Roque: Peso Collector, a marketplace app for Philippine currency collectors, and Money Collector Queue, a queue and payment system for the same trade.

## About

This repository holds two systems.

The Array project is Peso Collector, a marketplace app for collectors of Philippine peso bills and coins. Buyers browse a slotted collection, open item details, chat with sellers and avail items. Sellers post items with real photos, track the interested buyers per item and confirm the payment from the chat. The whole app lives in the array folder, with the Flutter code, the unit tests and the Android setup script.

The app is built with Flutter and targets Android. It runs fully on the device: the accounts, the listings, the photos and the chats are stored locally, with no server and no mock data. Every account on the same phone shares one marketplace, so a seller can sign up, post items, sign out, and a buyer can then sign up and avail them.

The roles are buyer and seller and they can be switched at any time from the profile. The seller side has the shop dashboard, the collection grid, the post, the edit, the publish of drafts, the mark sold, the delete and the buyers per item. The buyer side has the search and the filters, the featured and the rare items, the collection grid by slot, the item details with the front and back photos, the wishlist, the buy now and the purchases with the payment status. The photos come from the camera or the gallery and are stored in the app storage.

The chat is per item and runs between the buyer and the seller, with photo messages, unread dots, the mark as paid and the mark as sold. The payment is manual, a gcash or a bank transfer arranged in the chat, and the seller confirms it. The forgot password and the change password match the email and the mobile and are stored locally. The light and the dark theme use a deep green and gold palette.

The Queue project is Money Collector Queue, a queue and payment system for the same trade. Buyers reserve an item and take a number, collectors serve the counter and record the payment, and the admin approves every queue, the reservations and the cash turnovers. It has a payment verification queue, a counter queue with regular and priority lanes and a live board with no names, and a visit queue for the collector routes. The server is Dart with SQLite, the app is Flutter for Android, and the shared package holds the rules, the statuses, the forms and the offline outbox. Payments can be recorded offline and are sent in order when the server is reachable. It lives in the queue folder.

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

### v0.4.0 (2026-11-28)

- Added the settings screen, the one-line marquee titles, the three-line limits, the title case labels and the full-width button rows to Peso Collector.
- Added the sales tile showing the total in pesos.
- Fixed the shop app bar and removed the unused imports.
- Added Money Collector Queue with the three queues, the approvals, the transaction ledger, the audit log and the offline payment recording.
