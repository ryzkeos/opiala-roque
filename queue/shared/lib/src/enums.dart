enum Role { admin, collector, payer }

const ACCOUNT_STATUSES = ['pending', 'active', 'rejected', 'suspended'];
const ITEM_STATUSES = ['draft', 'available', 'hidden', 'archived'];
const ORDER_STATUSES = [
  'pending',
  'approved',
  'paid',
  'released',
  'rejected',
  'cancelled',
  'expired',
];
const TICKET_STATUSES = [
  'pending',
  'waiting',
  'called',
  'serving',
  'done',
  'skipped',
  'no_show',
  'rejected',
  'cancelled',
  'expired',
];
const VISIT_STATUSES = [
  'pending',
  'scheduled',
  'on_the_way',
  'collected',
  'not_home',
  'rejected',
  'cancelled',
];
const PAYMENT_STATUSES = ['pending', 'approved', 'rejected', 'voided'];
const REMITTANCE_STATUSES = ['pending', 'approved', 'rejected'];

const ITEM_CATEGORIES = ['banknote', 'coin', 'set', 'other'];
const ITEM_GRADES = [
  'uncirculated',
  'about_uncirculated',
  'extremely_fine',
  'very_fine',
  'fine',
  'very_good',
  'good',
  'poor',
];
const RARITIES = ['common', 'scarce', 'rare', 'very_rare'];
const AUTHENTICITY_STATUSES = ['unverified', 'verified'];
const PAYMENT_METHODS = ['cash', 'gcash', 'maya', 'bank_transfer'];
const TICKET_LANES = ['regular', 'priority'];
const TICKET_PURPOSES = ['pay_order', 'claim_item', 'inquiry'];
const TIME_WINDOWS = ['any_time', 'morning', 'afternoon', 'evening'];
const CONTACT_METHODS = ['call', 'text', 'email'];
const NAME_SUFFIXES = ['none', 'jr', 'sr', 'ii', 'iii', 'iv'];
