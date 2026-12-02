# Plan: Peso Graph (Track D)

Peso Graph is a sister Flutter app of Peso Collector (the `array` app). It shows buyers and sellers on a real OpenStreetMap map and finds the nearest road path from a buyer to a seller. It runs on the same phone and uses the Peso Collector accounts and items. The root `plan.md` covers Peso Queue and Peso Stack and stays the source of truth for the shared rules. This file covers only Peso Graph.

## Goal

- A Flutter app in `graph/`, named Peso Graph, application id `com.ryzkeos.peso_graph`, artifact `PesoGraph-apk`, first version 0.1.0.
- Login and sign up use the Peso Collector accounts through the provider. There is no second account system.
- Sellers set a meeting point (a place on the map). Buyers see every seller meeting point that has items for sale, next to their own position.
- The buyer finds the nearest seller by road. The app builds a road graph from OpenStreetMap, runs Dijkstra on it and draws the shortest path with distance and an estimated time.
- The graph data structure is implemented in the app: `RoadGraph` (adjacency list), `MinHeap` and `ShortestPaths` (Dijkstra). Queue is FIFO in the queue app, stack is LIFO in the stack app, graph is shortest path in this app.
- No fake client and no mock data. The app talks to the real provider from the first screen. Pure logic is covered by unit tests.

## Decisions

- Peso Collector has no server. Peso Graph uses two providers of Peso Collector:
  - `com.ryzkeos.peso_collector.queue` (contract v1 of the root plan) for `sign_up`, `sign_in`, `sign_out` and `me`. Nothing else from it.
  - `com.ryzkeos.peso_collector.places` (contract G1 below) for meeting points and the items of a seller. It reads the same `sessions` table, so a token from the first provider works in the second one.
- A second provider keeps this track out of `QueueProvider.kt`, which Track A edits for contract v2. Nothing in the root contract changes.
- Locations are chosen by the user. A seller opens Profile, Meeting Point, and picks a spot on the map or uses the phone location. A buyer uses the phone location, or a long press on the map when location is off.
- A meeting point is visible to every signed in user, but only while its owner has at least one item for sale. It can be cleared at any time.
- Map tiles come from `tile.openstreetmap.org` with the attribution required by OpenStreetMap. Roads come from the Overpass API (`overpass-api.de`, with `overpass.kumi.systems` as the fallback). Both need internet. Nothing from the network is stored on disk.
- Routing works inside a corridor around the straight line from the buyer to each candidate seller, so the download stays small. If no path is found inside the corridor, the corridor is widened once. The result says so when there is still no path.
- Only the three nearest sellers by straight line are routed for "Nearest". Tapping a seller routes to that seller only.
- The theme files are copied from `array`, as in every sister app. Re-copy if array changes them. Do not edit the copies in a way that changes behavior.
- Photos are not used in this app.

## Working rules

- Branch: `graph`, based on `develop`. Pull and merge `develop` before every push. Open a pull request to `develop`, do not merge it yourself.
- Commits use author ryzkeos <johnruenz777@gmail.com>, lowercase messages, one logical change each, no references to tools or assistants in messages or files.
- Code style: snake_case for files, folders, variables and functions, PascalCase for classes, no comments in code.
- Frontend rules (same as the root plan): sizes come from the parent, never from fixed widths. A row spreads its children across the full width (`JustifyRow`). Nothing wraps: labels, buttons, chips and titles stay on one line. When a button cell is too short for its label, the button shows its icon only, with a tooltip carrying the label (`FitButton`, shows the icon only under 104 wide). Title case labels, one-line titles use the marquee, long text stops at three lines with an ellipsis. Every list has loading, empty and error states. One purpose per screen.
- CI is the only compiler. After a push, check the build runs and fix red before starting the next task.

## Ownership

| Path | Owner |
| --- | --- |
| `graph/**` | Track D |
| `.github/workflows/graph_build_apk.yml` | Track D |
| `array/android_overlay/PlacesProvider.kt` | Track D (new file) |
| `array/lib/core/db/app_database.dart` | Track A, Track D adds only the places table (version 4) |
| `array/scripts/setup_android.sh` | Track A, Track D adds only the second `<provider>` entry |

