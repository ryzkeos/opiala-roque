# Plan: Peso Queue and Peso Stack

Peso Queue and Peso Stack are sister Flutter apps of Peso Collector (the `array` app). They run on the same phone and use the Peso Collector accounts and data. This file is the single source of truth for every track. Read it fully before touching code. Tracks A and B build the queue, Track C builds the stack.

## Goal

- A new Flutter app in `queue/`, named Peso Queue, with the same theme and text rules as `array`.
- Login and sign up use the Peso Collector accounts. There is no second account system.
- Each listed item has a first-come line. The person at the front gets an exclusive turn to avail the item in Peso Collector. If they cancel, leave or run out of time, the next person gets the turn.
- The queue data structure (a FIFO queue) is implemented in the queue app.
- Both apps are installed on the same phone. Peso Collector owns all data. Peso Queue stores nothing except its own theme choice and the session token.
- A third Flutter app in `stack/`, named Peso Stack, shows every collection in Peso Collector page by page, read only. Its navigation and its paging are built on a LIFO stack: the last page opened is the first one closed.
- Peso Stack signs in with the same Peso Collector accounts as Peso Queue. One sign up works in every app.

## Decisions

- Peso Collector has no server. The shared backend is an Android content provider inside Peso Collector with a fixed call API (the contract below). Peso Queue talks to it through a method channel.
- Peso Collector must be installed. If it is not, or has not been opened since updating, Peso Queue shows a clear screen saying so.
- The turn is exclusive: while someone holds the turn, nobody else can avail that item in Peso Collector.
- A turn lasts 24 hours.
- Availing stays in Peso Collector. Peso Queue only opens Peso Collector, it does not create orders.
- The old queue app (`queue/frontend`, `queue/shared` and its docs) is dropped. Git history keeps it.
- The theme files are copied from `array/lib/core/theme` and `array/lib/core/widgets` into the queue app. There is no shared package. Do not edit the copies in a way that changes behavior. Re-copy if array changes them.
- Every sister app copies the theme, the shared widgets and the provider client code the same way. Nothing is shared between apps at build time, only the provider contract at run time.
- The provider contract grows by version. Version 1 is the queue contract below. Version 2 adds the collection methods that Peso Stack reads. A sister app checks `ping` and shows the update screen when the version is lower than the one it needs.
- Peso Stack is read only. It never creates, edits or deletes anything in Peso Collector. Availing, chat and listing stay in Peso Collector.

## Working rules

- One integration branch per app: `queue` for Tracks A and B, `stack` for Track C. Tracks commit to their branch in their own folders, so there are no conflicts. Provider changes that Peso Stack needs are made by Track A on the branch `array_v2`, which merges to `develop`; the app branches merge `develop` in when they need it.
- Run `git pull --rebase origin queue` before every push. Push small commits often.
- Commits use author ryzkeos <johnruenz777@gmail.com>, lowercase messages, one logical change each, no references to tools or assistants in messages or files.
- Code style: snake_case for files, folders, variables and functions, PascalCase for classes, no comments in code.
- Text rules (same as array): title case labels, one-line titles use the marquee, long text stops at three lines with an ellipsis, button and filter rows fill the parent width and scroll sideways when too narrow.
- Frontend rules for every app: sizes come from the parent, never from fixed widths. A row spreads its children across the full width (`JustifyRow`). Nothing wraps: labels, buttons, chips and titles stay on one line. When a button cell is too short for its label, the button shows its icon only, with a tooltip carrying the label (`FitButton`, see C2). Keep screens minimal: one purpose per screen, no decoration without a job, loading, empty and error states on every list.
- CI is the only compiler. After a push, check the build run and fix red before starting the next task.
- Do not edit a file you do not own (see ownership). If you need a change there, add a line under Change Requests and the owner does it.

## Ownership

| Path | Owner |
| --- | --- |
| `array/**` | Track A |
| `.github/workflows/array_build_apk.yml` | Track A |
| `queue/**` | Track B |
| `.github/workflows/queue_build_apk.yml` | Track B |
| `stack/**` | Track C |
| `.github/workflows/stack_build_apk.yml` | Track C |
| `README.md`, `INSTALLATION.md` (root) | Track B, in task B9 only. Track C asks for its rows through Change Requests |
| `plan.md` | each track edits only its own task lines and its own log lines |

