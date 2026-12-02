import 'package:flutter_test/flutter_test.dart';
import 'package:peso_stack/core/data/models.dart';

void main() {
  test('user parses every contract field', () {
    final user = AppUser.from_json({
      'id': 4,
      'full_name': 'Juan Dela Cruz',
      'email': 'j@m.com',
      'mobile': '09171234567',
      'avatar': 'v2',
      'has_avatar': true,
    });
    expect(user.id, 4);
    expect(user.full_name, 'Juan Dela Cruz');
    expect(user.avatar, 'v2');
    expect(user.has_avatar, isTrue);
  });

  test('bad fields read as empty values and do not throw', () {
    final user = AppUser.from_json({'id': 'x', 'avatar': ''});
    expect(user.id, 0);
    expect(user.full_name, '');
    expect(user.avatar, isNull);
    expect(user.has_avatar, isFalse);
  });
}
