# Money Collector Queue

Fair queues and verified payments for buying old banknotes and coins.

## About

Rare pieces are limited and their value rises, so every reservation, turn in line and peso must be traceable. Buyers reserve items and line up, collectors serve and collect, and the admin approves or rejects every queue.

Roles:

| Role | Can do |
| --- | --- |
| Admin | approve or reject all queues, manage people, items and settings, void payments, view reports and audit log |
| Collector | serve the counter queue, run visit routes, record payments (also offline), turn over cash |
| Payer (buyer) | register, browse items, reserve, get a queue number, ask for a visit, see balances and receipts |

Main queues:

1. Payment verification. A collector records money. It counts only after the admin approves it, which issues an acknowledgement receipt (not an official tax receipt).
2. Counter queue. Daily numbers with regular and priority lanes. A set number of priority turns are called before one regular turn. Only "call next" can call a waiting number. It supports recall, skip, no show, walk in, wait estimate and a live board with no names.
3. Visit queue. Visits are approved, assigned to a collector and ordered by stop. Results: collected, not home, rescheduled (needs approval again) or cancelled.

The admin also approves buyer accounts, reservations and cash turnovers.

```text
reservation: pending -> approved -> paid -> released
             pending -> rejected | pending, approved -> cancelled | approved -> expired
ticket:      pending -> waiting -> called -> serving -> done
visit:       pending -> scheduled -> on_the_way -> collected | not_home
payment:     pending -> approved -> voided | pending -> rejected
turnover:    pending -> approved | rejected
```

Safeguards:

- only collectors record payments and only admins verify them
- stock is held on reservation, so one piece cannot be sold twice
- a gcash, maya or bank reference number cannot be reused while a payment is pending or approved
- the transaction ledger and audit log are append only; the audit log is hash chained to reveal edits
- resent requests use a request key, so a payment is not saved twice
- cash turnover compares expected and received cash and needs a reason for any difference
- passwords use pbkdf2 sha256 (600,000 rounds); session tokens are stored hashed; login locks after 5 wrong tries
- the server checks every role and record owner; requests are rate limited and size limited

Data stored:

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

The server is a Dart program with a SQLite database in `backend/data`, it listens on `0.0.0.0:8080` and it reads its settings from environment variables. The app is a Flutter Android app with a local SQLite database, and the shared package holds the rules, the statuses, the forms, the money and date formatting, the queue calling order and the offline send rules.

Dates are picked on the app's own calendar, which opens as a bottom sheet on phones. With a keyboard, the arrows move by day or week, page up and page down move by month, enter selects and escape closes only the picker. Groups of buttons stay on one line and use shorter labels on narrow screens. The status filter row scrolls sideways inside its own box when it does not fit.

## Shared resources

Check these before adding new code. The shared rules are in `shared/lib/src/`, the theme is in `frontend/lib/theme/` and the shared components are in `frontend/lib/components/common/`.

| Need | Component | File |
| --- | --- | --- |
| anchored popover or phone bottom sheet | `show_popover` | `popover.dart` |
| date field | `DateField` | `date_field.dart` |
| time field, date with time field | `TimeField`, `DateTimeField` | `time_field.dart` |
| dropdown with its own arrow | `SelectMenu` | `select_menu.dart` |
| rows and card grids of same type items | `JustifyRow`, `CardGrid` | `justify_row.dart` |
| long and short labels | `ResponsiveLabel` | `responsive_label.dart` |

## Credits

- Author: ryzkeos
- Published: November 28, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, SQLite, PBKDF2

## Version history

### v0.1 (2026-11-28)

- Added the three queues: payment verification, counter queue and visit queue.
- Added the approvals, the three roles, the transaction ledger and the audit log.
- Added the offline payment recording on the phone.
- Added the shared rules, the status flows, the forms and the offline outbox.

### v0.2 (2026-11-28)

- Replaced the default date picker with the app's own date field and added the time fields.
- Added the shared row and card grid layout and the shorter button labels on phones.
