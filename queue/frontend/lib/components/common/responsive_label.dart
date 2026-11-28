import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../theme/tokens.dart';

bool is_compact_width(BuildContext context) =>
    MediaQuery.of(context).size.width < Sizes.PHONE_BREAKPOINT;

class ResponsiveLabel extends StatelessWidget {
  const ResponsiveLabel(this.long, {super.key, this.short});
  final String long;
  final String? short;

  @override
  Widget build(BuildContext context) => Text(
    format_text(is_compact_width(context) ? short ?? long : long),
    semanticsLabel: format_text(long),
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.ellipsis,
  );
}
