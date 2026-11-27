import 'package:flutter/material.dart';

import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/label_text.dart';
import '../../core/data/models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/photo_box.dart';

class RoleSelectScreen extends StatefulWidget {
  const RoleSelectScreen({super.key});

  @override
  State<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends State<RoleSelectScreen> {
  UserRole _selected = UserRole.buyer;

  bool _busy = false;

  Future<void> _continue() async {
    final state = AppScope.read(context);
    setState(() => _busy = true);
    await state.set_role(_selected);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.page_padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              MarqueeText('How Will You Use the App?', style: text.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Pick the role for this account.',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              _role_card(
                role: UserRole.buyer,
                title: 'I Am a Buyer',
                body: 'Browse the collection, view item details, chat with sellers and buy.',
                color: AppColors.info,
                icon: Icons.shopping_bag_rounded,
              ),
              const SizedBox(height: 16),
              _role_card(
                role: UserRole.seller,
                title: 'I Am a Seller',
                body: 'Post money items with photos and details, see who availed them.',
                color: AppColors.primary,
                icon: Icons.storefront_rounded,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _busy ? null : _continue,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const LabelText('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _role_card({
    required UserRole role,
    required String title,
    required String body,
    required Color color,
    required IconData icon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _selected == role;
    return GestureDetector(
      onTap: () => setState(() => _selected = role),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radius_card + 4),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outline,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MarqueeText(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              width: double.infinity,
              child: Stack(
                children: [
                  PhotoBox(
                    color: color,
                    width: double.infinity,
                    height: 120,
                    radius: 14,
                    show_glyph: false,
                  ),
                  Center(
                    child: Icon(
                      icon,
                      size: 56,
                      color: Colors.white.withAlpha(235),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                height: 1.35,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