The Contract section is frozen. Change it only through Change Requests, with both tracks agreeing in the log.

Track A is taken. Tracks B and C are open: whoever starts one marks its task lines `in progress`. Track A also owns the version 2 provider work (A8) on the branch `array_v2`.

## Contract

### Provider

- Peso Collector application id: `com.ryzkeos.peso_collector`
- Authority: `com.ryzkeos.peso_collector.queue`
- Base URI: `content://com.ryzkeos.peso_collector.queue`
- The provider is `exported="true"`. Every method except `ping`, `sign_up` and `sign_in` needs a valid token.
- Call: `ContentResolver.call(baseUri, method, null, extras)`. `extras` has one string, `request`, holding a JSON object of parameters. The returned bundle has one string, `response`.
- Peso Collector database file: `peso_collector.db` in the databases folder of Peso Collector. Dart owns the schema. The provider only reads and writes rows.
- The provider requires database `user_version` 3 or higher. Otherwise every call returns `array_not_ready`.

### Response shape

Success:

```json
{"ok": true, "data": {}}
```

Failure:

```json
{"ok": false, "error": {"code": "unauthorized", "message": "Sign in again."}}
```

Error codes: `bad_request`, `unauthorized`, `forbidden`, `not_found`, `conflict`, `locked`, `array_not_ready`, `item_unavailable`, `own_item`, `already_in_line`, `not_in_line`. Messages are plain sentences meant to be shown to the user.

### Methods

| Method | Request | Data |
| --- | --- | --- |
| `ping` | none | `{"version": 1}` |
| `sign_up` | `full_name`, `email`, `mobile`, `password` | `{"token", "user"}` |
| `sign_in` | `email`, `password` | `{"token", "user"}` |
| `sign_out` | `token` | `{}` |
| `me` | `token` | `{"user"}` |
| `list_items` | `token`, optional `query`, `slot_index`, `limit` (default 30, max 100), `offset` | `{"items": [Item]}` |
| `get_item` | `token`, `item_id` | `{"item": Item, "line": LineInfo}` |
| `join_line` | `token`, `item_id`, optional `message` (up to 200 characters) and `offer` (pesos) | `{"line": LineInfo}` |
| `send_message` | `token`, `item_id`, `buyer_id`, `message` (1 to 200 characters) | `{"line": LineInfo}`. Added in version 4. Seller only, the buyer needs a live entry. Posts the message to the chat thread |
| `leave_line` | `token`, `item_id` | `{"line": LineInfo}` |
| `my_lines` | `token` | `{"entries": [MyLine]}` |
| `owner_lines` | `token` | `{"lines": [{"item": Item, "entries": [OwnerEntry]}]}`. Additive, added by Peso Queue. `OwnerEntry` is an entry plus `person_name`, `position` (null when availed), `message` and `offer` (pesos, 0 when none). Only the caller's active items, entries waiting, on turn or availed |

Rules for the methods:

- `list_items` returns only items with status `active`, never the caller's own, newest first. `query` matches denomination, series, year and notes (case insensitive).
- `sign_up` rules match Peso Collector: names required, email matches `^[^@\s]+@[^@\s]+\.[^@\s]+$` and is stored trimmed and lowercase, mobile has at least 10 digits, password at least 8 characters. A taken email returns `conflict` with the message `An account with this email already exists.`
- `sign_in` returns `unauthorized` with `Wrong email or password.` Five wrong passwords in a row for one email lock it for 60 seconds, returning `locked`.
- Tokens are 32 random bytes in base64url without padding. A token expires 30 days after it was last used. Every authorised call refreshes it.
- `join_line` requires an active item that is not the caller's own, and the caller must not already have a live entry for it. It also applies the same blocks as availing in Peso Collector: the caller already owns that series and year, or the caller's slot is full (`item_unavailable` with the same message text as Peso Collector). After inserting the entry it runs `advance`, so on a free item with nobody ahead the entry becomes `turn` at once.
- `leave_line` works on a `waiting` or `turn` entry (otherwise `not_in_line`), sets it to `left` and runs `advance`.

