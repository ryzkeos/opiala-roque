import 'dart:io';

import 'package:queue_shared/queue_shared.dart';

import '../errors.dart';
import '../request.dart';
import '../security.dart';

String? _detect_type(List<int> bytes) {
  bool starts_with(List<int> magic) =>
      bytes.length > magic.length &&
      Iterable<int>.generate(magic.length).every((i) => bytes[i] == magic[i]);
  if (starts_with([0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (starts_with([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return 'image/png';
  }
  return null;
}

Future<Object?> create_upload(Context ctx) async {
  final purpose = ctx.query['purpose'];
  final allowed =
      (purpose == 'item_photo' && ctx.role == Role.admin) ||
      (purpose == 'payment_proof' && ctx.role == Role.collector);
  if (!allowed) throw forbidden();
  final content_type = _detect_type(ctx.raw);
  if (content_type == null) throw bad_request('Use a JPG or PNG photo');
  final extension = content_type == 'image/png' ? 'png' : 'jpg';
  final file_name = '${to_hex(random_bytes(16))}.$extension';
  Directory(ctx.app.config.upload_dir).createSync(recursive: true);
  File('${ctx.app.config.upload_dir}/$file_name').writeAsBytesSync(ctx.raw);
  final id = await ctx.db.insert('uploads', {
    'owner_id': ctx.user_id,
    'purpose': purpose,
    'file_name': file_name,
    'content_type': content_type,
    'size_bytes': ctx.raw.length,
    'created_at': ctx.app.now(),
  });
  return Reply.json({'id': id}, 201);
}

Future<Object?> get_upload(Context ctx) async {
  final upload = await ctx.app.require_row('uploads', ctx.id);
  if (upload['purpose'] == 'payment_proof' &&
      ctx.role != Role.admin &&
      upload['owner_id'] != ctx.user_id) {
    throw not_found();
  }
  final file = File('${ctx.app.config.upload_dir}/${upload['file_name']}');
  if (!file.existsSync()) throw not_found('Photo not found');
  return Reply.file(file.readAsBytesSync(), upload['content_type'] as String);
}
