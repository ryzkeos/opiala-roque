import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:peso_stack/core/data/array_client.dart';
import 'package:peso_stack/core/data/array_exception.dart';

void main() {
  late List<String> methods;
  late List<Map<String, dynamic>> requests;

  ArrayClient client_for(String answer) {
    methods = [];
    requests = [];
    return ArrayClient(
      transport: (method, request) async {
        methods.add(method);
        requests.add(jsonDecode(request) as Map<String, dynamic>);
        return answer;
      },
    );
  }

  test('ping reads the version without a token', () async {
    final client = client_for('{"ok":true,"data":{"version":2}}');
    expect(await client.ping(), 2);
    expect(methods, ['ping']);
    expect(requests.single.containsKey('token'), isFalse);
  });

  test('sign in keeps the token and returns the user', () async {
    final client = client_for(
      '{"ok":true,"data":{"token":"abc","user":{"id":4,"full_name":"Juan","email":"j@m.com","mobile":"09171234567"}}}',
    );
    final user = await client.sign_in(' j@m.com ', 'secret-pass');
    expect(user.full_name, 'Juan');
    expect(client.token, 'abc');
    expect(requests.single['email'], 'j@m.com');
    expect(requests.single.containsKey('token'), isFalse);
  });

  test('authorized calls add the token and the request fields', () async {
    final client = client_for('{"ok":true,"data":{"collectors":[],"total":0}}')
      ..token = 'tok';
    await client.list_collectors(query: ' mar ', limit: 10, offset: 20);
    expect(methods.single, 'list_collectors');
    expect(requests.single['token'], 'tok');
    expect(requests.single['query'], 'mar');
    expect(requests.single['limit'], 10);
    expect(requests.single['offset'], 20);
  });

  test('an empty query is left out of the request', () async {
    final client = client_for('{"ok":true,"data":{"collectors":[],"total":0}}')
      ..token = 'tok';
    await client.list_collectors();
    expect(requests.single.containsKey('query'), isFalse);
  });

  test('an authorized call without a token fails before any request', () async {
    final client = client_for('{"ok":true,"data":{}}');
    await expectLater(
      client.get_collection(1),
      throwsA(
        isA<ArrayException>().having((error) => error.code, 'code', 'unauthorized'),
      ),
    );
    expect(methods, isEmpty);
  });

  test('a failed answer becomes an exception with code and message', () async {
    final client = client_for(
      '{"ok":false,"error":{"code":"not_found","message":"No such collector."}}',
    )..token = 'tok';
    await expectLater(
      client.get_collection(9),
      throwsA(
        isA<ArrayException>()
            .having((error) => error.code, 'code', 'not_found')
            .having((error) => error.message, 'message', 'No such collector.'),
      ),
    );
  });

  test('an unreadable answer is reported, not thrown raw', () async {
    final client = client_for('not json')..token = 'tok';
    await expectLater(
      client.me(),
      throwsA(
        isA<ArrayException>().having((error) => error.code, 'code', 'bad_response'),
      ),
    );
  });

  test('get_slot sends the owner and the slot index', () async {
    final client = client_for(
      '{"ok":true,"data":{"slot":{"slot_index":2,"denomination":"PHP 200","cell_count":6,"filled":0,"listed":0},"cells":[]}}',
    )..token = 'tok';
    final view = await client.get_slot(3, 2);
    expect(requests.single['user_id'], 3);
    expect(requests.single['slot_index'], 2);
    expect(view.slot.denomination, 'PHP 200');
  });

  test('sign out clears the token even when the call fails', () async {
    final client = client_for('{"ok":false,"error":{"code":"x","message":"m"}}')
      ..token = 'tok';
    await expectLater(client.sign_out(), throwsA(isA<ArrayException>()));
    expect(client.token, isNull);
  });
}
