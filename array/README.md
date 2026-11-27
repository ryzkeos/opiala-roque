# Peso Collector

Buy and sell Philippine peso bills and coins.

## About

Peso Collector is a marketplace app for collectors of Philippine peso bills and coins. Buyers browse a slotted collection, open item details, chat with sellers and avail items. Sellers post items with real photos, track the interested buyers per item and confirm the payment from the chat.

The app is built with Flutter and targets Android. It runs fully on the device: the accounts, the listings, the photos and the chats are stored locally, with no server and no mock data. Every account on the same phone shares one marketplace, so a seller can sign up, post items, sign out, and a buyer can then sign up and avail them.

The roles are buyer and seller and they can be switched at any time from the profile. The seller side has the shop dashboard, the collection grid, the post, the edit, the publish of drafts, the mark sold, the delete and the buyers per item. The buyer side has the search and the filters, the featured and the rare items, the collection grid by slot, the item details with the front and back photos, the wishlist, the buy now and the purchases with the payment status. The photos come from the camera or the gallery and are stored in the app storage.

The collection is an array. Every seller owns a fixed array of twelve slots and each slot holds exactly one item, so a taken slot cannot take a second item until the first is sold or removed. The first buyer to tap buy now owns the item through a reserve lock: everyone else sees it as reserved and cannot avail or chat to buy it. It reopens only if the buyer cancels before payment or the seller cancels the order, and while it is reserved the seller cannot edit or delete the listing.

The chat is per item and runs between the buyer and the seller, with photo messages, unread dots, the mark as paid and the mark as sold. The payment is manual, a gcash or a bank transfer arranged in the chat, and the seller confirms it. The forgot password and the change password match the email and the mobile and are stored locally. The light and the dark theme use a deep green and gold palette.

Text rules: labels are title case, titles stay on one line and slide back and forth when too long, long descriptions and chat messages stop at three lines with an ellipsis, button and filter rows fill the parent width and scroll sideways when too narrow.

The settings screen holds edit profile, wishlist, manage purchases, appearance and log out. The shop sales tile shows the total in pesos, labelled Sales (PHP).

The code is split into the core with the data models, the repositories, the database schema, the password hashing, the photo storage, the app state, the theme and the shared widgets, the features with the auth, the home, the collection, the listing, the chat, the profile and the shop, and the shell with the bottom navigation. The unit tests sit in the test folder and the Android setup script in the scripts folder. The setup script creates the Android project and sets the installed app name to Peso Collector, so it runs instead of calling flutter create by hand. The GitHub Actions workflow builds the apk on every push and uploads it as the PesoCollector.apk artifact.

## Credits

- Author: ryzkeos
- Published: November 27, 2026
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
- Added the reserved state on the slot tile and the listing labels.
- Added the google sign-in button with the not connected toast.

### v0.3.1 (2026-11-27)

- Added the settings screen with edit profile, wishlist, manage purchases, appearance and log out.
- Added the one-line marquee titles, the three-line limits and the title case labels.
- Added the full-width button and filter rows.
- Added the sales tile showing the total in pesos (Sales PHP).