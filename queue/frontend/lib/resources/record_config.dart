import 'package:queue_shared/queue_shared.dart';

typedef Record = Map<String, Object?>;

class RowText {
  const RowText(this.title, this.subtitle, [this.value]);
  final String title;
  final String subtitle;
  final String? value;
}

class RecordConfig {
  const RecordConfig({
    required this.entity,
    required this.title,
    required this.plural,
    required this.path,
    required this.flow,
    required this.statuses,
    required this.row,
    required this.details,
  });
  final String entity;
  final String title;
  final String plural;
  final String path;
  final List<Transition> flow;
  final List<String> statuses;
  final RowText Function(Record record) row;
  final List<(String, Object?)> Function(Record record) details;
}

String? _label(Object? value) => value == null ? null : label_of('$value');
String? _money(Object? value) => value == null ? null : format_money(value);
String? _when(Object? value) => value == null ? null : format_date_time(value);

String format_address(Map<Object?, Object?> source) => [
  source['address_line'],
  source['barangay'],
  source['city'],
  source['province'],
  source['postal_code'],
].where((part) => part != null).join(', ');

final ACCOUNTS = RecordConfig(
  entity: 'user',
  title: 'Account',
  plural: 'Accounts',
  path: '/api/users',
  flow: ACCOUNT_FLOW,
  statuses: ACCOUNT_STATUSES,
  row: (r) => RowText(
    full_name(r),
    '${r['code']} | ${label_of(r['role'] as String?)} | ${r['mobile']}',
  ),
  details: (r) => [
    ('User Code', r['code']),
    ('Name', full_name(r)),
    ('Role', _label(r['role'])),
    ('Username', r['username']),
    ('Mobile Number', r['mobile']),
    ('Email', r['email']),
    ('Preferred Contact', _label(r['preferred_contact'])),
    ('Address', format_address(r)),
    ('Landmark', r['landmark']),
    ('Employee Code', r['employee_code']),
    ('Assigned Area', r['assigned_area']),
    ('Status Reason', r['status_reason']),
    ('Privacy Consent', _when(r['consented_at'])),
    ('Registered', _when(r['created_at'])),
    ('Last Login', _when(r['last_login_at'])),
  ],
);

final ORDERS = RecordConfig(
  entity: 'order',
  title: 'Order',
  plural: 'Orders',
  path: '/api/orders',
  flow: ORDER_FLOW,
  statuses: ORDER_STATUSES,
  row: (r) => RowText(
    '${r['item_name']}',
    '${r['code']} | ${r['buyer_name']}',
    format_money(r['total_centavos']),
  ),
  details: (r) => [
    ('Order Code', r['code']),
    ('Buyer', '${r['buyer_name']} (${r['buyer_code']})'),
    ('Mobile Number', r['buyer_mobile']),
    ('Item', r['item_name']),
    ('Item Code', r['item_sku']),
    ('Grade', _label(r['item_grade'])),
    ('Serial Number', r['item_serial_number']),
    ('Quantity', r['quantity']),
    ('Unit Price', _money(r['unit_price_centavos'])),
    ('Total', _money(r['total_centavos'])),
    ('Verified Payments', _money(r['paid_centavos'])),
    ('Waiting for Verification', _money(r['pending_centavos'])),
    ('Balance', _money(r['balance_centavos'])),
    ('Buyer Note', r['buyer_note']),
    ('Status Reason', r['status_reason']),
    ('Hold Until', _when(r['hold_expires_at'])),
    ('Received By', r['received_by_name']),
    ('Released', _when(r['released_at'])),
    ('Created', _when(r['created_at'])),
  ],
);

final TICKETS = RecordConfig(
  entity: 'ticket',
  title: 'Queue Number',
  plural: 'Queue Numbers',
  path: '/api/tickets',
  flow: TICKET_FLOW,
  statuses: TICKET_STATUSES,
  row: (r) => RowText(
    '${r['label']} | ${r['buyer_name']}',
    '${label_of(r['purpose'] as String?)} | ${format_date(r['service_day'])}',
  ),
  details: (r) => [
    ('Queue Number', r['label']),
    ('Service Day', format_date(r['service_day'])),
    ('Lane', _label(r['lane'])),
    ('Purpose', _label(r['purpose'])),
    ('Buyer', '${r['buyer_name']} (${r['buyer_code']})'),
    ('Order', r['order_code']),
    ('Place in Line', r['position']),
    (
      'Estimated Wait',
      r['estimated_wait_minutes'] == null
          ? null
          : '${r['estimated_wait_minutes']} min',
    ),
    ('Counter', r['counter_name']),
    ('Collector', r['collector_name']),
    ('Times Called', r['call_count']),
    ('Note', r['note']),
    ('Status Reason', r['status_reason']),
    ('Requested', _when(r['created_at'])),
    ('Last Called', _when(r['last_called_at'])),
    ('Finished', _when(r['finished_at'])),
  ],
);

