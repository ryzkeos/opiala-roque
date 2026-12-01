import 'package:flutter_test/flutter_test.dart';
import 'package:peso_queue/core/data/fake_array_client.dart';
import 'package:peso_queue/core/data/models.dart';
import 'package:peso_queue/core/errors/app_exception.dart';

Future<AppException> failure(Future<Object?> Function() action) async {
  try {
    await action();
  } on AppException catch (error) {
    return error;
  }
  fail('expected an AppException');
}

void main() {
  late int now;
  late FakeArrayClient client;

  Future<Session> member(String name, String email) {
    return client.sign_up(
      full_name: name,
      email: email,
      mobile: '09171112222',
      password: 'secret123',
    );
  }

  int owner_item({int slot = 1, String series = 'Test Series', int year = 2000}) {
    final owner = client.add_user(full_name: 'Seller', email: 'seller${now++}@x.com');
    return client.add_item(
      owner_id: owner,
      denomination: 'PHP 500',
      slot_index: slot,
      series: series,
      year: year,
    );
  }

  setUp(() {
    now = 1000000;
    client = FakeArrayClient(now: () => now, seeded: false);
  });

  group('accounts', () {
    test('sign up trims and lowercases the email', () async {
      final session = await client.sign_up(
        full_name: ' Ana Lim ',
        email: ' Ana@Mail.COM ',
        mobile: '0917 111 2222',
        password: 'secret123',
      );
      expect(session.user.email, equals('ana@mail.com'));
      expect(session.user.full_name, equals('Ana Lim'));
      expect(session.token.length, greaterThan(20));
    });

    test('sign up rejects bad input with plain messages', () async {
      final name = await failure(() => client.sign_up(full_name: ' ', email: 'a@b.co', mobile: '09171112222', password: 'secret123'));
      expect(name.message, equals('Enter your full name.'));
      final mail = await failure(() => client.sign_up(full_name: 'A', email: 'nope', mobile: '09171112222', password: 'secret123'));
      expect(mail.message, equals('Enter a valid email address.'));
      final phone = await failure(() => client.sign_up(full_name: 'A', email: 'a@b.co', mobile: '12345', password: 'secret123'));
      expect(phone.message, equals('Enter a valid mobile number.'));
      final word = await failure(() => client.sign_up(full_name: 'A', email: 'a@b.co', mobile: '09171112222', password: 'short'));
      expect(word.message, equals('Use a password with at least 8 characters.'));
    });

    test('a taken email returns conflict', () async {
      await member('Ana', 'ana@mail.com');
      final error = await failure(() => member('Ana Two', 'ANA@mail.com'));
      expect(error.code, equals('conflict'));
      expect(error.message, equals('An account with this email already exists.'));
    });

    test('sign in works and a wrong password is unauthorized', () async {
      await member('Ana', 'ana@mail.com');
      final session = await client.sign_in(email: 'ana@mail.com', password: 'secret123');
      expect(session.user.full_name, equals('Ana'));
      final error = await failure(() => client.sign_in(email: 'ana@mail.com', password: 'wrong-pass'));
      expect(error.code, equals('unauthorized'));
      expect(error.message, equals('Wrong email or password.'));
    });

    test('five wrong passwords lock the email for 60 seconds', () async {
      await member('Ana', 'ana@mail.com');
      for (var i = 0; i < 4; i++) {
        final error = await failure(() => client.sign_in(email: 'ana@mail.com', password: 'bad-pass-$i'));
        expect(error.code, equals('unauthorized'));
      }
      final locked = await failure(() => client.sign_in(email: 'ana@mail.com', password: 'bad-pass-x'));
      expect(locked.code, equals('locked'));
      expect(locked.message, equals('Too many tries. Try again in 60 seconds.'));
      final still = await failure(() => client.sign_in(email: 'ana@mail.com', password: 'secret123'));
      expect(still.code, equals('locked'));
      now += 61000;
      final session = await client.sign_in(email: 'ana@mail.com', password: 'secret123');
      expect(session.user.email, equals('ana@mail.com'));
    });

    test('me needs a valid token and tokens expire after 30 days of no use', () async {
      final session = await member('Ana', 'ana@mail.com');
      final user = await client.me(session.token);
      expect(user.id, equals(session.user.id));
      final bad = await failure(() => client.me('nope'));
      expect(bad.code, equals('unauthorized'));
      now += FakeArrayClient.session_millis + 1;
      final old = await failure(() => client.me(session.token));
      expect(old.code, equals('unauthorized'));
    });

    test('sign out ends the session', () async {
      final session = await member('Ana', 'ana@mail.com');
      await client.sign_out(session.token);
      final error = await failure(() => client.me(session.token));
      expect(error.code, equals('unauthorized'));
    });
  });

  group('market', () {
    test('lists only active items of other people, newest first', () async {
      final session = await member('Ana', 'ana@mail.com');
      final mine = client.add_item(owner_id: session.user.id, denomination: 'PHP 20', slot_index: 5, series: 'Mine', year: 1999);
      final first = owner_item(series: 'First');
      final second = owner_item(series: 'Second');
      final gone = owner_item(series: 'Gone');
      client.set_item_status(gone, 'sold');
      final items = await client.list_items(session.token);
      expect(items.map((item) => item.id).toList(), orderedEquals([second, first]));
      expect(items.any((item) => item.id == mine), isFalse);
    });

    test('query matches denomination, series, year and notes', () async {
      final session = await member('Ana', 'ana@mail.com');
      final owner = client.add_user(full_name: 'Seller', email: 's@x.com');
      client.add_item(owner_id: owner, denomination: 'PHP 500', slot_index: 1, series: 'New Design', year: 1987, notes: 'Clean corners');
      client.add_item(owner_id: owner, denomination: '5 Peso', slot_index: 8, series: 'Pilipinas', year: 1995);
      expect((await client.list_items(session.token, query: 'new design')).length, equals(1));
      expect((await client.list_items(session.token, query: '1995')).length, equals(1));
      expect((await client.list_items(session.token, query: 'CORNERS')).length, equals(1));
      expect((await client.list_items(session.token, query: 'php')).length, equals(1));
      expect((await client.list_items(session.token, query: 'zzz')).isEmpty, isTrue);
    });

    test('slot filter, limit and offset work', () async {
      final session = await member('Ana', 'ana@mail.com');
      for (var i = 0; i < 5; i++) {
        owner_item(slot: i < 3 ? 1 : 2, series: 'S$i');
      }
      expect((await client.list_items(session.token, slot_index: 1)).length, equals(3));
      expect((await client.list_items(session.token, limit: 2)).length, equals(2));
      expect((await client.list_items(session.token, limit: 2, offset: 4)).length, equals(1));
      expect((await client.list_items(session.token, limit: 500)).length, equals(5));
    });

    test('get_item reports the line and hides unavailable items', () async {
      final session = await member('Ana', 'ana@mail.com');
      final item = owner_item();
      final detail = await client.get_item(session.token, item);
      expect(detail.line.length, equals(0));
      expect(detail.line.my_entry, isNull);
      client.set_item_status(item, 'sold');
      final gone = await failure(() => client.get_item(session.token, item));
      expect(gone.code, equals('item_unavailable'));
      final missing = await failure(() => client.get_item(session.token, 999));
      expect(missing.code, equals('not_found'));
    });
  });

  group('lines', () {
    test('the first person in a free line gets the turn for 24 hours', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final item = owner_item();
      final line = await client.join_line(ana.token, item);
      expect(line.length, equals(1));
      expect(line.position, equals(1));
      expect(line.my_entry!.status, equals(EntryStatus.turn));
      expect(line.my_entry!.turn_at, equals(now));
      expect(line.my_entry!.turn_until, equals(now + 24 * 3600 * 1000));
      expect(line.turn_hours, equals(24));
    });

    test('later people wait in first come order', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final ben = await member('Ben', 'ben@mail.com');
      final cara = await member('Cara', 'cara@mail.com');
      final item = owner_item();
      await client.join_line(ana.token, item);
      final b = await client.join_line(ben.token, item);
      final c = await client.join_line(cara.token, item);
      expect(b.position, equals(2));
      expect(b.my_entry!.status, equals(EntryStatus.waiting));
      expect(c.position, equals(3));
      expect(c.length, equals(3));
    });

    test('leaving gives the turn to the next person', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final ben = await member('Ben', 'ben@mail.com');
      final item = owner_item();
      await client.join_line(ana.token, item);
      await client.join_line(ben.token, item);
      final after = await client.leave_line(ana.token, item);
      expect(after.my_entry, isNull);
      expect(after.length, equals(1));
      final ben_line = (await client.get_item(ben.token, item)).line;
      expect(ben_line.my_entry!.status, equals(EntryStatus.turn));
      expect(ben_line.position, equals(1));
    });

    test('leaving a line you are not in fails', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final item = owner_item();
      final error = await failure(() => client.leave_line(ana.token, item));
      expect(error.code, equals('not_in_line'));
    });

    test('joining twice, your own item and a sold item are refused', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final item = owner_item();
      await client.join_line(ana.token, item);
      final twice = await failure(() => client.join_line(ana.token, item));
      expect(twice.code, equals('already_in_line'));
      final mine = client.add_item(owner_id: ana.user.id, denomination: 'PHP 20', slot_index: 5, series: 'Mine', year: 1999);
      final own = await failure(() => client.join_line(ana.token, mine));
      expect(own.code, equals('own_item'));
      final other = owner_item(series: 'Other');
      client.set_item_status(other, 'sold');
      final sold = await failure(() => client.join_line(ana.token, other));
      expect(sold.code, equals('item_unavailable'));
    });

    test('an expired turn passes to the next person', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final ben = await member('Ben', 'ben@mail.com');
      final item = owner_item();
      await client.join_line(ana.token, item);
      await client.join_line(ben.token, item);
      now += 24 * 3600 * 1000 + 1;
      final ben_line = (await client.get_item(ben.token, item)).line;
      expect(ben_line.my_entry!.status, equals(EntryStatus.turn));
      expect(ben_line.length, equals(1));
      final ana_line = (await client.get_item(ana.token, item)).line;
      expect(ana_line.my_entry, isNull);
      expect(await client.my_lines(ana.token), isEmpty);
    });

    test('a pending order stops the next turn until it is released', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final ben = await member('Ben', 'ben@mail.com');
      final item = owner_item();
      client.hold_order(item);
      await client.join_line(ana.token, item);
      final held = (await client.get_item(ana.token, item)).line;
      expect(held.my_entry!.status, equals(EntryStatus.waiting));
      await client.join_line(ben.token, item);
      client.release_order(item);
      final freed = (await client.get_item(ana.token, item)).line;
      expect(freed.my_entry!.status, equals(EntryStatus.turn));
      final waiting = (await client.get_item(ben.token, item)).line;
      expect(waiting.my_entry!.status, equals(EntryStatus.waiting));
    });

    test('availing keeps the entry and a sold item closes the line', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final ben = await member('Ben', 'ben@mail.com');
      final item = owner_item();
      await client.join_line(ana.token, item);
      await client.join_line(ben.token, item);
      client.mark_availed(item, ana.user.id);
      final mine = await client.my_lines(ana.token);
      expect(mine.single.entry.status, equals(EntryStatus.availed));
      expect(mine.single.position, isNull);
      client.set_item_status(item, 'sold');
      expect(await client.my_lines(ana.token), isEmpty);
      expect(await client.my_lines(ben.token), isEmpty);
    });

    test('owning the same series and year blocks joining', () async {
      final ana = await member('Ana', 'ana@mail.com');
      client.add_item(owner_id: ana.user.id, denomination: 'PHP 500', slot_index: 1, series: 'Test Series', year: 2000);
      final item = owner_item(series: 'test series', year: 2000);
      final error = await failure(() => client.join_line(ana.token, item));
      expect(error.code, equals('item_unavailable'));
      expect(error.message, equals('You already own this series and year, so you cannot avail it.'));
    });

    test('a full slot blocks joining', () async {
      final ana = await member('Ana', 'ana@mail.com');
      for (var i = 0; i < 6; i++) {
        client.add_item(owner_id: ana.user.id, denomination: 'PHP 500', slot_index: 1, series: 'Own $i', year: 1990 + i);
      }
      final item = owner_item(series: 'Fresh', year: 2020);
      final error = await failure(() => client.join_line(ana.token, item));
      expect(error.message, equals('Your PHP 500 Bill slot is full. Make room first.'));
    });

    test('my_lines lists live and availed entries by join time with positions', () async {
      final ana = await member('Ana', 'ana@mail.com');
      final ben = await member('Ben', 'ben@mail.com');
      final first = owner_item(series: 'First');
      final second = owner_item(series: 'Second');
      await client.join_line(ben.token, second);
      now += 1000;
      await client.join_line(ana.token, first);
      now += 1000;
      await client.join_line(ana.token, second);
      final lines = await client.my_lines(ana.token);
      expect(lines.map((line) => line.item.id).toList(), orderedEquals([first, second]));
      expect(lines[0].position, equals(1));
      expect(lines[0].entry.status, equals(EntryStatus.turn));
      expect(lines[1].position, equals(2));
      expect(lines[1].entry.status, equals(EntryStatus.waiting));
      expect(lines[1].item.line_length, equals(2));
    });

    test('every call with a bad token is unauthorized', () async {
      final item = owner_item();
      for (final action in <Future<Object?> Function()>[
        () => client.list_items('x'),
        () => client.get_item('x', item),
        () => client.join_line('x', item),
        () => client.leave_line('x', item),
        () => client.my_lines('x'),
      ]) {
        final error = await failure(action);
        expect(error.code, equals('unauthorized'));
      }
    });
  });
}
