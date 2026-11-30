# Plan: Peso Queue

Peso Queue is a second Flutter app that lets buyers line up for items in Peso Collector (the `array` app) on the same phone. It uses the Peso Collector accounts and items. This file is the single source of truth for both tracks. Read it fully before touching code.

## Goal

- A new Flutter app in `queue/`, named Peso Queue, with the same theme and text rules as `array`.
- Login and sign up use the Peso Collector accounts. There is no second account system.
- Each listed item has a first-come line. The person at the front gets an exclusive turn to avail the item in Peso Collector. If they cancel, leave or run out of time, the next person gets the turn.
- The queue data structure (a FIFO queue) is implemented in the queue app.
- Both apps are installed on the same phone. Peso Collector owns all data. Peso Queue stores nothing except its own theme choice and the session token.

## Decisions

- Peso Collector has no server. The shared backend is an Android content provider inside Peso Collector with a fixed call API (the contract below). Peso Queue talks to it through a method channel.
- Peso Collector must be installed. If it is not, or has not been opened since updating, Peso Queue shows a clear screen saying so.
- The turn is exclusive: while someone holds the turn, nobody else can avail that item in Peso Collector.
- A turn lasts 24 hours.
- Availing stays in Peso Collector. Peso Queue only opens Peso Collector, it does not create orders.
- The old queue app (`queue/frontend`, `queue/shared` and its docs) is dropped. Git history keeps it.
- The theme files are copied from `array/lib/core/theme` and `array/lib/core/widgets` into the queue app. There is no shared package. Do not edit the copies in a way that changes behavior. Re-copy if array changes them.

## Working rules

- One integration branch: `queue`. Both tracks commit to it, in different folders, so there are no conflicts.
- Run `git pull --rebase origin queue` before every push. Push small commits often.
- Commits use author ryzkeos <johnruenz777@gmail.com>, lowercase messages, one logical change each, no references to tools or assistants in messages or files.
- Code style: snake_case for files, folders, variables and functions, PascalCase for classes, no comments in code.
- Text rules (same as array): title case labels, one-line titles use the marquee, long text stops at three lines with an ellipsis, button and filter rows fill the parent width and scroll sideways when too narrow.
- CI is the only compiler. After a push, check the build run and fix red before starting the next task.
- Do not edit a file you do not own (see ownership). If you need a change there, add a line under Change Requests and the owner does it.

## Ownership

| Path | Owner |
| --- | --- |
| `array/**` | Track A |
| `.github/workflows/array_build_apk.yml` | Track A |
| `queue/**` | Track B |
| `.github/workflows/queue_build_apk.yml` | Track B |
| `README.md`, `INSTALLATION.md` (root) | Track B, in task B9 only |
| `plan.md` | each track edits only its own task lines and its own log lines |

The Contract section is frozen. Change it only through Change Requests, with both tracks agreeing in the log.

Track A is taken. Track B is open: whoever starts it marks the task lines `in progress`.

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
| `join_line` | `token`, `item_id` | `{"line": LineInfo}` |
| `leave_line` | `token`, `item_id` | `{"line": LineInfo}` |
| `my_lines` | `token` | `{"entries": [MyLine]}` |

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

## Track A: Peso Collector side (`array/`)

Branch: `queue`. Version after this track: 0.5.0.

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
| B0 | Remove the old queue app. New Flutter project: `pubspec.yaml`, `scripts/setup_android.sh` (like array, label Peso Queue, `--org com.ryzkeos --project-name peso_queue`), `analysis_options.yaml`, folder layout like array | `queue/**` | none | todo |
| B1 | CI workflow like the array one, for `queue/**`, artifact `PesoQueue-apk` | `.github/workflows/queue_build_apk.yml` | B0 | todo |
| B2 | Copy the theme and the shared widgets from array. Same text rules | `queue/lib/core/theme/**`, `queue/lib/core/widgets/**`, `queue/lib/core/format/**` | B0 | todo |
| B3 | `LineQueue<T>`: FIFO queue with `enqueue`, `dequeue`, `peek`, `remove_where`, `index_of`, `length`, `is_empty`, iteration. Pure Dart with unit tests | `queue/lib/core/structures/line_queue.dart`, `queue/test/line_queue_test.dart` | B0 | todo |
| B4 | Models from the contract, `ArrayClient` interface, `FakeArrayClient` (in memory, follows the Line rules) and its tests | `queue/lib/core/data/**` | B0 | todo |
| B5 | Kotlin `MainActivity` with the `peso_queue/array` channel, `<queries>` in the manifest, `ProviderArrayClient` calling it. Overlay files copied by the setup script | `queue/android_overlay/**`, `queue/lib/core/data/provider_array_client.dart`, `queue/scripts/setup_android.sh` | B4 | todo |
| B6 | App state, login and sign up screens, session token kept in shared preferences, the not installed screen | `queue/lib/core/state/**`, `queue/lib/features/auth/**`, `queue/lib/app.dart`, `queue/lib/main.dart` | B2, B4 | todo |
| B7 | Market tab: search, filter pills, item rows with line length. Item details with photos, join and leave line, position and people ahead from `LineQueue` | `queue/lib/features/market/**`, `queue/lib/features/item/**` | B3, B6 | todo |
| B8 | My Lines tab: position, people ahead, your turn with a countdown and an Open Peso Collector button. Profile and settings with theme and log out. Bottom navigation shell | `queue/lib/features/lines/**`, `queue/lib/features/profile/**`, `queue/lib/shell/**` | B7 | todo |
| B9 | Switch the app from the fake client to the provider client. Tests, `queue/README.md` in the repo format, root `README.md` and `INSTALLATION.md` | `queue/README.md`, `README.md`, `INSTALLATION.md`, `queue/test/**` | B8, A5 | todo |

Notes:

- Build everything against `FakeArrayClient` first. A client is chosen in one place (`queue/lib/core/data/array_client_factory.dart`), so B9 only changes that file.
- README format for both apps: header, tagline, About in human prose, Usage, Credits, dated version history. No Installation section (setup lives in `INSTALLATION.md`).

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

## Change Requests

Add one line per request: date, who asks, which file and what change, then the owner marks it done.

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