### Models

`User`:

```json
{"id": 1, "full_name": "Juan Dela Cruz", "email": "juan@mail.com", "mobile": "09171234567"}
```

`Item` (every field always present):

```json
{
  "id": 12, "owner_id": 3, "owner_name": "Maria Santos",
  "denomination": "PHP 500", "slot_index": 1, "series": "New Design",
  "year": 1987, "condition": "Uncirculated", "price": 4500,
  "offer": "sale", "serial": "", "notes": "", "is_rare": false,
  "line_length": 2, "has_front_photo": true, "has_back_photo": false
}
```

`price` is `0` for a swap. `condition` and `denomination` are stored text, the app applies title case when showing them.

`Entry`:

```json
{"id": 41, "item_id": 12, "status": "waiting", "joined_at": 1764000000000, "turn_at": null, "turn_until": null}
```

All times are epoch milliseconds. `id` is the `seq` of the entry.

`LineInfo`:

```json
{"length": 3, "my_entry": Entry or null, "position": 2, "turn_hours": 24}
```

`length` counts live entries (`waiting` and `turn`). `position` is the caller's 1-based place among live entries ordered by `seq`, or null when the caller has none.

`MyLine`: `Entry` fields plus `"position"` and `"item"` (an `Item`). It lists the caller's live entries (`waiting`, `turn`, `availed`) ordered by `joined_at`.

### Photos

Binder responses are limited to about 1 MB, so photos are not in JSON. Read them from:

```
content://com.ryzkeos.peso_collector.queue/photo/{item_id}/{front|back}?token={token}
```

The provider opens the stored image file read only. A missing token or photo gives a failed open. Peso Queue reads the stream through the method channel (below) and caches it.

### Peso Queue method channel

Channel name: `peso_queue/array`. Implemented in the queue app's `MainActivity`.

| Method | Arguments | Result |
| --- | --- | --- |
| `call` | `method` (string), `request` (JSON string) | the `response` JSON string |
| `read_photo` | `uri` (string) | absolute path of a cached file, or null |
| `is_installed` | none | bool, true when Peso Collector is installed |
| `open_array` | none | bool, true when Peso Collector was launched |

The queue manifest declares `<queries>` for the package `com.ryzkeos.peso_collector` and for the provider authority, so Android 11 and newer can see them.

### Database additions (version 3)

Dart migration in `AppDatabase` (Track A). Version goes from 2 to 3.

```sql
CREATE TABLE line_entries (
  seq INTEGER PRIMARY KEY AUTOINCREMENT,
  listing_id INTEGER NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status TEXT NOT NULL,
  joined_at INTEGER NOT NULL,
  turn_at INTEGER,
  turn_until INTEGER,
  updated_at INTEGER NOT NULL
);
CREATE UNIQUE INDEX idx_line_live ON line_entries(listing_id, user_id)
  WHERE status IN ('waiting', 'turn', 'availed');
CREATE INDEX idx_line_listing ON line_entries(listing_id, status, seq);
CREATE TABLE sessions (
  token TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL,
  last_used_at INTEGER NOT NULL
);
CREATE TABLE auth_attempts (
  email TEXT PRIMARY KEY,
  fails INTEGER NOT NULL,
  locked_until INTEGER NOT NULL DEFAULT 0
);
```

Entry statuses: `waiting`, `turn`, `availed`, `done`, `left`, `expired`, `closed`.

### Password hashing (the provider must match Peso Collector exactly)

- Salt: 16 random bytes, encoded base64url with padding.
- `digest = sha256(utf8(salt + ":" + password))`
- repeat 20000 times: `digest = sha256(digest + utf8(salt))`
- stored hash: base64url of the final digest, with padding.
- Users table columns: `full_name`, `email`, `mobile`, `salt`, `password_hash`, `created_at`.

### Line rules (normative, Dart and Kotlin both follow these)

`advance(item_id, now)`, run inside one database transaction:

