import 'enums.dart';

class Transition {
  const Transition(this.action, this.from, this.to, this.roles,
      {this.needs_reason = false});
  final String action;
  final List<String> from;
  final String to;
  final List<Role> roles;
  final bool needs_reason;
}

const _ADMIN = [Role.admin];
const _STAFF = [Role.admin, Role.collector];
const _COLLECTOR = [Role.collector];
const _ADMIN_PAYER = [Role.admin, Role.payer];

const ACCOUNT_FLOW = [
  Transition('approve', ['pending'], 'active', _ADMIN),
  Transition('reject', ['pending'], 'rejected', _ADMIN, needs_reason: true),
  Transition('suspend', ['active'], 'suspended', _ADMIN, needs_reason: true),
  Transition('reactivate', ['suspended', 'rejected'], 'active', _ADMIN),
];

const ORDER_FLOW = [
  Transition('approve', ['pending'], 'approved', _ADMIN),
  Transition('reject', ['pending'], 'rejected', _ADMIN, needs_reason: true),
  Transition('cancel', ['pending', 'approved'], 'cancelled', _ADMIN_PAYER,
      needs_reason: true),
  Transition('release', ['paid'], 'released', _STAFF),
];

const TICKET_FLOW = [
  Transition('approve', ['pending'], 'waiting', _ADMIN),
  Transition('reject', ['pending'], 'rejected', _ADMIN, needs_reason: true),
  Transition('call', ['skipped'], 'called', _COLLECTOR),
  Transition('recall', ['called'], 'called', _COLLECTOR),
  Transition('serve', ['called'], 'serving', _COLLECTOR),
  Transition('finish', ['serving'], 'done', _COLLECTOR),
  Transition('skip', ['called'], 'skipped', _COLLECTOR),
  Transition('no_show', ['called', 'skipped'], 'no_show', _STAFF),
  Transition(
      'cancel', ['pending', 'waiting', 'skipped'], 'cancelled', _ADMIN_PAYER),
];

const VISIT_FLOW = [
  Transition('approve', ['pending'], 'scheduled', _ADMIN),
  Transition('reject', ['pending'], 'rejected', _ADMIN, needs_reason: true),
  Transition('start', ['scheduled'], 'on_the_way', _COLLECTOR),
  Transition('not_home', ['on_the_way'], 'not_home', _COLLECTOR,
      needs_reason: true),
  Transition('reschedule', ['scheduled', 'not_home'], 'pending', _STAFF,
      needs_reason: true),
  Transition(
      'cancel', ['pending', 'scheduled', 'not_home'], 'cancelled', _ADMIN_PAYER,
      needs_reason: true),
];

const PAYMENT_FLOW = [
  Transition('approve', ['pending'], 'approved', _ADMIN),
  Transition('reject', ['pending'], 'rejected', _ADMIN, needs_reason: true),
  Transition('void', ['approved'], 'voided', _ADMIN, needs_reason: true),
];

const REMITTANCE_FLOW = [
  Transition('approve', ['pending'], 'approved', _ADMIN),
  Transition('reject', ['pending'], 'rejected', _ADMIN, needs_reason: true),
];

Transition? find_transition(List<Transition> flow, String action) {
  for (final transition in flow) {
    if (transition.action == action) return transition;
  }
  return null;
}

List<Transition> allowed_transitions(
        List<Transition> flow, String status, Role role) =>
    [
      for (final t in flow)
        if (t.from.contains(status) && t.roles.contains(role)) t,
    ];
