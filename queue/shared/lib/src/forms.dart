import 'enums.dart';
import 'fields.dart';

const CREDENTIAL_FIELDS = [
  FieldSpec('username', 'Username',
      kind: FieldKind.username, required: true, max_length: 30),
  FieldSpec('password', 'Password',
      kind: FieldKind.password, required: true, max_length: 128),
];

const PROFILE_FIELDS = [
  FieldSpec('first_name', 'First Name', required: true, max_length: 60),
  FieldSpec('middle_name', 'Middle Name', max_length: 60),
  FieldSpec('last_name', 'Last Name', required: true, max_length: 60),
  FieldSpec('suffix', 'Suffix', kind: FieldKind.choice, options: NAME_SUFFIXES),
  FieldSpec('mobile', 'Mobile Number',
      kind: FieldKind.mobile, required: true, max_length: 11),
  FieldSpec('email', 'Email', kind: FieldKind.email),
  FieldSpec('address_line', 'House No. and Street',
      required: true, max_length: 160),
  FieldSpec('barangay', 'Barangay', required: true, max_length: 80),
  FieldSpec('city', 'City or Municipality', required: true, max_length: 80),
  FieldSpec('province', 'Province', required: true, max_length: 80),
  FieldSpec('postal_code', 'Postal Code',
      kind: FieldKind.postal_code, required: true, max_length: 4),
  FieldSpec('landmark', 'Landmark', max_length: 160),
  FieldSpec('preferred_contact', 'Preferred Contact',
      kind: FieldKind.choice, required: true, options: CONTACT_METHODS),
];

const STAFF_FIELDS = [
  FieldSpec('employee_code', 'Employee Code', max_length: 30),
  FieldSpec('assigned_area', 'Assigned Area', max_length: 120),
];

const ITEM_FIELDS = [
  FieldSpec('sku', 'Item Code', required: true, max_length: 30),
  FieldSpec('name', 'Item Name', required: true),
  FieldSpec('category', 'Category',
      kind: FieldKind.choice, required: true, options: ITEM_CATEGORIES),
  FieldSpec('country', 'Country', required: true, max_length: 80),
  FieldSpec('denomination', 'Face Value', required: true, max_length: 60),
  FieldSpec('year_issued', 'Year Issued',
      kind: FieldKind.integer, min: 1, max: 2100),
  FieldSpec('series', 'Series', max_length: 80),
  FieldSpec('serial_number', 'Serial Number', max_length: 60),
  FieldSpec('mint_mark', 'Mint Mark', max_length: 30),
  FieldSpec('material', 'Material', max_length: 60),
  FieldSpec('grade', 'Grade',
      kind: FieldKind.choice, required: true, options: ITEM_GRADES),
  FieldSpec('rarity', 'Rarity',
      kind: FieldKind.choice, required: true, options: RARITIES),
  FieldSpec('authenticity_status', 'Authenticity',
      kind: FieldKind.choice, required: true, options: AUTHENTICITY_STATUSES),
  FieldSpec('certification', 'Certification and Number', max_length: 120),
  FieldSpec('condition_notes', 'Condition Notes',
      kind: FieldKind.multiline, max_length: 600),
  FieldSpec('description', 'Description',
      kind: FieldKind.multiline, max_length: 1200),
  FieldSpec('provenance', 'Source of Item',
      kind: FieldKind.multiline, max_length: 600),
  FieldSpec('acquisition_cost_centavos', 'Acquisition Cost',
      kind: FieldKind.money),
  FieldSpec('price_centavos', 'Selling Price',
      kind: FieldKind.money, required: true, min: 100),
  FieldSpec('quantity_total', 'Total Quantity',
      kind: FieldKind.integer, required: true, max: 100000),
  FieldSpec('max_per_buyer', 'Limit per Buyer',
      kind: FieldKind.integer, required: true, min: 1, max: 1000),
  FieldSpec('status', 'Status',
      kind: FieldKind.choice, required: true, options: ITEM_STATUSES),
];

const ORDER_FIELDS = [
  FieldSpec('quantity', 'Quantity',
      kind: FieldKind.integer, required: true, min: 1, max: 1000),
  FieldSpec('buyer_note', 'Note', kind: FieldKind.multiline, max_length: 300),
];

const TICKET_FIELDS = [
  FieldSpec('purpose', 'Purpose',
      kind: FieldKind.choice, required: true, options: TICKET_PURPOSES),
  FieldSpec('lane', 'Lane',
      kind: FieldKind.choice, required: true, options: TICKET_LANES),
  FieldSpec('note', 'Note', kind: FieldKind.multiline, max_length: 300),
];

const VISIT_FIELDS = [
  FieldSpec('visit_date', 'Visit Date', kind: FieldKind.date, required: true),
  FieldSpec('time_window', 'Time of Day',
      kind: FieldKind.choice, required: true, options: TIME_WINDOWS),
  FieldSpec('expected_centavos', 'Expected Amount',
      kind: FieldKind.money, required: true, min: 100),
  FieldSpec('note', 'Note', kind: FieldKind.multiline, max_length: 300),
];

const PAYMENT_FIELDS = [
  FieldSpec('amount_centavos', 'Amount',
      kind: FieldKind.money, required: true, min: 100),
  FieldSpec('method', 'Payment Method',
      kind: FieldKind.choice, required: true, options: PAYMENT_METHODS),
  FieldSpec('reference_number', 'Reference Number', max_length: 60),
  FieldSpec('received_from', 'Received From', required: true),
  FieldSpec('notes', 'Notes', kind: FieldKind.multiline, max_length: 300),
];

const REMITTANCE_FIELDS = [
  FieldSpec('declared_centavos', 'Cash Counted',
      kind: FieldKind.money, required: true),
  FieldSpec('notes', 'Notes', kind: FieldKind.multiline, max_length: 300),
];

const SETTING_FIELDS = [
  FieldSpec('shop_name', 'Shop Name', required: true, max_length: 80),
  FieldSpec('shop_address', 'Shop Address', max_length: 200),
  FieldSpec('shop_contact', 'Shop Contact', max_length: 80),
  FieldSpec('queue_open', 'Queue Is Open',
      kind: FieldKind.boolean, required: true),
  FieldSpec('daily_ticket_limit', 'Daily Ticket Limit',
      kind: FieldKind.integer, required: true, min: 1, max: 999),
  FieldSpec('priority_per_regular', 'Priority Turns Before One Regular',
      kind: FieldKind.integer, required: true, min: 1, max: 10),
  FieldSpec('average_service_minutes', 'Average Service Minutes',
      kind: FieldKind.integer, required: true, min: 1, max: 120),
  FieldSpec('max_calls_before_no_show', 'Calls Allowed per Ticket',
      kind: FieldKind.integer, required: true, min: 1, max: 10),
  FieldSpec('order_hold_days', 'Days to Hold an Unpaid Order',
      kind: FieldKind.integer, required: true, min: 1, max: 90),
  FieldSpec('timezone_offset_minutes', 'Time Zone Offset in Minutes',
      kind: FieldKind.integer, required: true, min: -720, max: 840),
  FieldSpec('privacy_notice', 'Privacy Notice',
      kind: FieldKind.multiline, required: true, max_length: 1500),
];