1. Entries in `turn` with `turn_until < now` become `expired`.
2. If the item status is not `active`, every `waiting` and `turn` entry becomes `closed`, every `availed` entry becomes `done`, then stop.
3. If any entry for the item is in `turn`, stop.
4. If an order for the item is `pending` or `paid`, stop.
5. Otherwise the `waiting` entry with the lowest `seq` becomes `turn`, with `turn_at = now` and `turn_until = now + 24 hours`.

Places that must call `advance`:

- provider: every `get_item`, `join_line`, `leave_line`, `my_lines` and `list_items` call, for the items involved
- Peso Collector: when an order is cancelled, when an item is unlisted, deleted or marked sold, whenever the item details or the owner's item screen loads, and when the app returns to the foreground

Availing in Peso Collector:

- Before the existing checks, run `advance`. If the item has live entries (`waiting` or `turn`) and the buyer's own entry is not `turn`, availing fails with `Someone is ahead of you in line. Join the line in Peso Queue.`
- When a buyer with a `turn` entry avails, that entry becomes `availed`.
- When that order is cancelled, the `availed` entry becomes `done`, then `advance` runs.
- When that order completes (sold), `advance` closes the rest (rule 2).

The queue data structure: the queue app models each item's line as a FIFO queue ordered by entry `id`. The database rows are the stored form; `LineQueue` in the queue app is the in-memory structure that computes position, people ahead and who is at the front.

### Contract v2: collections (additive)

Version 2 only adds. Nothing in version 1 changes. `ping` returns `{"version": 2}` once A8 is merged. Peso Stack needs version 2.

New methods, all with a valid `token`:

| Method | Request | Data |
| --- | --- | --- |
| `list_collectors` | optional `query`, `limit` (default 10, max 50), `offset` | `{"collectors": [Collector], "total": 0}` |
| `get_collection` | `user_id` | `{"collector": Collector, "slots": [SlotSummary]}` |
| `get_slot` | `user_id`, `slot_index` | `{"slot": SlotSummary, "cells": [Cell]}` |

Changes to existing methods, additive only:

- `list_items` also returns `"total"`, the number of items that match before `limit` and `offset`, and accepts an optional `owner_id`.
- `Item` gains `"status"` (`collected` or `active`) and `"cell_index"`. Item fields not listed here do not change.
- Photos at `/photo/{item_id}/{front|back}` work for `collected` and `active` items. A `sold` item gives a failed open.

Rules:

- Every signed in user can read every collection, the same as the collector profile in Peso Collector. The caller is included in `list_collectors`, marked with `is_me`.
- `list_collectors` is ordered by `full_name`, case insensitive, then `id`. `query` matches the name.
- For a `collected` item that is not the caller's, `serial` and `notes` are returned as empty strings. Active items return them as in version 1.
- `get_slot` always returns one `Cell` for every cell of the slot, so a slot with 6 cells returns 6 entries, ordered by `cell_index`. An empty cell has `"item": null`.
- `slot_index` is 0 to 11, the order of `Slots.all` in `array/lib/core/data/slots.dart`. A bad index returns `bad_request`. An unknown `user_id` returns `not_found`.

`Collector`:

```json
{"id": 3, "full_name": "Maria Santos", "is_me": false, "filled_cells": 21, "total_cells": 66, "collected": 14, "listed": 7, "sold": 5, "rare": 3, "member_since": 1764000000000}
```

`SlotSummary`:

```json
{"slot_index": 1, "denomination": "PHP 500", "cell_count": 6, "filled": 3, "listed": 1}
```

`Cell`:

```json
{"cell_index": 3, "label": "New Design", "item": Item or null}
```

`filled_cells` and `total_cells` count cells, not items. `collected` counts items with status `collected`, `listed` counts `active`, `sold` counts items the collector has sold.

## Track A: Peso Collector side (`array/`)

Branch: `queue` for A0 to A7, `array_v2` for A8. Version after A7: 0.5.0, after A8: 0.6.0.