final VISITS = RecordConfig(
  entity: 'visit',
  title: 'Visit',
  plural: 'Visits',
  path: '/api/visits',
  flow: VISIT_FLOW,
  statuses: VISIT_STATUSES,
  row: (r) => RowText(
    '${r['buyer_name']}',
    '${r['code']} | ${format_date(r['visit_date'])} | ${label_of(r['time_window'] as String?)}',
    format_money(r['expected_centavos']),
  ),
  details: (r) {
    final address = r['address_snapshot'] as Map? ?? const {};
    final contact = r['contact_snapshot'] as Map? ?? const {};
    return [
      ('Visit Code', r['code']),
      ('Visit Date', format_date(r['visit_date'])),
      ('Time of Day', _label(r['time_window'])),
      ('Stop Number', r['sequence']),
      ('Collector', r['collector_name'] ?? 'Not Assigned'),
      ('Buyer', contact['name']),
      ('Mobile Number', contact['mobile']),
      ('Preferred Contact', _label(contact['preferred_contact'])),
      ('Address', format_address(address)),
      ('Landmark', address['landmark']),
      ('Order', '${r['order_code']} | ${r['item_name']}'),
      ('Expected Amount', _money(r['expected_centavos'])),
      ('Order Balance', _money(r['balance_centavos'])),
      ('Note', r['note']),
      ('Status Reason', r['status_reason']),
      ('Started', _when(r['started_at'])),
      ('Finished', _when(r['finished_at'])),
    ];
  },
);

final PAYMENTS = RecordConfig(
  entity: 'payment',
  title: 'Payment',
  plural: 'Payments',
  path: '/api/payments',
  flow: PAYMENT_FLOW,
  statuses: PAYMENT_STATUSES,
  row: (r) => RowText(
    '${r['buyer_name']}',
    '${r['code']} | ${r['order_code']} | ${label_of(r['method'] as String?)}',
    format_money(r['amount_centavos']),
  ),
  details: (r) => [
    ('Payment Code', r['code']),
    ('Receipt Number', r['receipt_number']),
    ('Amount', _money(r['amount_centavos'])),
    ('Payment Method', _label(r['method'])),
    ('Reference Number', r['reference_number']),
    ('Buyer', '${r['buyer_name']} (${r['buyer_code']})'),
    ('Received From', r['received_from']),
    ('Order', '${r['order_code']} | ${r['item_name']}'),
    ('Collector', r['collector_name']),
    ('Paid At', _when(r['paid_at'])),
    ('Verified By', r['reviewer_name']),
    ('Verified At', _when(r['reviewed_at'])),
    ('Notes', r['notes']),
    ('Status Reason', r['status_reason']),
    ('Void Reason', r['void_reason']),
    ('Voided At', _when(r['voided_at'])),
  ],
);

final TURNOVERS = RecordConfig(
  entity: 'remittance',
  title: 'Cash Turnover',
  plural: 'Cash Turnovers',
  path: '/api/remittances',
  flow: REMITTANCE_FLOW,
  statuses: REMITTANCE_STATUSES,
  row: (r) => RowText(
    '${r['collector_name']}',
    '${r['code']} | ${r['payment_count']} Payments',
    format_money(r['expected_centavos']),
  ),
  details: (r) => [
    ('Turnover Code', r['code']),
    ('Collector', '${r['collector_name']} (${r['collector_code']})'),
    ('Expected Cash', _money(r['expected_centavos'])),
    ('Cash Counted by Collector', _money(r['declared_centavos'])),
    ('Cash Received', _money(r['received_centavos'])),
    ('Difference', _money(r['variance_centavos'])),
    ('Notes', r['notes']),
    ('Status Reason', r['status_reason']),
    ('Sent', _when(r['created_at'])),
    ('Reviewed', _when(r['reviewed_at'])),
  ],
);