Track D does not edit `QueueProvider.kt`, the array screens, the array version or the array README. Track A adds the Peso Graph entry to the array README and version when it merges (change request in the root plan).

## Contract G1: places provider

- Authority: `com.ryzkeos.peso_collector.places`. Base URI: `content://com.ryzkeos.peso_collector.places`.
- Exported. Every method except `ping` needs a valid `token`.
- Call shape, response shape, error codes, tokens and the database file are the same as the root contract. A token refreshes on every call.
- The provider requires database `user_version` 4 or higher, otherwise every call returns `array_not_ready`. `ping` opens the database, so a successful `ping` means the provider is ready.
- A missing authority (an old Peso Collector) is reported by the app as "Update Peso Collector".

| Method | Request | Data |
| --- | --- | --- |
| `ping` | none | `{"version": 1}` |
| `my_place` | `token` | `{"place": MyPlace or null}` |
| `set_place` | `token`, `lat`, `lng`, optional `label` | `{"place": MyPlace}` |
| `clear_place` | `token` | `{}` |
| `list_places` | `token`, optional `limit` (default 50, max 100) | `{"places": [Place]}` |
| `seller_place` | `token`, `owner_id` | `{"place": Place}` |
| `place_items` | `token`, `owner_id`, optional `limit` (default 20, max 50) | `{"items": [PlaceItem]}` |

Rules:

