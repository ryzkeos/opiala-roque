import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/widgets/marquee_text.dart';

class FrameScaffold extends StatelessWidget {
  const FrameScaffold({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final nav = AppScope.read(context).nav;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: nav.can_go_back
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => nav.back(),
              )
            : null,
        title: MarqueeText(title),
      ),
      body: body,
    );
  }
}
