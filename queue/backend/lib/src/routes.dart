import 'package:queue_shared/queue_shared.dart';

import 'core/app.dart';
import 'core/server.dart';
import 'features/admin.dart';
import 'features/auth.dart';
import 'features/items.dart';
import 'features/orders.dart';
import 'features/payments.dart';
import 'features/remittances.dart';
import 'features/tickets.dart';
import 'features/uploads.dart';
import 'features/users.dart';
import 'features/visits.dart';

const _ADMIN = [Role.admin];
const _STAFF = [Role.admin, Role.collector];
const _COLLECTOR = [Role.collector];

List<Route> build_routes() => [
      Route('GET', '/api/health', (_) => {'ok': true}, is_public: true),
      Route('GET', '/api/public/config', public_config, is_public: true),
      Route('POST', '/api/auth/register', register, is_public: true),
      Route('POST', '/api/auth/login', login,
          is_public: true, is_transactional: false),
      Route('POST', '/api/auth/logout', logout, allows_password_change: true),
      Route('POST', '/api/auth/password', change_password,
          allows_password_change: true),
      Route('GET', '/api/me', get_me, allows_password_change: true),
      Route('PUT', '/api/me', update_me),
      Route('GET', '/api/users', list_users, roles: _STAFF),
      Route('POST', '/api/users', create_staff_or_buyer, roles: _ADMIN),
      Route('GET', '/api/users/:id', get_user, roles: _ADMIN),
      Route('PUT', '/api/users/:id', update_user, roles: _ADMIN),
      Route('POST', '/api/users/:id/actions/:action', act_on_user,
          roles: _ADMIN),
      Route('POST', '/api/users/:id/reset_password', reset_password,
          roles: _ADMIN),
      Route('GET', '/api/items', list_items),
      Route('POST', '/api/items', create_item, roles: _ADMIN),
      Route('GET', '/api/items/:id', get_item),
      Route('PUT', '/api/items/:id', update_item, roles: _ADMIN),
      Route('GET', '/api/orders', list_orders),
      Route('POST', '/api/orders', create_order),
      Route('GET', '/api/orders/:id', get_order),
      Route('POST', '/api/orders/:id/actions/:action', act_on_order),
      Route('GET', '/api/queue/board', queue_board),
      Route('GET', '/api/tickets', list_tickets),
      Route('POST', '/api/tickets', create_ticket),
      Route('POST', '/api/tickets/call_next', call_next_ticket,
          roles: _COLLECTOR),
      Route('GET', '/api/tickets/:id', get_ticket),
      Route('POST', '/api/tickets/:id/actions/:action', act_on_ticket),
      Route('GET', '/api/visits', list_visits),
      Route('POST', '/api/visits', create_visit),
      Route('POST', '/api/visits/reorder', reorder_visits, roles: _STAFF),
      Route('GET', '/api/visits/:id', get_visit),
      Route('POST', '/api/visits/:id/actions/:action', act_on_visit),
      Route('GET', '/api/payments', list_payments),
      Route('POST', '/api/payments', create_payment, roles: _COLLECTOR),
      Route('GET', '/api/payments/:id', get_payment),
      Route('POST', '/api/payments/:id/actions/:action', act_on_payment,
          roles: _ADMIN),
      Route('GET', '/api/remittances', list_remittances, roles: _STAFF),
      Route('GET', '/api/remittances/summary', remittance_summary,
          roles: _COLLECTOR),
      Route('POST', '/api/remittances', create_remittance, roles: _COLLECTOR),
      Route('GET', '/api/remittances/:id', get_remittance, roles: _STAFF),
      Route('POST', '/api/remittances/:id/actions/:action', act_on_remittance,
          roles: _ADMIN),
      Route('POST', '/api/uploads', create_upload,
          roles: _STAFF, is_upload: true),
      Route('GET', '/api/uploads/:id', get_upload),
      Route('GET', '/api/notifications', list_notifications),
      Route('POST', '/api/notifications/read_all', read_notifications),
      Route('GET', '/api/admin/dashboard', dashboard, roles: _ADMIN),
      Route('GET', '/api/admin/audit', list_audit, roles: _ADMIN),
      Route('GET', '/api/admin/audit/verify', verify_audit, roles: _ADMIN),
      Route('GET', '/api/admin/settings', get_settings, roles: _ADMIN),
      Route('PUT', '/api/admin/settings', update_settings, roles: _ADMIN),
      Route('GET', '/api/admin/reports/summary', report_summary, roles: _ADMIN),
      Route('GET', '/api/admin/reports/export', export_csv, roles: _ADMIN),
    ];

void run_maintenance(App app) => app.db.transaction(() {
      expire_tickets(app);
      expire_orders(app);
    });