- `lat` is a number from -90 to 90 and `lng` from -180 to 180, otherwise `bad_request`. `label` is trimmed and cut to 60 characters, empty is allowed.
- `set_place` replaces the caller's place. `clear_place` deletes it and works when there is none.
- `list_places` returns the places of other users (never the caller's) whose owner has at least one item with status `active`, newest update first.
- `seller_place` returns the place of one user by `owner_id` with the count of `active` items, and `not_found` when that user has no place.
- `place_items` returns the `active` items of `owner_id`, newest first, and `not_found` when that user does not exist.

`MyPlace`:

```json
{"lat": 14.7011, "lng": 120.983, "label": "SM Valenzuela entrance", "updated_at": 1764000000000}
```

`Place`:

```json
{"owner_id": 3, "owner_name": "Maria Santos", "lat": 14.7011, "lng": 120.983, "label": "SM Valenzuela entrance", "item_count": 4, "updated_at": 1764000000000}
```

`PlaceItem`:

```json
{"id": 12, "denomination": "PHP 500", "series": "New Design", "year": 1987, "condition": "Uncirculated", "price": 4500, "offer": "sale", "is_rare": false, "line_length": 2}
```

`price` is `0` for a swap.

### Database addition (version 4)

Dart migration in `AppDatabase`. Version goes from 3 to 4.

```sql
CREATE TABLE places (
  user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  lat REAL NOT NULL,
  lng REAL NOT NULL,
  label TEXT NOT NULL DEFAULT '',
  updated_at INTEGER NOT NULL
);
```

### Peso Graph method channel

Channel name: `peso_graph/array`, implemented in the `MainActivity` of the app.

| Method | Arguments | Result |
| --- | --- | --- |
| `call` | `authority`, `method`, `request` (JSON string) | the `response` JSON string. An error response with code `array_not_ready` when the provider cannot be reached, or `array_outdated` when the authority is unknown (an old Peso Collector) |
| `is_installed` | none | bool, true when Peso Collector is installed |
| `open_array` | none | bool, true when Peso Collector was launched |

The manifest declares `<queries>` for the package and both authorities, and the permissions `INTERNET`, `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`.

## Routing rules

- Road data: Overpass query for ways with `highway` in motorway, trunk, primary, secondary, tertiary, unclassified, residential, living_street, road and their `_link` types, without `access`, `motor_vehicle` private or no. Output `geom` so each way carries its node ids and coordinates.
- Graph: one node per OpenStreetMap node id. One edge per consecutive node pair of a way, weight in meters from the haversine distance. `oneway` yes, true, 1 and roundabouts go forward only, `oneway=-1` goes backward only, everything else goes both ways.
- Snapping: the buyer and each seller attach to the nearest graph node. The straight distance to that node is added to the path length.
- Search: Dijkstra from the buyer node over a binary min heap. It stops when every target node is settled. The nearest seller is the target with the smallest road distance.
- Corridor: for a target at straight distance `d`, the radius is `0.4 * d` between 1000 and 4000 meters. The query is a union of one `around` per target. One retry with double the radius when no target is reachable.
- Local graph: `assets/roads/local_roads.json` is parsed once and tried first. Buyer and sellers must snap within 800 meters of a node, otherwise the online corridor query runs.
- Estimate: distance divided by 25 km/h, shown as "Est." and rounded up to the minute.

## Track D tasks

| ID | Task | Files | Needs | Status |
| --- | --- | --- | --- | --- |
| D0 | Plan, ownership and the change request | `graph/plan.md`, `plan.md` | none | done |
| D1 | Array side: database version 4 with the places table, `PlacesProvider.kt` with every G1 method, the second provider in the setup script | `array/lib/core/db/app_database.dart`, `array/android_overlay/PlacesProvider.kt`, `array/scripts/setup_android.sh` | D0 | done |
| D2 | Project: `pubspec.yaml`, `analysis_options.yaml`, `scripts/setup_android.sh` (label Peso Graph, permissions, queries, overlay), `MainActivity.kt` with the channel, CI workflow | `graph/pubspec.yaml`, `graph/scripts/**`, `graph/android_overlay/**`, `.github/workflows/graph_build_apk.yml` | D0 | done |
| D3 | Theme, shared widgets and format helpers copied from array, plus `FitButton` | `graph/lib/core/theme/**`, `graph/lib/core/widgets/**`, `graph/lib/core/format/**` | D2 | done |
| D4 | Graph structures with unit tests: `MinHeap`, `RoadGraph`, `ShortestPaths` | `graph/lib/core/structures/**`, `graph/test/**` | D2 | done |
| D5 | Routing: Overpass client, parser, route planner with corridor, snapping, nearest target. Unit tests for the parser and the planner math | `graph/lib/core/routing/**`, `graph/lib/core/geo/**`, `graph/test/**` | D4 | done |
| D6 | Provider client, models, app state, location service, login, sign up, not installed and update screens | `graph/lib/core/data/**`, `graph/lib/core/state/**`, `graph/lib/core/location/**`, `graph/lib/features/auth/**`, `graph/lib/app.dart`, `graph/lib/main.dart` | D3, D1 | done |
| D7 | Map tab: tiles, markers, nearest and per seller routes, route card, seller sheet | `graph/lib/features/map/**`, `graph/lib/shell/**` | D5, D6 | done |
| D8 | Sellers tab, Profile tab with the meeting point picker, theme and log out | `graph/lib/features/sellers/**`, `graph/lib/features/profile/**` | D7 | done |
| D9 | README in the repo format, tests, pull request to `develop` | `graph/README.md`, `graph/test/**` | D8 | done |

## Integration checkpoint

Needs Peso Collector with D1 merged and opened once, and Peso Graph, on one phone with internet.

- sign up in Peso Graph, then sign in to Peso Collector with the same account
- account A: list an item in Peso Collector, then in Peso Graph set a meeting point
- account B: sign in to Peso Graph, allow location, see A on the map with the item count
- tap A: the sheet shows the items and the distance, Find Path draws the road path with distance and time
- "Nearest" with two sellers picks the one with the shorter road distance
- clear the meeting point of A: A disappears for B after a refresh
- turn location off: the map still works with a long press start point
- light and dark theme, no wrapped label and no overflow at the smallest phone width

## Log

- 2026-12-01 D0 plan written, places provider chosen so Track A files stay untouched
- 2026-12-01 D1 database version 4 with places, PlacesProvider.kt and the second provider in the setup script (278b2a2)
- 2026-12-01 D2 to D8 app project, structures, routing, provider client, auth, map, sellers and profile screens
- 2026-12-01 D9 unit tests and README, pull request next
- 2026-12-02 D10 local road graph asset with road ranking of every seller, home tab, profile page aligned with array, settings screen
- 2026-12-02 D11 route options: penalty method on the local graph, up to three distinct roads, shortest selected first
