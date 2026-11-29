import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/async_view.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../components/common/states.dart';
import '../../components/common/toast.dart';
import '../../state/app_scope.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => DetailScaffold(
    title: 'Settings',
    children: [
      AsyncView(
        load: () => AppScope.of(context).api.get('/api/admin/settings'),
        builder: (context, settings, reload) => DynamicForm(
          key: ValueKey(settings.toString()),
          specs: SETTING_FIELDS,
          initial: settings,
          submit_label: 'Save Settings',
          on_submit: (values) async {
            final session = AppScope.of(context);
            await session.api.put('/api/admin/settings', values);
            await session.load_shop_config();
            if (context.mounted) show_toast(context, 'Settings saved');
            await reload();
          },
        ),
      ),
      const NoticeBanner('Changes apply right away to new records'),
    ],
  );
}