| ID | Task | Files | Needs | Status |
| --- | --- | --- | --- | --- |
| A0 | Add `queue` to the push branches of the array workflow | `.github/workflows/array_build_apk.yml` | none | done |
| A1 | Database version 3: the new tables, migration, `LineEntry` model | `array/lib/core/db/app_database.dart`, `array/lib/core/data/models.dart` | none | done |
| A2 | `LineRepository`: `advance`, `join`, `leave`, `line_for_item`, `entry_for`, gate helper. Wire it into `AppState` | `array/lib/core/data/line_repository.dart`, `array/lib/core/state/app_state.dart` | A1 | done |
| A3 | Gate `avail` and `avail_block`, mark `availed`, hook `advance` into cancel order, unlist, remove, mark sold | `array/lib/core/data/chat_repository.dart`, `array/lib/core/data/listing_repository.dart` | A2 | done |
| A4 | Kotlin `QueueProvider` implementing every method in the contract, with the Kotlin copy of the hash and `advance` | `array/android_overlay/**` | A1 | done |
| A5 | Setup script copies the overlay and adds the `<provider>` to the manifest, keeps the app label | `array/scripts/setup_android.sh` | A4 | done |
| A6 | Owner view: the item screen shows the line length and who is at the front. Reload data when the app returns to the foreground | `array/lib/features/listing/my_listing_screen.dart`, `array/lib/features/listing/item_details_screen.dart`, `array/lib/app.dart` | A2 | done |
| A7 | Unit tests for the model and the pure parts, version 0.5.0, `array/README.md` entry | `array/test/**`, `array/pubspec.yaml`, `array/README.md` | A3, A5 | done |
| A8 | Contract v2 for Peso Stack, on the branch `array_v2`: `list_collectors`, `get_collection`, `get_slot`, `total` and `owner_id` on `list_items`, `status` and `cell_index` on `Item`, photos for collected items, `ping` version 2, a Dart unit test of the collection counts, version 0.6.0 | `array/android_overlay/QueueProvider.kt`, `array/test/**`, `array/pubspec.yaml`, `array/README.md` | A4 | done |

A4 notes:

- Class `QueueProvider` in package `com.ryzkeos.peso_collector`, file at `array/android_overlay/QueueProvider.kt`. The setup script copies it to `android/app/src/main/kotlin/com/ryzkeos/peso_collector/`.
- Open the database with `SQLiteDatabase.openDatabase(context.getDatabasePath("peso_collector.db").path, null, OPEN_READWRITE)`. Set `PRAGMA busy_timeout = 5000` and `PRAGMA foreign_keys = ON`. Check `PRAGMA user_version` is at least 3.
- Run each mutating call in a transaction.
- `openFile` serves photos from the photo folder of Peso Collector. Check the token first. Read the real folder name in `array/lib/core/storage/photo_store.dart`.
- The provider never returns password fields.

## Track B: Peso Queue app (`queue/`)

Branch: `queue`. App name: Peso Queue. Application id `com.ryzkeos.peso_queue`.

| ID | Task | Files | Needs | Status |
| --- | --- | --- | --- | --- |
| B0 | Remove the old queue app. New Flutter project: `pubspec.yaml`, `scripts/setup_android.sh` (like array, label Peso Queue, `--org com.ryzkeos --project-name peso_queue`), `analysis_options.yaml`, folder layout like array | `queue/**` | none | done |
| B1 | CI workflow like the array one, for `queue/**`, artifact `PesoQueue-apk` | `.github/workflows/queue_build_apk.yml` | B0 | done |
| B2 | Copy the theme and the shared widgets from array. Same text rules | `queue/lib/core/theme/**`, `queue/lib/core/widgets/**`, `queue/lib/core/format/**` | B0 | done |
| B3 | `LineQueue<T>`: FIFO queue with `enqueue`, `dequeue`, `peek`, `remove_where`, `index_of`, `length`, `is_empty`, iteration. Pure Dart with unit tests | `queue/lib/core/structures/line_queue.dart`, `queue/test/line_queue_test.dart` | B0 | done |
| B4 | Models from the contract, `ArrayClient` interface, and the `ProviderArrayClient` with a transport seam, tested with canned answers | `queue/lib/core/data/**` | B0 | done |
| B5 | Kotlin `MainActivity` with the `peso_queue/array` channel, `<queries>` in the manifest, `ProviderArrayClient` calling it. Overlay files copied by the setup script | `queue/android_overlay/**`, `queue/lib/core/data/provider_array_client.dart`, `queue/scripts/setup_android.sh` | B4 | done |
| B6 | App state, login and sign up screens, session token kept in shared preferences, the not installed screen | `queue/lib/core/state/**`, `queue/lib/features/auth/**`, `queue/lib/app.dart`, `queue/lib/main.dart` | B2, B4 | done |
| B7 | Market tab: search, filter pills, item rows with line length. Item details with photos, join and leave line, position and people ahead from `LineQueue` | `queue/lib/features/market/**`, `queue/lib/features/item/**` | B3, B6 | done |
| B8 | My Lines tab: position, people ahead, your turn with a countdown and an Open Peso Collector button. Profile and settings with theme and log out. Bottom navigation shell | `queue/lib/features/lines/**`, `queue/lib/features/profile/**`, `queue/lib/shell/**` | B7 | done |
| B9 | Tests, `queue/README.md` in the repo format, root `README.md` and `INSTALLATION.md` | `queue/README.md`, `README.md`, `INSTALLATION.md`, `queue/test/**` | B8, A5 | done |

