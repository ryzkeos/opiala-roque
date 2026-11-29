import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../pages/common/profile_page.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import '../common/app_icon.dart';

class ProfileMenu extends StatelessWidget {
  const ProfileMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final colors = AppColors.of(context);
    final user = session.user ?? const <String, Object?>{};
    final first = '${user['first_name'] ?? ''}';
    final last = '${user['last_name'] ?? ''}';
    final initials = [first, last]
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase())
        .join();
    final is_wide = MediaQuery.of(context).size.width >= Sizes.PHONE_BREAKPOINT;
    return PopupMenuButton<String>(
      tooltip: '$first $last, ${label_of(session.role?.name)}',
      position: PopupMenuPosition.under,
      onSelected: (value) async {
        if (value == 'profile') {
          await Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const ProfilePage()));
        } else {
          await confirm_logout(context);
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'profile', child: Text('Profile')),
        PopupMenuItem(value: 'logout', child: Text('Log Out')),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: Sizes.TOUCH_TARGET),
        padding: const EdgeInsets.only(left: Spacing.MD),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: colors.border)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: colors.accent,
              foregroundColor: colors.on_accent,
              child: Text(
                initials,
                style: const TextStyle(fontSize: TypeScale.CAPTION),
              ),
            ),
            if (is_wide) ...[
              const SizedBox(width: Spacing.SM),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(first, overflow: TextOverflow.ellipsis),
              ),
            ],
            const SizedBox(width: Spacing.XS),
            const AppIcon('chevron_down'),
          ],
        ),
      ),
    );
  }
}
