import 'package:flutter_test/flutter_test.dart';
import 'package:peso_collector/core/data/slots.dart';
import 'package:peso_collector/core/format/format_utils.dart';
import 'package:peso_collector/core/security/password_hasher.dart';

void main() {
  test('format_php groups thousands', () {
    expect(format_php(4500), 'PHP 4,500');
    expect(format_php(950), 'PHP 950');
    expect(format_php(1250000), 'PHP 1,250,000');
  });

  test('format_compact_php shortens large amounts', () {
    expect(format_compact_php(12400), 'PHP 12.4k');
    expect(format_compact_php(3000), 'PHP 3k');
    expect(format_compact_php(300), 'PHP 300');
  });

  test('short_name keeps first name and last initial', () {
    expect(short_name('Juan Dela Cruz'), 'Juan C.');
    expect(short_name('Liza'), 'Liza');
    expect(short_name('   '), 'User');
  });

  test('password hash verifies only the right password', () {
    final salt = PasswordHasher.new_salt();
    final hash = PasswordHasher.hash('secret-pass', salt);
    expect(PasswordHasher.verify('secret-pass', salt, hash), isTrue);
    expect(PasswordHasher.verify('wrong-pass', salt, hash), isFalse);
    expect(PasswordHasher.new_salt(), isNot(salt));
  });

  test('slots cover bills, coins and special slots', () {
    expect(Slots.all.length, 12);
    expect(Slots.index_of('PHP 500'), 1);
    expect(Slots.all[6].is_coin, isTrue);
    expect(Slots.all[1].title, 'PHP 500 bill');
  });
}
