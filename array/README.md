# Peso Collectors

Buy and sell Philippine peso bills and coins.

## About

Peso Collectors is a marketplace app for collectors of Philippine peso bills and coins. Buyers browse a slotted collection, open item details, chat with sellers and avail items. Sellers post money items with photos and details, track buyers per item and confirm payment from chat.

The app is built with Flutter and targets Android. Version 0.1 is a working ui prototype driven by local mock data, based on the mid fidelity wireframes.

Screens:

- login, sign up, role select (buyer or seller)
- buyer: home, collection grid, slot listings, item details, chats, profile and purchases
- seller: my shop, my collection, slot items, post item, my listing, item buyers, chats with payment actions, profile
- light and dark themes, deep green and gold palette, denomination colors per slot

## Installation

Requirements: Flutter 3.27 or newer, Android SDK, Java 17.

```
git clone https://github.com/ryzkeos/peso-collector.git
cd peso-collector
flutter create --platforms=android --org com.ryzkeos --project-name peso_collector .
flutter pub get
flutter build apk --release
```

The apk is written to `build/app/outputs/flutter-apk/app-release.apk`.

The github actions workflow `build apk` runs the same steps on every push to `main` and `develop` and uploads the apk as the `peso-collector-apk` artifact.

## Usage

- sign up or log in, then pick buyer or seller
- switch roles anytime from the profile screen
- buyer: search and filter on home, open a slot from the collection tab, then chat or buy now
- seller: post an item from the shop or collection tab, open a listing to edit the price, mark it sold or view buyers

## Structure

```
lib/
  core/      theme, data models, mock data, state, shared widgets
  features/  auth, home, collection, listing, chat, profile, shop
  shell/     bottom navigation
```

## Credits

Author: ryzkeos
Published: 2026-11-26

## Version history

- v0.1: ui prototype from the mid fidelity wireframes, mock data, apk build workflow