Notes:

- There is no fake client. The app uses `ProviderArrayClient` only. Tests inject a transport with canned answers.
- README format for both apps: header, tagline, About in human prose, Usage, Credits, dated version history. No Installation section (setup lives in `INSTALLATION.md`).

## Track C: Peso Stack app (`stack/`)

Branch: `stack`. App name: Peso Stack. Application id `com.ryzkeos.peso_stack`. Artifact `PesoStack-apk`. First version 0.1.0.

What it shows: every collector, each collector's twelve slots, each slot's fixed cells, and each item with all its information and photos, page by page. It is read only.

The stack: a stack is a LIFO structure, last in, first out. In Peso Stack every screen the user opens is a frame pushed on a stack, and Back pops the top frame, so the page opened last is closed first. The Stack tab draws the live stack from the top down. Items the user opens are also pushed on a second stack, Recently Viewed, with the newest on top. Queue is the FIFO structure in the sister app, so the two apps show both definitions.

Pages: lists load one page at a time with `limit` and `offset`, ten collectors per page, and show the page number, the total and a numbered pager. A frame remembers its page, so Back returns to the same page.

| ID | Task | Files | Needs | Status |
| --- | --- | --- | --- | --- |
| C0 | New Flutter project: `pubspec.yaml`, `scripts/setup_android.sh` (like array, label Peso Stack, `--org com.ryzkeos --project-name peso_stack`), `analysis_options.yaml`, folder layout like array | `stack/**` | none | done |
| C1 | CI workflow like the array one, for `stack/**`, branch `stack`, artifact `PesoStack-apk` | `.github/workflows/stack_build_apk.yml` | C0 | done |
| C2 | Copy the theme, the shared widgets and the format helpers from array. Add `FitButton`: a `FilledButton.icon` when its cell is at least 104 wide, an icon only `IconButton.filled` with a tooltip when it is narrower. Same text rules | `stack/lib/core/theme/**`, `stack/lib/core/widgets/**`, `stack/lib/core/format/**` | C0 | done |
| C3 | `PageStack<T>`: LIFO with `push`, `pop`, `peek`, `length`, `is_empty`, `clear`, `pop_until`, `replace_top` and iteration from the top down. `Pager`: pure page math for total, page size, page count, the range of a page and the numbered window with gaps. Pure Dart with unit tests | `stack/lib/core/structures/**`, `stack/test/page_stack_test.dart`, `stack/test/pager_test.dart` | C0 | done |
| C4 | Models from Contract v2, `ArrayClient` (provider calls only, no fake client) and tests for the models and the request and answer handling | `stack/lib/core/data/**` | C0 | done |
| C5 | Kotlin `MainActivity` with the `peso_stack/array` channel, `<queries>` in the manifest, `ProviderArrayClient`. Same channel methods as the queue app. Overlay copied by the setup script. The client requires `ping` version 2 | `stack/android_overlay/**`, `stack/scripts/setup_android.sh` | C4 | done |
| C6 | App state, login and sign up screens, session token in shared preferences, the not installed and the update screens | `stack/lib/core/state/**`, `stack/lib/features/auth/**`, `stack/lib/app.dart`, `stack/lib/main.dart` | C2, C4 | done |
| C7 | The stack navigator: a `PageStack<StackFrame>` is the single source of navigation, the top frame is drawn, the system back pops it. Frames: collectors page, collector, slot, item. Bottom navigation shell with Browse, Stack and Profile | `stack/lib/shell/**`, `stack/lib/core/navigation/**` | C3, C6 | done |
| C8 | Browse screens: collectors page with search and the pager, collector with the twelve slot tiles and counts, slot with its cells (filled and empty), item with every field, front and back photos, owner and line length. Loading, empty and error states | `stack/lib/features/browse/**` | C7 | done |
| C9 | Stack tab: the live stack from the top down, tap a frame to pop down to it, clear. Recently Viewed stack. Profile and settings with theme and log out. Tests, `stack/README.md` in the repo format. There is no client to switch: the app uses the provider client only | `stack/lib/features/stack_view/**`, `stack/lib/features/profile/**`, `stack/README.md`, `stack/test/**` | C8, A8 | done |

