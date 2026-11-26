# Peso Collectors

Buy and sell Philippine peso bills and coins.

## About

Peso Collectors is a marketplace app for collectors of Philippine peso bills and coins. Buyers browse a slotted collection, open item details, chat with sellers and avail items. Sellers post items with real photos, track interested buyers per item and confirm payment from chat.

The app is built with Flutter and targets Android. It runs fully on the device: accounts, listings, photos and chats are stored locally, with no server and no mock data. Every account on the same phone shares one marketplace, so you can sign up as a seller, post items, log out, then sign up as a buyer and avail them.

Features:

- sign up and log in with a local account, salted and hashed password, session kept between launches
- role select (buyer or seller), switchable anytime from the profile
- seller: shop dashboard, my collection grid, post, edit, publish drafts, mark sold, delete, buyers per item
- buyer: search and filters, featured and rare items, collection grid by slot, item details with front and back photos, wishlist, buy now, purchases with payment status
- photos from camera or gallery, stored in app storage
- chat per item between buyer and seller, photo messages, unread dots, mark as paid and mark as sold
- payment is manual (gcash or bank transfer arranged in chat), the seller confirms it
- light and dark theme, deep green and gold palette

## Installation

Requirements: Flutter 3.27 or newer, Android SDK, Java 17.

```
git clone https://github.com/ryzkeos/opiala-roque.git
cd opiala-roque/array
flutter create --platforms=android --org com.ryzkeos --project-name peso_collector .
flutter pub get
flutter build apk --release
```

The apk is written to `build/app/outputs/flutter-apk/app-release.apk`.

The github actions workflow `build array apk` runs the same steps on every push to the `array` branch and uploads the apk as the `peso-collector-apk` artifact.

## Usage

- sign up, pick buyer or seller, switch roles anytime from the profile screen
- seller: post an item from the shop or collection tab, open a listing to edit, publish a draft, view buyers or mark it sold
- buyer: open a slot from the collection tab or search on home, then chat with the seller or buy now
- seller chat: after a buyer avails, tap mark as paid when the payment arrives, then mark as sold
- settings (gear icon on profile): system, light or dark theme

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
```

## Credits

Author: ryzkeos
Published: 2026-11-27

## Version history

- v0.2: real local app with sqlite storage, accounts, photos, chat and payment flow, no mock data
- v0.1: ui prototype from the mid fidelity wireframes, mock data, apk build workflow
