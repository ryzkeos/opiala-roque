import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:peso_queue/core/data/models.dart';
import 'package:peso_queue/core/data/provider_array_client.dart';
import 'package:peso_queue/core/errors/app_exception.dart';

const _item = {
  'id': 7,
  'owner_id': 2,
  'owner_name': 'Maria Santos',
  'denomination': 'PHP 500',
  'slot_index': 1,
  'series': 'New Design',
  'year': 1987,
  'condition': 'Uncirculated',
  'price': 4500,
  'offer': 'sale',
  'serial': '',
  'notes': '',
  'is_rare': false,
  'line_length': 3,
  'has_front_photo': true,
  'has_back_photo': false,
};

ProviderArrayClient _client(
  Map<String, Object?> Function(String method, Map<String, dynamic> body) reply,
  List<String> calls,
) {
  return ProviderArrayClient(
    transport: (method, request) async {
      calls.add(method);
      return jsonEncode(reply(method, jsonDecode(request) as Map<String, dynamic>));
    },
  );
}

void main() {
  test('ping reads the version', () async {
    final client = _client((m, b) => {'ok': true, 'data': {'version': 1}}, []);
    expect(await client.ping(), 1);
  });

  test('sign in sends trimmed email and returns a session', () async {
    Map<String, dynamic>? sent;
    final client = _client((m, b) {
      sent = b;
      return {
        'ok': true,
        'data': {
          'token': 'abc',
          'user': {'id': 1, 'full_name': 'Ana', 'email': 'a@b.c', 'mobile': '0917'},
        },
      };
    }, []);
    final session = await client.sign_in(email: ' a@b.c ', password: 'pw');
    expect(sent!['email'], 'a@b.c');
    expect(session.token, 'abc');
    expect(session.user.full_name, 'Ana');
  });

  test('error response becomes an AppException with the code', () async {
    final client = _client((m, b) => {
      'ok': false,
      'error': {'code': 'already_in_line', 'message': 'You are already in line.'},
    }, []);
    await expectLater(
      client.join_line('t', 7),
      throwsA(
        isA<AppException>()
            .having((e) => e.code, 'code', 'already_in_line')
            .having((e) => e.message, 'message', 'You are already in line.'),
      ),
    );
  });

  test('unreadable answer is reported', () async {
    final client = ProviderArrayClient(transport: (m, r) async => 'nope');
    await expectLater(
      client.ping(),
      throwsA(isA<AppException>().having((e) => e.code, 'code', 'bad_response')),
    );
  });

  test('list items sends the token, query and paging', () async {
    Map<String, dynamic>? sent;
    final client = _client((m, b) {
      sent = b;
      return {
        'ok': true,
        'data': {'items': [_item]},
      };
    }, []);
    final items = await client.list_items('tok', query: 'peso', limit: 50);
    expect(sent!['token'], 'tok');
    expect(sent!['query'], 'peso');
    expect(sent!['limit'], 50);
    expect(items.single.line_length, 3);
  });

  test('join line reads the line info', () async {
    final client = _client((m, b) => {
      'ok': true,
      'data': {
        'line': {
          'length': 3,
          'position': 3,
          'turn_hours': 24,
          'my_entry': {
            'id': 11,
            'item_id': 7,
            'status': 'waiting',
            'joined_at': 1,
          },
        },
      },
    }, []);
    final line = await client.join_line('t', 7);
    expect(line.length, 3);
    expect(line.position, 3);
    expect(line.is_waiting, true);
  });

  test('my lines reads entries with their items', () async {
    final client = _client((m, b) => {
      'ok': true,
      'data': {
        'entries': [
          {
            'id': 11,
            'item_id': 7,
            'status': 'turn',
            'joined_at': 1,
            'turn_at': 2,
            'turn_until': 99,
            'position': 1,
            'item': _item,
          },
        ],
      },
    }, []);
    final lines = await client.my_lines('t');
    expect(lines.single.entry.status, EntryStatus.turn);
    expect(lines.single.entry.turn_until, 99);
    expect(lines.single.item.owner_name, 'Maria Santos');
  });

  test('owner lines reads buyers per item', () async {
    final client = _client((m, b) => {
      'ok': true,
      'data': {
        'lines': [
          {
            'item': _item,
            'entries': [
              {
                'id': 1,
                'item_id': 7,
                'status': 'turn',
                'joined_at': 1,
                'person_name': 'Ben',
                'position': 1,
              },
              {
                'id': 2,
                'item_id': 7,
                'status': 'waiting',
                'joined_at': 2,
                'person_name': 'Cara',
                'position': 2,
              },
              {
                'id': 3,
                'item_id': 7,
                'status': 'availed',
                'joined_at': 0,
                'person_name': 'Dan',
                'position': null,
              },
            ],
          },
        ],
      },
    }, []);
    final lines = await client.owner_lines('t');
    expect(lines.single.entries.length, 3);
    expect(lines.single.live_count, 2);
    expect(lines.single.entries.last.position, isNull);
  });
}