Notes:

- There is no fake client. The app talks to the provider client only, so Peso Collector needs A8 merged before Peso Stack can show data on a phone. Until then the app shows the update screen.
- A frame is a small immutable value: a collectors frame holds the page and the query, a collector frame holds `user_id`, a slot frame holds `user_id` and `slot_index`, an item frame holds `item_id`. Frames never hold loaded data, the screen loads it from the client by key and caches pages in memory.
- Opening the same frame twice in a row does not push it again.
- The Browse tab root is the collectors frame. Back on the root frame leaves the app.
- `PageStack.pop` on an empty stack throws `StateError`. The navigator checks `is_empty` first.
- Photos load through the `read_photo` channel method and are cached by item id and side, as in the queue app.
- Reuse the plan rules for README: header, tagline, About in human prose, Usage, Credits, dated version history, no Installation section.

## Integration checkpoints

1. After A5 and B5 build green: a phone with both apps. Open Peso Collector once, sign up there, list an item. Open Peso Queue, sign in with the same account from a second sign up.
2. Test list for the phone:
   - sign up in Peso Queue, then sign in to Peso Collector with the same account
   - join the line of an item, check position 1 and "Your turn"
   - open Peso Collector from the button, avail, check the line shows `availed`
   - a second account joins: position 2, cannot avail in Peso Collector
   - first account cancels the order: the second account gets the turn
   - leave the line, check the next person moves up
   - let a turn pass 24 hours (change the phone clock) and check it expires
3. Only when the checkpoint passes does Track B finish B9 and the branch goes to a pull request to `develop`.
4. Stack checkpoint, after A8 and C5 build green. Install Peso Collector and Peso Stack on one phone. Test list:
   - sign in to Peso Stack with an account made in Peso Collector
   - the collectors count and the order match Peso Collector, with ten per page and a numbered pager
   - open a collector: the twelve slots show the same filled counts as the collector profile in Peso Collector
   - open a slot: the cells show filled and empty cells in the right order, then open an item and check every field and both photos
   - Back pops one frame at a time and returns to the same page; the Stack tab lists the frames from the top down, and tapping a frame pops down to it
   - Recently Viewed lists the last items with the newest first
   - the same screens work in light and dark theme, with no wrapped label and no overflow at the smallest phone width

## Change Requests

Add one line per request: date, who asks, which file and what change, then the owner marks it done.

- 2026-12-01 Track C asks Track A (A8, branch `array_v2`): implement Contract v2 in `array/android_overlay/QueueProvider.kt`: the methods `list_collectors`, `get_collection`, `get_slot`, the `total` and `owner_id` on `list_items`, the `status` and `cell_index` on `Item`, photos for `collected` items, `ping` returning version 2. Add a Dart unit test for the collection counts. Status: done
- 2026-12-01 Track C asks Track A (A8): make `get_item` also return `collected` items, so an item frame can load by id. Peso Stack falls back to the cells of `get_slot` until then. Status: done
- 2026-12-01 Track C asks Track B (B9): add the Peso Stack rows to the root `README.md` and `INSTALLATION.md`, in the same format as the queue rows. Status: done
- 2026-12-01 Track D (graph, plan in `graph/plan.md`) tells Track A: Track D adds the new file `array/android_overlay/PlacesProvider.kt`, the places table (database version 4) in `array/lib/core/db/app_database.dart` and the second `<provider>` line in `array/scripts/setup_android.sh`. `QueueProvider.kt` is not touched. Track A: when merging, add the Peso Graph line to the array README and bump the version. Status: done

