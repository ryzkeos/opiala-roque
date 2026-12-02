# Connect Array to Peso Queue

What Peso Collector (`array`) needs so that Peso Queue (`queue`) can fetch its data. This covers the queue connection only.

Working reference in this repo: `array/android_overlay/QueueProvider.kt`, `array/lib/core/data/line_repository.dart` and `array/lib/core/db/app_database.dart`. The queue side is in `queue/lib/core/data/`. If this file and the code differ, follow the code.

## How it connects

There is no server. Both apps run on the same phone. Peso Collector owns the data and serves it through an Android content provider. Peso Queue never opens the database itself.

| Part | Value |
| --- | --- |
| Application id | `com.ryzkeos.peso_collector` |
| Provider class | `QueueProvider`, package `com.ryzkeos.peso_collector` |
| Authority | `com.ryzkeos.peso_collector.queue` |
| Provider flag | `android:exported="true"` |
| Database | `peso_collector.db` in the app databases folder |
| Database version | `user_version` 3 or higher |

Keep the kotlin file in `array/android_overlay/`. `array/scripts/setup_android.sh` must copy it to `android/app/src/main/kotlin/com/ryzkeos/peso_collector/` and add this line before `</application>`:

```xml
<provider android:name=".QueueProvider" android:authorities="com.ryzkeos.peso_collector.queue" android:exported="true" />
```

Dart creates and upgrades the database. The provider only reads and writes rows. Open it with read and write access, turn on foreign keys and set a busy timeout of 5000. Run every change in a transaction. If the file is missing or the version is lower than 3, return `array_not_ready`.

## Call format

Override `call(method, arg, extras)`. `extras` has one string named `request` that holds a JSON object. The returned bundle has one string named `response`.

```json
{"ok": true, "data": {}}
{"ok": false, "error": {"code": "unauthorized", "message": "Sign in again."}}
```

Messages are shown to the user. Error codes: `bad_request`, `unauthorized`, `not_found`, `conflict`, `locked`, `array_not_ready`, `item_unavailable`, `own_item`, `already_in_line`, `not_in_line`.

## Database

### Existing tables the provider uses

| Table | Columns |
| --- | --- |
| `users` | `id`, `full_name`, `email` (unique), `mobile`, `salt`, `password_hash`, `created_at` |
| `listings` | `id`, `seller_id`, `denomination`, `slot_index`, `series_index`, `year`, `series`, `item_condition`, `price`, `offer`, `serial`, `notes`, `is_rare`, `status`, `front_photo`, `back_photo`, `created_at` |
| `orders` | `listing_id`, `buyer_id`, `status` |

`id` columns are integer primary keys. Times are epoch milliseconds. `serial` and `notes` are never null. The photo columns can be null.

- listing status: `collected`, `active`, `sold`
- offer: `sale`, `swap`
- order status: `pending`, `paid`, `completed`, `cancelled`

### New tables (version 3)

Create them for new installs and in the upgrade from version 2. If a phone already runs a higher version, keep that version and its upgrade steps.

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

Line entry status: `waiting`, `turn`, `availed`, `done`, `left`, `expired`, `closed`.

## Methods

Every method except `ping`, `sign_up` and `sign_in` takes `token`. `sign_out` accepts any token and just deletes it if found.

| Method | Request | Data |
| --- | --- | --- |
| `ping` | none | `{"version": 1}` |
| `sign_up` | `full_name`, `email`, `mobile`, `password` | `{"token", "user"}` |
| `sign_in` | `email`, `password` | `{"token", "user"}` |
| `sign_out` | `token` | `{}` |
| `me` | `token` | `{"user"}` |
| `list_items` | `token`, optional `query`, `slot_index`, `limit`, `offset` | `{"items": [Item]}` |
| `get_item` | `token`, `item_id` | `{"item": Item, "line": LineInfo}` |
| `join_line` | `token`, `item_id` | `{"line": LineInfo}` |
| `leave_line` | `token`, `item_id` | `{"line": LineInfo}` |
| `my_lines` | `token` | `{"entries": [MyLine]}` |
| `owner_lines` | `token` | `{"lines": [{"item": Item, "entries": [OwnerEntry]}]}` |

### Accounts

- `sign_up`: the name is required, the email is trimmed, lowercased and must match `^[^@\s]+@[^@\s]+\.[^@\s]+$`, the mobile has at least 10 digits and the password has at least 8 characters. A used email returns `conflict`.
- `sign_in`: a wrong email or password returns `unauthorized` with `Wrong email or password.` The fifth wrong try in a row locks that email for 60 seconds and returns `locked`.
- A token is 32 random bytes in base64url without padding. It expires 30 days after its last use. Every call that uses it updates `last_used_at`. Reading a photo does not.
- A missing or expired token returns `unauthorized`.
- Never return `salt` or `password_hash`.

Password hash, the same in Dart and Kotlin:

1. `salt` is 16 random bytes in base64url with padding.
2. `digest = sha256(utf8(salt + ":" + password))`
3. Repeat 20000 times: `digest = sha256(digest + utf8(salt))`
4. Store the digest in base64url with padding.

### Items and lines

