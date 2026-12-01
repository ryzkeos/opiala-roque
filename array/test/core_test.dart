import 'package:flutter_test/flutter_test.dart';
import 'package:peso_collector/core/data/line_repository.dart';
import 'package:peso_collector/core/data/models.dart';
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
    expect(Slots.all[1].title, 'PHP 500 Bill');
    expect(Slots.all[11].title, 'Error / Misprint');
  });

  test('array has fixed cells per slot', () {
    expect(Slots.total_cells, 84);
    expect(Slots.all[1].cell_count, 6);
    expect(Slots.all[7].cell_count, 6);
    expect(Slots.all[10].cell_count, 12);
    expect(Slots.is_valid_cell(1, 5), isTrue);
    expect(Slots.is_valid_cell(1, 6), isFalse);
    expect(Slots.is_valid_cell(12, 0), isFalse);
    expect(Slots.all[10].has_series_options, isFalse);
    expect(Slots.all[1].has_series_options, isTrue);
    expect(Slots.cell_key(2, 4), 204);
  });

  test('series match maps old free text to a position', () {
    expect(Slots.series_match(1, 'New Design Series'), 3);
    expect(Slots.series_match(6, 'bsp'), 3);
    expect(Slots.series_match(1, ''), -1);
    expect(Slots.series_match(10, 'Anything'), -1);
  });

  test('format_price shows swap for zero', () {
    expect(format_price(0), 'For Swap');
    expect(format_price(4500), 'PHP 4,500');
  });

  test('title case keeps minor words lower and acronyms intact', () {
    expect(title_case('mark as sold'), 'Mark as Sold');
    expect(title_case('log in'), 'Log In');
    expect(title_case('PHP 500 bill'), 'PHP 500 Bill');
    expect(title_case('remove from wishlist'), 'Remove from Wishlist');
    expect(title_case('error / misprint'), 'Error / Misprint');
  });

  test('compact amount drops the currency prefix', () {
    expect(format_compact_amount(950), '950');
    expect(format_compact_amount(12000), '12k');
    expect(format_compact_amount(4500), '4.5k');
  });

  test('password hash matches the fixed vector shared with the provider', () {
    expect(
      PasswordHasher.hash('secret-pass', 'c2FsdHNhbHRzYWx0c2E='),
      'sJng3IqH2G1pPPSzZt6LxMFhkxIZb0oYIBlj6pCAKug=',
    );
  });

  test('line entry reads a row and knows when it is live', () {
    final entry = LineEntry.fromMap({
      'seq': 7,
      'listing_id': 3,
      'user_id': 2,
      'status': 'turn',
      'joined_at': 1000,
      'turn_at': 2000,
      'turn_until': 3000,
    });
    expect(entry.status, LineStatus.turn);
    expect(entry.is_live, isTrue);
    expect(entry.turn_until, 3000);
    final done = LineEntry.fromMap({
      'seq': 8,
      'listing_id': 3,
      'user_id': 2,
      'status': 'availed',
      'joined_at': 1000,
      'turn_at': null,
      'turn_until': null,
    });
    expect(done.is_live, isFalse);
    expect(done.turn_at, isNull);
  });

  test('line rules keep a 24 hour turn and a clear block message', () {
    expect(LineRepository.turn_hours, 24);
    expect(
      LineRepository.line_block_message,
      'Someone is ahead of you in line. Join the line in Peso Queue.',
    );
    expect(LineStatus.values.length, 7);
  });

  test('collection counts match filled, listed, sold, rare and slot totals', () {
    Listing item({
      required int id,
      required int slot_index,
      required ListingStatus status,
      bool is_rare = false,
    }) {
      return Listing(
        id: id,
        seller_id: 1,
        seller_name: 'Juan Dela Cruz',
        seller_sales: 1,
        denomination: Slots.all[slot_index].label,
        slot_index: slot_index,
        series_index: 0,
        year: 2020,
        series: 'New Generation',
        condition: 'Uncirculated',
        price: status == ListingStatus.collected ? 0 : 1000,
        offer: ListingOffer.sale,
        serial: '',
        notes: '',
        is_rare: is_rare,
        status: status,
        views: 0,
        saved_count: 0,
        buyer_count: 0,
        front_photo: null,
        back_photo: null,
        reserved_by: null,
      );
    }

    final counts = CollectionCounts.from_listings([
      item(id: 1, slot_index: 1, status: ListingStatus.collected, is_rare: true),
      item(id: 2, slot_index: 1, status: ListingStatus.active),
      item(id: 3, slot_index: 10, status: ListingStatus.active, is_rare: true),
      item(id: 4, slot_index: 1, status: ListingStatus.sold, is_rare: true),
    ]);

    expect(counts.total_cells, 84);
    expect(counts.filled_cells, 3);
    expect(counts.collected, 1);
    expect(counts.listed, 2);
    expect(counts.sold, 1);
    expect(counts.rare, 2);
    expect(counts.slots.length, 12);
    expect(counts.slots[1].denomination, 'PHP 500');
    expect(counts.slots[1].cell_count, 6);
    expect(counts.slots[1].filled, 2);
    expect(counts.slots[1].listed, 1);
    expect(counts.slots[10].denomination, 'Commemorative');
    expect(counts.slots[10].cell_count, 12);
    expect(counts.slots[10].filled, 1);
    expect(counts.slots[10].listed, 1);
    expect(counts.slots[0].filled, 0);
  });
}
