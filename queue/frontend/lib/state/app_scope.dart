import 'package:flutter/widgets.dart';

import 'session_state.dart';

class AppScope extends InheritedNotifier<SessionState> {
  const AppScope({
    super.key,
    required SessionState session,
    required super.child,
  }) : super(notifier: session);

  static SessionState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
