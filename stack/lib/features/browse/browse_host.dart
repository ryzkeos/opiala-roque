import 'package:flutter/material.dart';

import '../../core/navigation/stack_frame.dart';
import '../../core/state/app_state.dart';
import 'collector_screen.dart';
import 'collectors_screen.dart';
import 'item_screen.dart';
import 'slot_screen.dart';

class BrowseHost extends StatelessWidget {
  const BrowseHost({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = AppScope.read(context).nav;
    return ListenableBuilder(
      listenable: nav,
      builder: (context, _) {
        final frame = nav.top;
        return KeyedSubtree(key: _key_for(frame), child: _screen_for(frame));
      },
    );
  }

  Key _key_for(StackFrame frame) {
    if (frame is CollectorsFrame) return const ValueKey('collectors_frame');
    return ObjectKey(frame);
  }

  Widget _screen_for(StackFrame frame) {
    if (frame is CollectorsFrame) return CollectorsScreen(frame: frame);
    if (frame is CollectorFrame) return CollectorScreen(frame: frame);
    if (frame is SlotFrame) return SlotScreen(frame: frame);
    if (frame is ItemFrame) return ItemScreen(frame: frame);
    return const SizedBox.shrink();
  }
}
