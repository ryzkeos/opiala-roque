import 'package:flutter/material.dart';

import '../../components/common/layout.dart';
import '../../resources/record_config.dart';
import '../../resources/record_pages.dart';
import '../../theme/tokens.dart';

final APPROVAL_QUEUES = <String, (String, RecordConfig)>{
  'payments': ('Payments', PAYMENTS),
  'tickets': ('Queue Numbers', TICKETS),
  'visits': ('Visits', VISITS),
  'orders': ('Reservations', ORDERS),
  'accounts': ('Accounts', ACCOUNTS),
  'remittances': ('Cash Turnovers', TURNOVERS),
};

class ApprovalsPage extends StatefulWidget {
  const ApprovalsPage({super.key, this.initial = 'payments'});
  final String initial;

  @override
  State<ApprovalsPage> createState() => _ApprovalsPageState();
}

class _ApprovalsPageState extends State<ApprovalsPage> {
  late String _selected = widget.initial;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SegmentBar(
        options: {
          for (final entry in APPROVAL_QUEUES.entries)
            entry.key: entry.value.$1,
        },
        selected: _selected,
        on_select: (value) => setState(() => _selected = value),
      ),
      const SizedBox(height: Spacing.MD),
      RecordList(
        APPROVAL_QUEUES[_selected]!.$2,
        key: ValueKey(_selected),
        query: const {'status': 'pending'},
        has_status_filter: false,
      ),
    ],
  );
}
