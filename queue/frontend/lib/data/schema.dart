import 'database.dart';

const _VERSION_1 = [
  '''
CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT UNIQUE,
  role TEXT NOT NULL CHECK (role IN ('admin','collector','payer')),
  username TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('pending','active','rejected','suspended')),
  status_reason TEXT,
  first_name TEXT NOT NULL,
  middle_name TEXT,
  last_name TEXT NOT NULL,
  suffix TEXT,
  mobile TEXT NOT NULL UNIQUE,
  email TEXT UNIQUE,
  address_line TEXT NOT NULL,
  barangay TEXT NOT NULL,
  city TEXT NOT NULL,
  province TEXT NOT NULL,
  postal_code TEXT NOT NULL,
  landmark TEXT,
  preferred_contact TEXT NOT NULL,
  employee_code TEXT UNIQUE,
  assigned_area TEXT,
  consented_at TEXT,
  must_change_password INTEGER NOT NULL DEFAULT 0,
  failed_logins INTEGER NOT NULL DEFAULT 0,
  locked_until TEXT,
  last_login_at TEXT,
  reviewed_by INTEGER REFERENCES users(id),
  reviewed_at TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''',
  '''
CREATE TABLE sessions (
  token_hash TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL,
  expires_at TEXT NOT NULL
)''',
  '''
CREATE TABLE uploads (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  owner_id INTEGER NOT NULL REFERENCES users(id),
  purpose TEXT NOT NULL CHECK (purpose IN ('item_photo','payment_proof')),
  file_name TEXT NOT NULL UNIQUE,
  content_type TEXT NOT NULL,
  size_bytes INTEGER NOT NULL,
  created_at TEXT NOT NULL
)''',
  '''
CREATE TABLE items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sku TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  country TEXT NOT NULL,
  denomination TEXT NOT NULL,
  year_issued INTEGER,
  series TEXT,
  serial_number TEXT,
  mint_mark TEXT,
  material TEXT,
  grade TEXT NOT NULL,
  rarity TEXT NOT NULL,
  authenticity_status TEXT NOT NULL,
  certification TEXT,
  condition_notes TEXT,
  description TEXT,
  provenance TEXT,
  acquisition_cost_centavos INTEGER,
  price_centavos INTEGER NOT NULL CHECK (price_centavos > 0),
  quantity_total INTEGER NOT NULL CHECK (quantity_total >= 0),
  quantity_reserved INTEGER NOT NULL DEFAULT 0 CHECK (quantity_reserved >= 0),
  quantity_sold INTEGER NOT NULL DEFAULT 0 CHECK (quantity_sold >= 0),
  max_per_buyer INTEGER NOT NULL,
  status TEXT NOT NULL,
  front_photo_id INTEGER REFERENCES uploads(id),
  back_photo_id INTEGER REFERENCES uploads(id),
  created_by INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  CHECK (quantity_reserved + quantity_sold <= quantity_total)
)''',
  '''
CREATE TABLE item_price_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  item_id INTEGER NOT NULL REFERENCES items(id),
  price_centavos INTEGER NOT NULL,
  changed_by INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL
)''',
  '''
CREATE TABLE orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT UNIQUE,
  buyer_id INTEGER NOT NULL REFERENCES users(id),
  item_id INTEGER NOT NULL REFERENCES items(id),
  item_name TEXT NOT NULL,
  item_sku TEXT NOT NULL,
  item_grade TEXT NOT NULL,
  item_serial_number TEXT,
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  unit_price_centavos INTEGER NOT NULL,
  total_centavos INTEGER NOT NULL,
  status TEXT NOT NULL,
  status_reason TEXT,
  buyer_note TEXT,
  hold_expires_at TEXT,
  reviewed_by INTEGER REFERENCES users(id),
  reviewed_at TEXT,
  released_by INTEGER REFERENCES users(id),
  released_at TEXT,
  received_by_name TEXT,
  created_by INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''',
  '''
CREATE TABLE tickets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  service_day TEXT NOT NULL,
  lane TEXT NOT NULL,
  number INTEGER NOT NULL,
  label TEXT NOT NULL,
  buyer_id INTEGER NOT NULL REFERENCES users(id),
  order_id INTEGER REFERENCES orders(id),
  purpose TEXT NOT NULL,
  note TEXT,
  status TEXT NOT NULL,
  status_reason TEXT,
  call_count INTEGER NOT NULL DEFAULT 0,
  counter_name TEXT,
  served_by INTEGER REFERENCES users(id),
  reviewed_by INTEGER REFERENCES users(id),
  reviewed_at TEXT,
  first_called_at TEXT,
  last_called_at TEXT,
  serving_at TEXT,
  finished_at TEXT,
  created_by INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (service_day, lane, number)
)''',
  '''
CREATE UNIQUE INDEX one_open_ticket_per_buyer ON tickets (buyer_id, service_day)
  WHERE status IN ('pending','waiting','called','serving','skipped')''',
  '''
CREATE UNIQUE INDEX one_active_ticket_per_collector ON tickets (served_by)
  WHERE status IN ('called','serving')''',
  '''
CREATE TABLE visits (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT UNIQUE,
  order_id INTEGER NOT NULL REFERENCES orders(id),
  buyer_id INTEGER NOT NULL REFERENCES users(id),
  collector_id INTEGER REFERENCES users(id),
  visit_date TEXT NOT NULL,
  time_window TEXT NOT NULL,
  sequence INTEGER,
  expected_centavos INTEGER NOT NULL,
  address_snapshot TEXT NOT NULL,
  contact_snapshot TEXT NOT NULL,
  note TEXT,
  status TEXT NOT NULL,
  status_reason TEXT,
  reviewed_by INTEGER REFERENCES users(id),
  reviewed_at TEXT,
  started_at TEXT,
  finished_at TEXT,
  created_by INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''',
  '''
CREATE UNIQUE INDEX one_open_visit_per_order ON visits (order_id)
  WHERE status IN ('pending','scheduled','on_the_way','not_home')''',
  '''
CREATE UNIQUE INDEX one_active_visit_per_collector ON visits (collector_id)
  WHERE status = 'on_the_way'
''',
  '''
CREATE TABLE remittances (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT UNIQUE,
  collector_id INTEGER NOT NULL REFERENCES users(id),
  expected_centavos INTEGER NOT NULL,
  declared_centavos INTEGER NOT NULL,
  received_centavos INTEGER,
  variance_centavos INTEGER,
  payment_count INTEGER NOT NULL,
  notes TEXT,
  status TEXT NOT NULL,
  status_reason TEXT,
  reviewed_by INTEGER REFERENCES users(id),
  reviewed_at TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''',
  '''
CREATE TABLE payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT UNIQUE,
  order_id INTEGER NOT NULL REFERENCES orders(id),
  buyer_id INTEGER NOT NULL REFERENCES users(id),
  collector_id INTEGER NOT NULL REFERENCES users(id),
  ticket_id INTEGER REFERENCES tickets(id),
  visit_id INTEGER REFERENCES visits(id),
  amount_centavos INTEGER NOT NULL CHECK (amount_centavos > 0),
  method TEXT NOT NULL,
  reference_number TEXT,
  received_from TEXT NOT NULL,
  paid_at TEXT NOT NULL,
  notes TEXT,
  proof_upload_id INTEGER REFERENCES uploads(id),
  status TEXT NOT NULL,
  status_reason TEXT,
  receipt_number TEXT UNIQUE,
  remittance_id INTEGER REFERENCES remittances(id),
  reviewed_by INTEGER REFERENCES users(id),
  reviewed_at TEXT,
  voided_by INTEGER REFERENCES users(id),
  voided_at TEXT,
  void_reason TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''',
  '''
CREATE UNIQUE INDEX unique_live_reference ON payments (method, reference_number)
  WHERE reference_number IS NOT NULL AND status IN ('pending','approved')''',
  '''
CREATE TABLE transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  entry_type TEXT NOT NULL CHECK (entry_type IN ('payment','void')),
  payment_id INTEGER NOT NULL REFERENCES payments(id),
  order_id INTEGER NOT NULL REFERENCES orders(id),
  buyer_id INTEGER NOT NULL REFERENCES users(id),
  collector_id INTEGER NOT NULL REFERENCES users(id),
  method TEXT NOT NULL,
  amount_centavos INTEGER NOT NULL,
  receipt_number TEXT NOT NULL,
  balance_after_centavos INTEGER NOT NULL,
  recorded_by INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL,
  UNIQUE (payment_id, entry_type)
)''',
  '''
CREATE TABLE notifications (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  entity TEXT,
  entity_id INTEGER,
  read_at TEXT,
  created_at TEXT NOT NULL
)''',
  '''
CREATE TABLE audit_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  actor_id INTEGER REFERENCES users(id),
  action TEXT NOT NULL,
  entity TEXT NOT NULL,
  entity_id INTEGER,
  from_status TEXT,
  to_status TEXT,
  details TEXT,
  created_at TEXT NOT NULL,
  previous_hash TEXT NOT NULL,
  entry_hash TEXT NOT NULL
)''',
  '''
CREATE TABLE counters (name TEXT PRIMARY KEY, value INTEGER NOT NULL)''',
  '''
CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)''',
  '''
CREATE TABLE preferences (key TEXT PRIMARY KEY, value TEXT NOT NULL)''',
  '''
CREATE INDEX idx_users_role_status ON users (role, status)''',
  '''
CREATE INDEX idx_orders_buyer ON orders (buyer_id, status)''',
  '''
CREATE INDEX idx_orders_status ON orders (status)''',
  '''
CREATE INDEX idx_tickets_day ON tickets (service_day, status)''',
  '''
CREATE INDEX idx_visits_collector ON visits (collector_id, visit_date)''',
  '''
CREATE INDEX idx_payments_order ON payments (order_id, status)''',
  '''
CREATE INDEX idx_payments_collector ON payments (collector_id, status)''',
  '''
CREATE INDEX idx_transactions_created ON transactions (created_at)''',
  '''
CREATE INDEX idx_notifications_user ON notifications (user_id, read_at)''',
  '''
CREATE INDEX idx_audit_entity ON audit_logs (entity, entity_id)''',
  '''
CREATE TRIGGER transactions_no_update BEFORE UPDATE ON transactions
  BEGIN SELECT RAISE(ABORT, 'transactions are append only'); END''',
  '''
CREATE TRIGGER transactions_no_delete BEFORE DELETE ON transactions
  BEGIN SELECT RAISE(ABORT, 'transactions are append only'); END''',
  '''
CREATE TRIGGER audit_no_update BEFORE UPDATE ON audit_logs
  BEGIN SELECT RAISE(ABORT, 'audit log is append only'); END''',
  '''
CREATE TRIGGER audit_no_delete BEFORE DELETE ON audit_logs
  BEGIN SELECT RAISE(ABORT, 'audit log is append only'); END''',
];

const _MIGRATIONS = [_VERSION_1];

Future<void> migrate(Database db) async {
  var version = await db.scalar('PRAGMA user_version');
  while (version < _MIGRATIONS.length) {
    await db.transaction(() async {
      for (final sql in _MIGRATIONS[version]) {
        await db.statement(sql);
      }
      await db.statement('PRAGMA user_version = ${version + 1}');
    });
    version++;
  }
}
