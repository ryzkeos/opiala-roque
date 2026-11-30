import 'package:queue_shared/queue_shared.dart';

import '../app_core.dart';
import '../errors.dart';
import '../request.dart';
import '../security.dart';
import '../database.dart';

const _MAX_FAILED_LOGINS = 5;
const _LOCK_MINUTES = 15;
final Future<String> _DUMMY_HASH = hash_password('placeholder-password-1');

Row public_user(Row user) => {...user}
  ..remove('password_hash')
  ..remove('failed_logins')
  ..remove('locked_until');

Future<void> require_unique_user(
  App app,
  Map<String, Object?> values, [
  int? own_id,
]) async {
  const LABELS = {
    'username': 'This username is taken',
    'mobile': 'This mobile number is already registered',
    'email': 'This email is already registered',
    'employee_code': 'This employee code is already used',
  };
  final errors = <String, String>{};
  for (final entry in LABELS.entries) {
    final value = values[entry.key];
    if (value == null) continue;
    final found = await app.db.scalar(
      'SELECT COUNT(*) FROM users WHERE ${entry.key} = ? AND id != ?',
      [value, own_id ?? 0],
    );
    if (found > 0) errors[entry.key] = entry.value;
  }
  if (errors.isNotEmpty) {
    throw bad_request('Check the highlighted fields', errors);
  }
}

Map<String, Object?> clean_profile(Map<String, Object?> input) {
  final values = validate_fields(PROFILE_FIELDS, input);
  final email = values['email'] as String?;
  return {...values, 'email': email?.toLowerCase()};
}

Future<int> create_user(
  App app, {
  required Role role,
  required String status,
  required String username,
  required String password,
  required Map<String, Object?> profile,
  Map<String, Object?> staff = const {},
  bool must_change_password = false,
  String? consented_at,
}) async {
  await require_unique_user(app, {...profile, ...staff, 'username': username});
  final id = await app.db.insert('users', {
    ...profile,
    ...staff,
    'role': role.name,
    'status': status,
    'username': username,
    'password_hash': await hash_password(password),
    'must_change_password': must_change_password,
    'consented_at': consented_at,
    'created_at': app.now(),
    'updated_at': app.now(),
  });
  const PREFIXES = {
    Role.admin: 'ADM',
    Role.collector: 'COL',
    Role.payer: 'BYR',
  };
  await app.db.update('users', id, {
    'code': app.make_code(PREFIXES[role]!, id),
  });
  return id;
}

Future<bool> has_admin(App app) async =>
    await app.db.scalar("SELECT COUNT(*) FROM users WHERE role = 'admin'") > 0;

Future<Object?> set_up_admin(Context ctx) async {
  if (await has_admin(ctx.app)) {
    throw conflict('The admin account already exists. Log in instead');
  }
  final credentials = validate_fields(CREDENTIAL_FIELDS, ctx.body);
  final id = await create_user(
    ctx.app,
    role: Role.admin,
    status: 'active',
    username: credentials['username'] as String,
    password: credentials['password'] as String,
    profile: clean_profile(ctx.body),
  );
  await ctx.app.audit(
    id,
    'create',
    'user',
    id,
    to_status: 'active',
    details: {'role': 'admin'},
  );
  return Reply.json({'id': id}, 201);
}

Future<Object?> register(Context ctx) async {
  final credentials = validate_fields(CREDENTIAL_FIELDS, ctx.body);
  final profile = clean_profile(ctx.body);
  if (ctx.body['consent'] != true) {
    throw field_error('consent', 'Accept the privacy notice to continue');
  }
  final id = await create_user(
    ctx.app,
    role: Role.payer,
    status: 'pending',
    username: credentials['username'] as String,
    password: credentials['password'] as String,
    profile: profile,
    consented_at: ctx.app.now(),
  );
  await ctx.app.audit(id, 'register', 'user', id, to_status: 'pending');
  await ctx.app.notify_admins(
    'New Account Request',
    'A buyer account is waiting for review',
    'user',
    id,
  );
  return Reply.json({'status': 'pending'}, 201);
}

