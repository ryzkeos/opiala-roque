import 'models.dart';

abstract class ArrayClient {
  Future<bool> is_installed();

  Future<bool> open_array();

  Future<int> ping();

  Future<Session> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  });

  Future<Session> sign_in({required String email, required String password});

  Future<void> sign_out(String token);

  Future<AppUser> me(String token);

  Future<List<Item>> list_items(
    String token, {
    String query = '',
    int? slot_index,
    int limit = 30,
    int offset = 0,
  });

  Future<ItemDetail> get_item(String token, int item_id);

  Future<LineInfo> join_line(
    String token,
    int item_id, {
    String message = '',
    int offer = 0,
  });

  Future<LineInfo> send_message(
    String token,
    int item_id,
    int buyer_id,
    String message,
  );

  Future<LineInfo> approve_buyer(
    String token,
    int item_id,
    int buyer_id, {
    String message = '',
  });

  Future<LineInfo> reject_buyer(
    String token,
    int item_id,
    int buyer_id, {
    String message = '',
  });

  Future<String?> avatar_path(String token, int user_id, [String? version]);

  Future<LineInfo> leave_line(String token, int item_id);

  Future<List<MyLine>> my_lines(String token);

  Future<List<OwnerLine>> owner_lines(String token);

  Future<String?> photo_path(String token, int item_id, PhotoSide side);
}
