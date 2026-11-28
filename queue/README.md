# Money Collector Queue

Fair queues and verified payments for buying old banknotes and coins.

## About

Rare pieces are limited and their value rises, so every reservation, turn in line and peso must be traceable. Buyers reserve items and line up, collectors serve and collect, and the admin approves or rejects every queue.

**Roles**

| Role | Can do |
| --- | --- |
| Admin | approve or reject all queues, manage people, items and settings, void payments, view reports and audit log |
| Collector | serve the counter queue, run visit routes, record payments (also offline), turn over cash |
| Payer (buyer) | register, browse items, reserve, get a queue number, ask for a visit, see balances and receipts |

**Main queues**

1. **Payment verification.** A collector records money. It counts only after the admin approves it, which issues an acknowledgement receipt (not an official tax receipt).
2. **Counter queue.** Daily numbers with regular and priority lanes. A set number of priority turns are called before one regular turn. Only "call next" can call a waiting number. It supports recall, skip, no show, walk in, wait estimate and a live board with no names.
3. **Visit queue.** Visits are approved, assigned to a collector and ordered by stop. Results: collected, not home, rescheduled (needs approval again) or cancelled.

The admin also approves buyer accounts, reservations and cash turnovers.

```
reservation: pending -> approved -> paid -> released
             pending -> rejected | pending, approved -> cancelled | approved -> expired
ticket:      pending -> waiting -> called -> serving -> done
visit:       pending -> scheduled -> on_the_way -> collected | not_home
payment:     pending -> approved -> voided | pending -> rejected
turnover:    pending -> approved | rejected
```

**Safeguards**

- only collectors record payments and only admins verify them
- stock is held on reservation, so one piece cannot be sold twice
- a gcash, maya or bank reference number cannot be reused while a payment is pending or approved
- the transaction ledger and audit log are append only; the audit log is hash chained to reveal edits
- resent requests use a request key, so a payment is not saved twice
- cash turnover compares expected and received cash and needs a reason for any difference
- passwords use pbkdf2 sha256 (600,000 rounds); session tokens are stored hashed; login locks after 5 wrong tries
- the server checks every role and record owner; requests are rate limited and size limited

**Data stored**

| Record | Details |
| --- | --- |
| User | code, role, status, full name, mobile, email, address, landmark, preferred contact, staff code and area, consent time |
| Item | code, name, category, country, face value, year, series, serial, mint mark, material, grade, rarity, authenticity, certification, condition, source, cost, price, price history, stock, limit, front and back photos |
| Order | buyer, item copy at time of order, quantity, price, total, balance, hold date, approval, release and receiver |
| Ticket | day, lane, number, purpose, order, counter, collector, call count and times |
| Visit | order, collector, date, time of day, stop number, address and contact copy, expected amount, result |
| Payment | amount, method, reference, payer name, collector, paid time, proof photo, receipt, verifier, void details, turnover |
| Ledger, audit, notices | every money entry, every action and each user notice |

Government ID numbers, card numbers and birth dates are not collected. The priority lane stores no reason; check eligibility in person.

## Usage

**Structure**

```
queue/
  shared/    rules used by both app and server
  backend/   dart server with a sqlite database
  frontend/  flutter android app with a local sqlite database
```

**Server** (linux, macos or termux; needs dart 3.5+, sqlite3 and openssl libraries; no windows support yet)

```bash
cd backend
dart pub get
dart run bin/create_admin.dart
dart run bin/server.dart
```

It listens on `0.0.0.0:8080`. Settings are read from environment variables listed in `backend/.env.example` (the file is not loaded automatically). Data is saved in `backend/data/`.

```bash
dart run bin/backup.dart
```

The backup command copies the database. Copy `data/uploads/` too. To restore, stop the server, put the backup at `data/queue.db` and delete `queue.db-wal` and `queue.db-shm`.

**App**

```bash
cd frontend
flutter create --platforms=android --org com.ryzkeos --project-name queue_app .
rm -rf test
flutter pub get
flutter analyze
flutter build apk --debug --dart-define=API_URL=http://192.168.1.10:8080
```

- the default address is `http://10.0.2.2:8080` (android emulator); it can also be changed on the log in screen
- debug builds allow plain http for local network testing
- release builds need https: put the server behind a https reverse proxy, set `TRUST_PROXY=true` (only behind your own proxy), block direct access to port 8080, then run `flutter build apk --release --dart-define=API_URL=https://your.domain`
- release signing is not set up

**App needs** flutter 3.27 or newer.

**Pickers and layout:** dates use the app's own calendar (arrows move by day or week, page up and page down by month, enter selects, escape closes only the picker). It opens as a bottom sheet on phones. Groups of buttons stay on one line and use shorter labels on narrow screens.

**First run:** log in as admin, check Settings, add collectors and items, set items to available. Buyers register in the app and wait for approval.

**Offline use:** saved copies of opened screens can be read offline. Payments, "start visit" and "buyer not home" are kept on the phone and sent in order when the server is reachable. Other actions need a connection. Rejected records stay under "waiting to send".

**Limits**

- one item per order
- the status filter row scrolls sideways inside its own box when it does not fit
- the per buyer limit counts released orders too
- an order with a payment or an open scheduled visit does not expire by itself
- notices are inside the app only, with no push or sms
- no self service password reset; the admin sets a temporary password
- reports export by copying csv text
- the local phone database is not encrypted; the session token uses secure storage
- uploaded photos that are never attached are not cleaned up
- the audit chain shows edits, but not removal of the newest entries or a full rewrite by someone with database access; keep off site backups

## Shared Resources

Check these before adding new code.

| Need | Location |
| --- | --- |
| roles, statuses, choices | `shared/lib/src/enums.dart` |
| status changes and who may do them | `shared/lib/src/flows.dart` |
| validation and form definitions | `shared/lib/src/fields.dart`, `forms.dart` |
| money, date and text casing | `shared/lib/src/format.dart` |
| queue calling order | `shared/lib/src/queue_logic.dart` |
| offline send rules | `shared/lib/src/outbox.dart` |
| server database, audit, notices, paging | `backend/lib/src/core/`, `db/schema.dart` |
| colors, spacing, type | `frontend/lib/theme/` |
| icons, buttons, fields, forms, dialogs, toasts, states, lists, tables | `frontend/lib/components/common/` |
| anchored popover or phone bottom sheet | `frontend/lib/components/common/popover.dart` (`show_popover`) |
| date, time and date with time fields | `frontend/lib/components/common/date_field.dart` (`DateField`), `time_field.dart` (`TimeField`, `DateTimeField`) |
| dropdown with its own arrow | `frontend/lib/components/common/select_menu.dart` (`SelectMenu`) |
| rows and card grids of same type items | `frontend/lib/components/common/justify_row.dart` (`JustifyRow`, `CardGrid`) |
| long and short labels | `frontend/lib/components/common/responsive_label.dart` (`ResponsiveLabel`) |
| calendar and time helpers | `shared/lib/src/format.dart` |
| app shell and profile menu | `frontend/lib/components/navigation/` |
| record list, detail and actions | `frontend/lib/resources/` |

Ports: server `8080`. Database changes go in a new entry in `_MIGRATIONS`.

## Credits

- author: ryzkeos
- published: november 2026

## Version History

- **v0.1**: first version with three queues, approvals, three roles, ledger, audit log and offline payment recording
- **v0.2**: own date and time pickers in place of the default date picker, shared row and card grid layout, shorter button labels on phones