- `list_items`: only `active` items that are not the caller's, newest first. `query` ignores case and searches `denomination`, `series`, `year` and `notes`. `limit` is 30 by default and from 1 to 100.
- `get_item`: a missing item returns `not_found`. An item that is not `active` returns `item_unavailable`.
- `join_line`: check in this order: item exists, item is `active`, not the caller's item (`own_item`), no `waiting`, `turn` or `availed` entry yet (`already_in_line`), the caller does not own the same series and year and has room in that slot (`item_unavailable`). Then add a `waiting` entry and advance the line.
- `leave_line`: change the caller's `waiting` or `turn` entry to `left`, then advance the line. Without one, return `not_in_line`.
- `my_lines`: the caller's `waiting`, `turn` and `availed` entries, oldest first.
- `owner_lines`: up to 100 of the caller's `active` items, newest first, each with its `waiting`, `turn` and `availed` entries by `seq`.

A slot is full when the caller's items there that are not `sold` reach its cell count. Slots 0 to 9 have 6 cells and slots 10 and 11 have 12. The order is PHP 1000, 500, 200, 100, 50 and 20 bills (0 to 5), 20, 10, 5 and 1 peso coins (6 to 9), Commemorative (10) and Error / Misprint (11).

## Data returned

Send every field. Use JSON `null` only where noted.

`User`:

```json
{"id": 1, "full_name": "Juan Dela Cruz", "email": "juan@mail.com", "mobile": "09171234567"}
```

`Item`:

```json
{
  "id": 12, "owner_id": 3, "owner_name": "Maria Santos",
  "denomination": "PHP 500", "slot_index": 1, "series": "New Design",
  "year": 1987, "condition": "Uncirculated", "price": 4500,
  "offer": "sale", "serial": "", "notes": "", "is_rare": false,
  "line_length": 2, "has_front_photo": true, "has_back_photo": false
}
```

`owner_id` is `listings.seller_id`, `owner_name` is the seller's `full_name` and `condition` is `item_condition`. `price` is a whole number and is 0 for a swap. `line_length` counts `waiting` and `turn` entries. The photo flags are true only when the file exists.

`Entry`:

```json
{"id": 41, "item_id": 12, "status": "waiting", "joined_at": 1764000000000, "turn_at": null, "turn_until": null}
```

`id` is `line_entries.seq` and `item_id` is `listing_id`. `turn_at` and `turn_until` can be null.

`LineInfo`:

```json
{"length": 3, "my_entry": null, "position": null, "turn_hours": 24}
```

`my_entry` is the caller's `waiting`, `turn` or `availed` entry, or null. `position` starts at 1 and counts `waiting` and `turn` entries by `seq`. It is null without an entry or when `availed`.

`MyLine` is an `Entry` plus `position` and `item`. `OwnerEntry` is an `Entry` plus `person_name` and `position`.

## Photos

Peso Queue reads:

```
content://com.ryzkeos.peso_collector.queue/photo/{item_id}/{front|back}?token={token}
```

Override `openFile` and open the file as read only. The file name is in `front_photo` or `back_photo`. The folder is `photos` inside the Flutter documents folder (`context.getDir("flutter", Context.MODE_PRIVATE)`). Allow `active` items and the caller's own items. Reject a bad token, a missing file or a path outside the folder.

## Line rules

Dart and Kotlin both follow these. `advance(item_id)` runs in one transaction:

1. A `turn` entry with `turn_until` before now becomes `expired`.
2. If the item is not `active`, `waiting` and `turn` entries become `closed`, `availed` entries become `done`, then stop.
3. If an entry is in `turn`, stop.
4. If the item has a `pending` or `paid` order, stop.
5. The `waiting` entry with the lowest `seq` becomes `turn`. Set `turn_at` to now and `turn_until` to now plus 24 hours.

The provider runs it in `get_item`, `join_line` and `leave_line` for that item. In `list_items`, `my_lines` and `owner_lines` it runs for every item with a `waiting`, `turn` or `availed` entry.

## Changes in the Array app

| Where | What |
| --- | --- |
| Avail check and avail | advance first. If someone is `waiting` or in `turn` and the buyer's entry is not `turn` or `availed`, stop with `Someone is ahead of you in line. Join the line in Peso Queue.` |
| After a new or reopened order | change the buyer's `turn` entry to `availed`. If the buyer has no live entry (nobody was in line), add an `availed` entry so the seller sees the buyer in Peso Queue |
| Cancel order | change the buyer's `availed` entry to `done`, then advance |
| Mark as sold from chat | mark the item and orders, then advance. Also change the buyer's `availed` entry to `done` |
| Edit, unlist or mark sold from the item | advance after saving |
| Delete item | its entries are removed by the cascade |
| Owner's item screen | advance when it loads, then show the line length and who is first |
| App returns to the front | reload the screens, since Peso Queue may have changed the data |

## Check on the phone

1. Install Peso Collector, open it once, then install Peso Queue.
2. Sign up in one app and log in to the other with the same account.
3. List an item. From a second account, see it with its photos and join its line.
4. The first person gets the turn and can avail. A second person waits and cannot avail.
5. Cancel the order or leave the line. The next person gets the turn.
6. Sell the item. Its line closes.
