import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/stat_tile.dart';

class MockupScreen extends StatefulWidget {
  const MockupScreen({super.key});

  @override
  State<MockupScreen> createState() => _MockupScreenState();
}

class _MockupScreenState extends State<MockupScreen> {
  MockSummary? _summary;
  List<MockAccount> _accounts = const [];
  bool _busy = false;
  String _step = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final state = AppScope.read(context);
    final summary = await state.mock.summary();
    final accounts = await state.mock.accounts();
    if (!mounted) return;
    setState(() {
      _summary = summary;
      _accounts = accounts;
    });
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _generate() async {
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _step = 'Starting';
    });
    String message = 'Mockup data generated.';
    try {
      await state.mock.generate(
        on_step: (step) {
          if (mounted) setState(() => _step = step);
        },
      );
    } catch (_) {
      message = 'Could not generate the mockup data.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await _load();
    if (mounted) _toast(message);
  }

  Future<void> _reset() async {
    final state = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Reset Mockup Data'),
        content: const Text(
          'This removes every generated account, item, chat, order and queue entry. Your own data stays.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const LabelText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const LabelText('Reset'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _busy = true;
      _step = 'Removing Mockups';
    });
    String message = 'Mockup data removed.';
    try {
      await state.mock.reset();
    } catch (_) {
      message = 'Could not reset the mockup data.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await _load();
    if (mounted) _toast(message);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final summary = _summary;
    String value(int? number) => number == null ? '-' : '$number';
    return Scaffold(
      appBar: AppBar(title: const Text('Mockup Data')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          Text(
            'Fills the database with collectors, items, chats, orders and queues for a demonstration. Reset removes only the generated data.',
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _generate,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const LabelText('Generate'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _reset,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const LabelText('Reset'),
                ),
              ),
            ],
          ),
          if (_busy) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            LabelText(_step, style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
          const SizedBox(height: 22),
          LabelText('Database', style: text.titleMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(value: value(summary?.accounts), label: 'Accounts'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(value: value(summary?.items), label: 'Items'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(value: value(summary?.listed), label: 'Listed'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(value: value(summary?.chats), label: 'Chats'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(value: value(summary?.orders), label: 'Orders'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: value(summary?.queue),
                  label: 'Queue',
                  highlight: true,
                ),
              ),
            ],
          ),
          if (_accounts.isNotEmpty) ...[
            const SizedBox(height: 22),
            LabelText('Mock Accounts', style: text.titleMedium),
            const SizedBox(height: 10),
            AppCard(
              child: Row(
                children: [
                  Icon(Icons.key_rounded, color: scheme.primary),
                  const SizedBox(width: 12),
                  const Expanded(child: LabelText('Password For Every Account')),
                  Text(
                    MockData.password,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final account in _accounts) ...[
              AppCard(
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, color: scheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            account.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          LabelText(
                            account.email,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}
