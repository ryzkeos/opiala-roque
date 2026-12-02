# Peso Graph

Find the nearest road path to a peso collector.

## About

Peso Graph is a sister app of Peso Collector. It shows sellers and buyers on a real OpenStreetMap map and finds the shortest road path from the buyer to the nearest seller. Sellers pick a meeting point on the map. Buyers see every meeting point that has items for sale, tap a seller to read what is for sale, and get the path with distance and an estimated time.

The app uses the accounts and items of Peso Collector on the same phone. It has no server and no mock data: it talks to Peso Collector through two local content providers, and loads map tiles and roads from OpenStreetMap.

The graph data structure is part of the app. Roads from OpenStreetMap become a `RoadGraph`, one node per junction and one directed edge per road segment, with one way streets respected. A binary `MinHeap` drives Dijkstra's algorithm in `ShortestPaths`, which settles the nearest seller by road distance, not by straight line.

Features:

- home tab with the nearest seller by road, a Find Path button, the three closest sellers and sellers, items and nearest distance cards
- local road graph bundled in the app (`assets/roads/local_roads.json`): every seller is ranked by road distance in one Dijkstra run, offline and instant, with the online Overpass roads as the fallback outside the local map
- up to three road options per seller from the local graph, the shortest chosen first, the others one tap away
- sellers tab and profile show road distance and estimated time per seller
- login and sign up with the Peso Collector account, the same email and password work in both apps
- map with OpenStreetMap tiles, sellers shown as gold markers with their item count, and your start point
- start point from the phone location, or by a long press on the map when location is off
- tap a seller to see their meeting point and items, with price or swap
- nearest seller by road: the three closest sellers by air are routed and the shortest road path wins, drawn on the map with distance, estimated time and the main roads
- find the path to one chosen seller from its sheet
- sellers tab sorted by distance
- profile tab with your own meeting point (pick on the map, use the phone location, name it, clear it), theme and log out
- the road download is limited to a corridor around each path, and is widened once when no path is found
- text rules: labels are title case, titles stay on one line and slide when too long, nothing wraps, button rows split the parent width evenly and a button shows only its icon when its cell is too narrow
- light and dark theme, deep green and gold palette like Peso Collector

The code sits in `lib/core` for the structures, routing, data, state and theme, in `lib/features` for the auth, map, sellers and profile screens, and in `lib/shell` for the bottom navigation. The unit tests are in `test`, the Android setup script is in `scripts` and the Kotlin channel is in `android_overlay`. The plan, the places contract and the task split are in `plan.md`.

## Local Roads

The local road graph comes from one Overpass query, saved in `scripts/local_roads_query.txt` and covering Valenzuela City with a margin. Run it from the repository root, then rebuild the app:

```
curl -o graph/assets/roads/local_roads.json --data-urlencode data@graph/scripts/local_roads_query.txt https://overpass-api.de/api/interpreter
```

The file has the same format as the online road download, so the same parser reads both. An empty file turns the local map off and the app uses the online roads.

## Installation

Needs Peso Collector 0.5.0 or newer from the same repository, opened once, on the same phone. Peso Graph needs internet for the map and the roads.

- download the Peso Graph APK from the latest `build graph apk` run in GitHub Actions and install it
- open Peso Collector once so it can update its data
- open Peso Graph, sign up or log in, allow location

To build it yourself: install Flutter 3.27, run `bash scripts/setup_android.sh` inside `graph`, then `flutter pub get` and `flutter build apk --release`.

## Usage

- Map: tap a seller marker for details and Find Path, or Nearest to route to the closest seller by road. Long press to move your start point. Locate reads the phone location again, Refresh reloads the sellers. When location is off or not allowed, tap the status card to open the phone settings.
- Sellers: every seller with a meeting point and an item for sale, nearest first.
- Profile, Meeting Point: tap the map to place the pin, name it, then Save. Locate puts the pin at the phone location. Clear removes you from the map.

## Credits

- Author: ryzkeos
- Published: December 1, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, flutter_map
- Map data from OpenStreetMap contributors, roads through the Overpass API

## Version history

### v0.3.2 (2026-12-02)

- Home shows a Nearest distance card instead of the Road Data card.
- Location problems have short labels, and tapping the card opens the phone location or app settings. The app locates again when you return.
- Removed the OpenStreetMap labels from the map screens and settings.

### v0.3.1 (2026-12-02)

- Added up to three road options on the route card, with the shortest path selected first.

### v0.3.0 (2026-12-02)

- Added the home tab, the local road graph with road ranking of sellers, and a profile page that follows the Peso Collector profile with a settings screen.
- Added the Valenzuela road data and a new launcher icon, a gold path on deep green.

### v0.2.2 (2026-12-02)

- The profile photo refreshes when the app resumes.

### v0.2.1 (2026-12-02)

- Centered profile header matching Peso Collector, with the photo avatar, edit badge and photo upload wired into Peso Collector.

### v0.2.0 (2026-12-02)

- restyled the map, the seller list and the profile in the Peso Collector look, with one status line above the map actions and the distance as the key figure of a seller row.
- replaced the default map attribution box with a quiet corner label on both map screens.
- title case labels and one sentence helper text across the three tabs.

### v0.1.0 (2026-12-01)

- first version: shared login, seller meeting points, OpenStreetMap map, road graph with Dijkstra, nearest seller by road