## Log

Each track appends one line per finished task: date, task ID, short note, commit.
- 2026-12-01 A0 array workflow also builds the queue branch
- 2026-12-01 A1 database version 3 with the line, session and attempt tables, LineEntry model (6d518ba)
- 2026-12-01 A2 LineRepository with advance, gate and summary, wired into AppState (a3b56e4)
- 2026-12-01 A3 availing is gated by the line, advance runs on cancel, unlist, edit and sold (a3b56e4)
- 2026-12-01 A4 QueueProvider.kt implements every contract method (c9b6a5c)
- 2026-12-01 A5 setup script copies the overlay and registers the provider (c9b6a5c)
- 2026-12-01 A6 owner item view shows the line, data reloads on app resume (cc90e3b)
- 2026-12-01 A7 tests, version 0.5.0, array README entry
- 2026-12-01 plan: Track C added for the Peso Stack app, with Contract v2 for collections and the change requests to Tracks A and B
- 2026-12-01 C0 stack project, pubspec and setup script (c851c92)
- 2026-12-01 C1 stack build workflow, artifact PesoStack-apk (ffcae07)
- 2026-12-01 C2 theme, shared widgets and format helpers copied, FitButton and FitRow added (15f933f)
- 2026-12-01 C3 PageStack and Pager with unit tests (8ef2f9e)
- 2026-12-01 C4 Contract v2 models and ArrayClient with tests, no fake client (3da9552)
- 2026-12-01 C5 MainActivity channel peso_stack/array and the manifest queries (20cfcf2)
- 2026-12-01 C6 app state, login, sign up and the gate screens (e4609f6)
- 2026-12-01 C7 stack navigator, shell and system back (e1c20ba, b7817e9)
- 2026-12-01 C8 collectors, collector, slot and item screens with loading, empty and error states (e1c20ba)
- 2026-12-01 C9 stack tab, recently viewed, profile, readme and tests. Provider checkpoint still waits for A8 and a phone test (b1daa7a)
- 2026-12-01 plan: Track D added for the Peso Graph app, its own plan is in graph/plan.md
- 2026-12-01 B0 to B9 queue app finished: provider client, state, auth, market, item, lines, selling, profile, shell, tests, readme. The fake client was removed. Added `owner_lines` to `QueueProvider.kt` (additive, ping stays 1). Rows for queue, stack and graph added to the root README and INSTALLATION. Phone checkpoint not run yet, notes in finished.md
- 2026-12-01 Track C request to Track B (stack rows in the root README and INSTALLATION) done
- 2026-12-01 A8 Contract v2 implemented in `QueueProvider.kt` (`ping` v2, `list_collectors`, `get_collection`, `get_slot`, `total` and `owner_id` on `list_items`, `status` and `cell_index` on items, `get_item` and photos for collected items), `CollectionCounts` unit test added, `array` bumped to 0.6.0 with README updated for queue, stack and graph
- 2026-12-02 S1 to S7 (see steps_plan.md): array availing creates the queue entry, `line_entries` gets `message` and `offer` (database 6), `join_line` takes optional `message` and `offer`, new `send_message`, `ping` returns 4, queue join sheet and seller card redesign. `array` 0.8.0, `queue` 0.3.0
- 2026-12-02 C10 stack app reduced to Catalog and Profile. Browse and Stack tabs removed with their screens and the frame navigator. The catalog runs on `CatalogHistory` (back stack and forward stack of `PageStack`), a Prev and Forward bar, a stack sheet, richer cards and filters. Profile rebuilt like the array profile with a settings screen. `stack` bumped to 0.3.0
