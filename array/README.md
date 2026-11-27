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

## Installation

Requirements: Flutter 3.27 or newer, Android SDK, Java 17.

```
git clone https://github.com/ryzkeos/opiala-roque.git
cd opiala-roque/array
bash scripts/setup_android.sh
flutter pub get
flutter build apk --release
```

The apk is written to `build/app/outputs/flutter-apk/app-release.apk`. The setup script creates the android project and sets the installed app name to Peso Collector, so always run it instead of calling `flutter create` by hand.

The github actions workflow `build array apk` runs the same steps on every push to the `array` branch and uploads the apk as the `PesoCollector-apk` artifact (`PesoCollector.apk`). The workflow file lives at `.github/workflows/` in the repo root because github only reads workflows from there.

## Usage

- sign up and pick buyer or seller
- seller: tap an empty slot in the collection tab to claim it and post an item, tap a filled slot to manage it, publish a draft, view buyers or mark it sold
- buyer: open a slot from the collection tab or search on home, then chat with the seller or buy now
- seller chat: after a buyer avails, tap mark as paid when the payment arrives, then mark as sold. either side can cancel an open order from the chat to release the item
- tap the stat tiles on the shop and profile screens to jump to listings, sold items, purchases, wishlist or chats
- tap the seller card on an item to see all of that seller's listings
- settings (gear icon on profile): edit profile, wishlist, manage purchases, system, light or dark theme, log out
- the shop sales tile shows the total in pesos, labelled Sales (PHP)

## Structure

```
lib/
  core/
    data/      models, slots, user, listing and chat repositories (sqlite)
    db/        database schema
    security/  password hashing
    storage/   photo storage
    state/     app state and scope
    theme/     colors and theme
    widgets/   shared widgets
  features/    auth, home, collection, listing, chat, profile, shop
  shell/       bottom navigation
test/          unit tests
scripts/       android project setup
```

## Credits

Author: ryzkeos
Published: 2026-11-27

## Version history

- v0.3.1: settings screen, one-line marquee titles, three-line limits, title case labels, full-width button and filter rows, sales tile in PHP label
- v0.3.0: array behavior: one item per seller slot, reserve lock on buy now, cancel order, google sign-in button with not connected toast
- v0.2.1: app name fixed to Peso Collector, forgot and change password, tappable stat tiles, seller listings screen
- v0.2: real local app with sqlite storage, accounts, photos, chat and payment flow, no mock data
- v0.1: ui prototype from the mid fidelity wireframes, mock data, apk build workflow
