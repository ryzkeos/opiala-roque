import 'package:queue_shared/queue_shared.dart';

import '../errors.dart';
import '../request.dart';
import '../database.dart';

const _SELECT =
    'i.*, i.quantity_total - i.quantity_reserved - i.quantity_sold AS quantity_available';

Row _visible(Context ctx, Row item) {
  if (ctx.role == Role.admin) return item;
  return {...item}
    ..remove('acquisition_cost_centavos')
    ..remove('provenance')
    ..remove('created_by');
}

Future<Object?> list_items(Context ctx) async {
  final where = <String>[];
  final params = <Object?>[];
  if (ctx.role != Role.admin) {
    where.add("i.status = 'available'");
  } else if (ctx.query['status'] != null) {
    where.add('i.status = ?');
    params.add(ctx.query['status']);
  }
  if (ctx.query['category'] != null) {
    where.add('i.category = ?');
    params.add(ctx.query['category']);
  }
  final result = await paginate(
    ctx,
    select: _SELECT,
    from: 'items i',
    where: where,
    params: params,
    search_columns: ['i.sku', 'i.name', 'i.country', 'i.denomination'],
    order_by: 'i.id DESC',
  );
  return {
    ...result,
    'items': [
      for (final row in result['items'] as List<Row>) _visible(ctx, row),
    ],
  };
}

Future<Object?> get_item(Context ctx) async {
  final item = await ctx.db.first(
    'SELECT $_SELECT FROM items i WHERE i.id = ?',
    [ctx.id],
  );
  if (item == null ||
      (ctx.role == Role.payer && item['status'] != 'available')) {
    throw not_found();
  }
  return {
    ..._visible(ctx, item),
    'price_history': await ctx.db.query(
      'SELECT price_centavos, created_at FROM item_price_history WHERE item_id = ? ORDER BY id',
      [ctx.id],
    ),
    if (ctx.role == Role.admin)
      'history': await ctx.app.history('item', ctx.id),
  };
}

Future<Map<String, Object?>> _read_item(Context ctx, [int? own_id]) async {
  final values = validate_fields(ITEM_FIELDS, ctx.body);
  values['sku'] = (values['sku'] as String).toUpperCase();
  if (await ctx.db.scalar(
        'SELECT COUNT(*) FROM items WHERE sku = ? AND id != ?',
        [values['sku'], own_id ?? 0],
      ) >
      0) {
    throw field_error('sku', 'This item code is already used');
  }
  for (final key in ['front_photo_id', 'back_photo_id']) {
    final upload_id = ctx.optional_int(key);
    if (upload_id != null &&
        await ctx.db.scalar(
              "SELECT COUNT(*) FROM uploads WHERE id = ? AND purpose = 'item_photo'",
              [upload_id],
            ) ==
            0) {
      throw field_error(key, 'Upload the photo again');
    }
    values[key] = upload_id;
  }
  return values;
}

Future<void> _record_price(Context ctx, int item_id, int price) async {
  await ctx.db.insert('item_price_history', {
    'item_id': item_id,
    'price_centavos': price,
    'changed_by': ctx.user_id,
    'created_at': ctx.app.now(),
  });
}

Future<Object?> create_item(Context ctx) async {
  final values = await _read_item(ctx);
  final id = await ctx.db.insert('items', {
    ...values,
    'created_by': ctx.user_id,
    'created_at': ctx.app.now(),
    'updated_at': ctx.app.now(),
  });
  await _record_price(ctx, id, values['price_centavos'] as int);
  await ctx.app.audit(
    ctx.user_id,
    'create',
    'item',
    id,
    to_status: values['status'] as String,
  );
  return Reply.json({'id': id}, 201);
}

Future<Object?> update_item(Context ctx) async {
  final item = await ctx.app.require_row('items', ctx.id);
  final values = await _read_item(ctx, ctx.id);
  final committed =
      (item['quantity_reserved'] as int) + (item['quantity_sold'] as int);
  if ((values['quantity_total'] as int) < committed) {
    throw field_error(
      'quantity_total',
      '$committed are already reserved or sold',
    );
  }
  if (values['status'] == 'archived' && item['quantity_reserved'] as int > 0) {
    throw field_error('status', 'Close the open orders before archiving');
  }
  await ctx.db.update('items', ctx.id, {
    ...values,
    'updated_at': ctx.app.now(),
  });
  if (values['price_centavos'] != item['price_centavos']) {
    await _record_price(ctx, ctx.id, values['price_centavos'] as int);
  }
  await ctx.app.audit(
    ctx.user_id,
    'update',
    'item',
    ctx.id,
    from_status: item['status'] as String,
    to_status: values['status'] as String,
    details: {
      'changed': [
        for (final key in values.keys)
          if (values[key] != item[key]) key,
      ],
    },
  );
  return await get_item(ctx);
}
