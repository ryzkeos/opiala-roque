# Money Collector Queue

Fair queues and verified payments for buying old banknotes and coins.

## About

Rare pieces are limited and their value rises, so every reservation, turn in line and peso must be traceable. Buyers reserve items and line up, collectors serve and collect, and the admin approves or rejects every queue.

Roles:

| Role | Can do |
| --- | --- |
| Admin | approve or reject all queues, manage people, items and settings, void payments, view reports and audit log |
| Collector | serve the counter queue, run visit routes, record payments, turn over cash |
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
- cash turnover compares expected and received cash and needs a reason for any difference
- passwords use pbkdf2 sha256 (210,000 rounds); the login session is stored hashed; login locks after 5 wrong tries
- the app checks the role and the record owner before it shows or changes data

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

Everything runs and stays on one phone, with no server and no internet needed. The accounts, the queues and the payments are kept in a local SQLite database, and the photos are kept in the app storage. All accounts share that phone, so people take turns logging in. The first time the app opens, it asks you to create the admin account.

Uninstalling the app or clearing its data deletes everything, and there is no backup yet. The role checks control what each person can do inside the app, but they cannot protect the data from someone who has full control of the phone.

The app has its own calendar for picking dates, and it opens as a bottom sheet on a phone. With a keyboard, the arrow keys move by day or week, page up and page down change the month, enter picks the date and escape closes only the calendar. When a row holds only one kind of item, such as buttons, filters or summary cards, the items share the full width with equal sizes and even spacing. On narrow screens, the buttons use shorter labels.

## Credits

- Author: ryzkeos
- Published: November 28, 2026
- Part of the Arkeos ecosystem
- Built with: Flutter, Dart, Android, SQLite, PBKDF2

## Version history

### v0.1 (2026-11-28)

- Added the three queues: payment verification, counter queue and visit queue.
- Added the approvals, the three roles, the transaction ledger and the audit log.
- Added the offline payment recording on the phone.
- Added the shared rules, the status flows, the forms and the offline outbox.

### v0.2 (2026-11-28)

- Replaced the default date picker with the app's own date field and added the time fields.
- Added the shared row and card grid layout and the shorter button labels on phones.

### v0.3 (2026-11-30)

- Moved all the rules and the data into the app and removed the server.
- Added the first-time admin setup screen.
- Removed the offline sending list and the server address setting.
- Made the rows with one kind of item fill the width with equal sizes.