Future<Object?> login(Context ctx) async {
  final username = ctx.body['username'];
  final password = ctx.body['password'];
  if (username is! String || password is! String || password.length > 128) {
    throw bad_request('Enter your username and password');
  }
  final user = await ctx.db.first('SELECT * FROM users WHERE username = ?', [
    username.trim().toLowerCase(),
  ]);
  final rejection = ApiError(
    401,
    'bad_credentials',
    'Wrong username or password',
  );
  if (user == null) {
    await verify_password(password, await _DUMMY_HASH);
    throw rejection;
  }
  final id = user['id'] as int;
  final locked_until = user['locked_until'] as String?;
  if (locked_until != null && locked_until.compareTo(ctx.app.now()) > 0) {
    throw ApiError(
      429,
      'locked',
      'Too many failed attempts. Try again in $_LOCK_MINUTES minutes',
    );
  }
  if (!await verify_password(password, user['password_hash'] as String)) {
    final failures = (user['failed_logins'] as int) + 1;
    final should_lock = failures >= _MAX_FAILED_LOGINS;
    await ctx.db.update('users', id, {
      'failed_logins': should_lock ? 0 : failures,
      'locked_until': should_lock
          ? ctx.app
                .clock()
                .add(const Duration(minutes: _LOCK_MINUTES))
                .toIso8601String()
          : null,
    });
    if (should_lock) await ctx.app.audit(id, 'lock', 'user', id);
    throw rejection;
  }
  final status = user['status'] as String;
  if (status != 'active') {
    const MESSAGES = {
      'pending': 'Your account is waiting for admin approval',
      'rejected': 'Your account request was rejected. Contact the shop',
      'suspended': 'Your account is suspended. Contact the shop',
    };
    throw ApiError(403, 'account_$status', MESSAGES[status]!);
  }
  final token = to_hex(random_bytes(32));
  final expires_at = ctx.app
      .clock()
      .add(Duration(hours: ctx.app.config.session_hours))
      .toIso8601String();
  await ctx.db.transaction(() async {
    await ctx.db.run('DELETE FROM sessions WHERE expires_at <= ?', [
      ctx.app.now(),
    ]);
    await ctx.db.insert('sessions', {
      'token_hash': sha256_hex(token),
      'user_id': id,
      'created_at': ctx.app.now(),
      'expires_at': expires_at,
    });
    await ctx.db.update('users', id, {
      'failed_logins': 0,
      'locked_until': null,
      'last_login_at': ctx.app.now(),
    });
    await ctx.app.audit(id, 'login', 'user', id);
  });
  return {
    'token': token,
    'expires_at': expires_at,
    'user': public_user(await ctx.app.require_row('users', id)),
  };
}

Future<Object?> logout(Context ctx) async {
  await ctx.db.run('DELETE FROM sessions WHERE token_hash = ?', [
    ctx.token_hash,
  ]);
  return {'ok': true};
}

Future<Object?> change_password(Context ctx) async {
  final current = ctx.body['current_password'];
  if (current is! String ||
      current.length > 128 ||
      !await verify_password(current, ctx.user!['password_hash'] as String)) {
    throw field_error('current_password', 'The current password is wrong');
  }
  final next = ctx.body['new_password'];
  final error = check_field(CREDENTIAL_FIELDS[1], next);
  if (error != null) throw field_error('new_password', error);
  if (next == current) {
    throw field_error('new_password', 'Use a different password');
  }
  await ctx.db.update('users', ctx.user_id, {
    'password_hash': await hash_password(next as String),
    'must_change_password': false,
    'updated_at': ctx.app.now(),
  });
  await ctx.db.run(
    'DELETE FROM sessions WHERE user_id = ? AND token_hash != ?',
    [ctx.user_id, ctx.token_hash],
  );
  await ctx.app.audit(ctx.user_id, 'change_password', 'user', ctx.user_id);
  return {'ok': true};
}

Object? get_me(Context ctx) => public_user(ctx.user!);

Future<Object?> update_me(Context ctx) async {
  final profile = clean_profile(ctx.body);
  await require_unique_user(ctx.app, profile, ctx.user_id);
  await ctx.db.update('users', ctx.user_id, {
    ...profile,
    'updated_at': ctx.app.now(),
  });
  await ctx.app.audit(
    ctx.user_id,
    'update_profile',
    'user',
    ctx.user_id,
    details: {
      'changed': [
        for (final key in profile.keys)
          if (profile[key] != ctx.user![key]) key,
      ],
    },
  );
  return public_user(await ctx.app.require_row('users', ctx.user_id));
}
