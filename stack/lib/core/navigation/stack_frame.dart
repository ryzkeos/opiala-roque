import 'package:flutter/material.dart';

abstract class StackFrame {
  const StackFrame();

  String get kind;

  String get title;

  IconData get icon;

  bool same_as(StackFrame other);
}

class CollectorsFrame extends StackFrame {
  const CollectorsFrame({this.page = 1, this.query = ''});

  final int page;
  final String query;

  @override
  String get kind => 'collectors';

  @override
  String get title => query.isEmpty ? 'Collectors' : 'Search: $query';

  @override
  IconData get icon => Icons.groups_outlined;

  @override
  bool same_as(StackFrame other) =>
      other is CollectorsFrame && other.page == page && other.query == query;
}

class CollectorFrame extends StackFrame {
  const CollectorFrame({required this.user_id, this.label = ''});

  final int user_id;
  final String label;

  @override
  String get kind => 'collector';

  @override
  String get title => label.isEmpty ? 'Collector' : label;

  @override
  IconData get icon => Icons.person_outline_rounded;

  @override
  bool same_as(StackFrame other) =>
      other is CollectorFrame && other.user_id == user_id;
}

class SlotFrame extends StackFrame {
  const SlotFrame({
    required this.user_id,
    required this.slot_index,
    this.label = '',
  });

  final int user_id;
  final int slot_index;
  final String label;

  @override
  String get kind => 'slot';

  @override
  String get title => label.isEmpty ? 'Slot ${slot_index + 1}' : label;

  @override
  IconData get icon => Icons.grid_view_rounded;

  @override
  bool same_as(StackFrame other) =>
      other is SlotFrame &&
      other.user_id == user_id &&
      other.slot_index == slot_index;
}

class ItemFrame extends StackFrame {
  const ItemFrame({required this.item_id, this.label = ''});

  final int item_id;
  final String label;

  @override
  String get kind => 'item';

  @override
  String get title => label.isEmpty ? 'Item' : label;

  @override
  IconData get icon => Icons.payments_outlined;

  @override
  bool same_as(StackFrame other) =>
      other is ItemFrame && other.item_id == item_id;
}

class RecentItem {
  const RecentItem({
    required this.item_id,
    required this.label,
    required this.owner_name,
  });

  final int item_id;
  final String label;
  final String owner_name;
}
