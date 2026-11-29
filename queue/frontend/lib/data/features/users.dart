import 'package:queue_shared/queue_shared.dart';

import '../errors.dart';
import '../request.dart';
import '../security.dart';
import 'auth.dart';

const _SUMMARY =
    "u.id, u.code, u.role, u.status, u.first_name, u.middle_name, "
    'u.last_name, u.suffix, u.mobile, u.email, u.address_line, u.barangay, '
    'u.city, u.province, u.landmark, u.preferred_contact, u.created_at';

Future<Object?> list_users(Context ctx) async {
  final where = <String>[];
  final params = <Object?>[];
  if (ctx.role == Role.collector) {
    where.add("u.role = 'payer' AND u.status = 'active'");
  } else {
    for (final key in ['role', 'status']) {
      if (ctx.query[key] != null) {
        where.add('u.$key = ?');
        params.add(ctx.query[key]);
      }
    }
  }
  return await paginate(
    ctx,
    select: _SUMMARY,
    from: 'users u',
    where: where,
    params: params,
    search_columns: [
      'u.code',
      "u.first_name || ' ' || u.last_name",
      'u.mobile',
    ],
    order_by: 'u.id DESC',
  );
}

Future<Object?> get_user(Context ctx) async {
  final user = await ctx.app.require_row('users', ctx.id);
  return {
    ...public_user(user),
    'stats': {
      'open_orders': await ctx.db.scalar(
        "SELECT COUNT(*) FROM orders WHERE buyer_id = ? AND status IN ('pending','approved','paid')",
        [ctx.id],
      ),
      'total_paid_centavos': await ctx.db.scalar(
        'SELECT COALESCE(SUM(amount_centavos), 0) FROM transactions WHERE buyer_id = ?',
        [ctx.id],
      ),
      'balance_centavos': await ctx.db.scalar(
        'SELECT COALESCE(SUM(o.total_centavos - COALESCE((SELECT SUM(t.amount_centavos) '
        'FROM transactions t WHERE t.order_id = o.id), 0)), 0) '
        "FROM orders o WHERE o.buyer_id = ? AND o.status = 'approved'",
        [ctx.id],
      ),
      'no_show_count': await ctx.db.scalar(
        "SELECT COUNT(*) FROM tickets WHERE buyer_id = ? AND status = 'no_show'",
        [ctx.id],
      ),
    },
    'history': await ctx.app.history('user', ctx.id),
  };
}

Future<Object?> create_staff_or_buyer(Context ctx) async {
  final role_name = ctx.body['role'];
  if (!Role.values.any((r) => r.name == role_name)) {
    throw field_error('role', 'Choose from the list');
  }
  final role = Role.values.byName(role_name as String);
  final credentials = validate_fields(CREDENTIAL_FIELDS, ctx.body);
  final staff = role == Role.payer
      ? <String, Object?>{}
      : validate_fields(STAFF_FIELDS, ctx.body);
  if (role == Role.payer && ctx.body['consent'] != true) {
    throw field_error('consent', 'Confirm the buyer accepted the notice');
  }
  final id = await create_user(
    ctx.app,
    role: role,
    status: 'active',
    username: credentials['username'] as String,
    password: credentials['password'] as String,
    profile: clean_profile(ctx.body),
    staff: staff,
    must_change_password: true,
    consented_at: role == Role.payer ? ctx.app.now() : null,
  );
  await ctx.app.audit(
    ctx.user_id,
    'create',
    'user',
    id,
    to_status: 'active',
    details: {'role': role.name},
  );
  return Reply.json(public_user(await ctx.app.require_row('users', id)), 201);
}

Future<Object?> update_user(Context ctx) async {
  final user = await ctx.app.require_row('users', ctx.id);
  final values = {
    ...clean_profile(ctx.body),
    if (user['role'] != 'payer') ...validate_fields(STAFF_FIELDS, ctx.body),
  };
  await require_unique_user(ctx.app, values, ctx.id);
  await ctx.db.update('users', ctx.id, {
    ...values,
    'updated_at': ctx.app.now(),
  });
  await ctx.app.audit(
    ctx.user_id,
    'update',
    'user',
    ctx.id,
    details: {
      'changed': [
        for (final key in values.keys)
          if (values[key] != user[key]) key,
      ],
    },
  );
  return await get_user(ctx);
}

Future<Object?> act_on_user(Context ctx) async {
  final user = await ctx.app.require_row('users', ctx.id);
  final status = user['status'] as String;
  final transition = require_transition(
    ctx,
    ACCOUNT_FLOW,
    ctx.params['action']!,
    status,
  );
  if (ctx.id == ctx.user_id) {
    throw conflict('You cannot change your own account status');
  }
  final reason = read_reason(ctx, transition);
  await ctx.db.update('users', ctx.id, {
    'status': transition.to,
    'status_reason': reason,
    'reviewed_by': ctx.user_id,
    'reviewed_at': ctx.app.now(),
    'updated_at': ctx.app.now(),
  });
  if (transition.to != 'active') {
    await ctx.db.run('DELETE FROM sessions WHERE user_id = ?', [ctx.id]);
    if (user['role'] == 'collector') await _release_collector_work(ctx);
  }
  await ctx.app.audit(
    ctx.user_id,
    transition.action,
    'user',
    ctx.id,
    from_status: status,
    to_status: transition.to,
    details: reason == null ? null : {'reason': reason},
  );
  await ctx.app.notify(
    ctx.id,
    'Account ${label_of(transition.to)}',
    reason ?? 'Your account status changed',
    'user',
    ctx.id,
  );
  return await get_user(ctx);
}

Future<void> _release_collector_work(Context ctx) async {
  final now = ctx.app.now();
  for (final visit in await ctx.db.query(
    "SELECT id, status FROM visits WHERE collector_id = ? AND status IN ('scheduled','on_the_way','not_home')",
    [ctx.id],
  )) {
    await ctx.db.update('visits', visit['id'] as int, {
      'status': 'pending',
      'collector_id': null,
      'sequence': null,
      'updated_at': now,
    });
    await ctx.app.audit(
      ctx.user_id,
      'unassign',
      'visit',
      visit['id'] as int,
      from_status: visit['status'] as String,
      to_status: 'pending',
    );
  }
  for (final ticket in await ctx.db.query(
    "SELECT id, status FROM tickets WHERE served_by = ? AND status IN ('called','serving')",
    [ctx.id],
  )) {
    await ctx.db.update('tickets', ticket['id'] as int, {
      'status': 'waiting',
      'served_by': null,
      'updated_at': now,
    });
    await ctx.app.audit(
      ctx.user_id,
      'unassign',
      'ticket',
      ticket['id'] as int,
      from_status: ticket['status'] as String,
      to_status: 'waiting',
    );
  }
}

Future<Object?> reset_password(Context ctx) async {
  await ctx.app.require_row('users', ctx.id);
  if (ctx.id == ctx.user_id) {
    throw conflict('Use Change Password for your own account');
  }
  final password = ctx.body['password'];
  final error = check_field(CREDENTIAL_FIELDS[1], password);
  if (error != null) throw field_error('password', error);
  await ctx.db.update('users', ctx.id, {
    'password_hash': await hash_password(password as String),
    'must_change_password': true,
    'failed_logins': 0,
    'locked_until': null,
    'updated_at': ctx.app.now(),
  });
  await ctx.db.run('DELETE FROM sessions WHERE user_id = ?', [ctx.id]);
  await ctx.app.audit(ctx.user_id, 'reset_password', 'user', ctx.id);
  return {'ok': true};
}
