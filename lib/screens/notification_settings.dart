import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/store.dart';
import '../design.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  bool busy = false;

  Future<void> setEnabled(bool value) async {
    final store = context.campus;
    setState(() => busy = true);
    try {
      if (value &&
          await campusPlatform.invokeMethod<bool>('requestAlerts') != true) {
        if (mounted) {
          context.showCampusMessage(
            context.tr(
              'اجازهٔ اعلان را در تنظیمات اندروید فعال کنید.',
              'Enable notification permission in Android settings.',
            ),
          );
        }
        return;
      }
      await store.edit((data) => data.settings.alerts = value);
    } catch (_) {
      if (mounted) {
        context.showCampusMessage(
          context.tr(
            'تغییر تنظیمات اعلان ممکن نبود.',
            'Could not update notifications.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final profile = store.data.settings;
    final choices = {
      0: context.tr('در زمان فعالیت', 'At the scheduled time'),
      15: context.tr('۱۵ دقیقه پیش', '15 minutes before'),
      60: context.tr('۱ ساعت پیش', '1 hour before'),
      1440: context.tr('۱ روز پیش', '1 day before'),
    };
    choices.putIfAbsent(
      profile.reminderMinutes,
      () => context.tr(
        '${context.digits(profile.reminderMinutes)} دقیقه پیش',
        '${profile.reminderMinutes} minutes before',
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('تنظیمات اعلان‌ها', 'Notification settings'),
        ),
      ),
      body: CampusList(
        children: [
          CampusCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('اعلان‌های محلی', 'Local notifications')),
              value: profile.alerts,
              onChanged: busy ? null : setEnabled,
            ),
          ),
          DropdownButtonFormField<int>(
            initialValue: profile.reminderMinutes,
            decoration: InputDecoration(
              labelText: context.tr(
                'زمان پیش‌فرض یادآور',
                'Default reminder time',
              ),
            ),
            items: [
              for (final entry in choices.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) => context.saveCampus(
              () =>
                  store.edit((data) => data.settings.reminderMinutes = value!),
            ),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () async {
              try {
                await campusPlatform.invokeMethod<void>('alertSettings');
              } catch (_) {
                if (context.mounted) {
                  context.showCampusMessage(
                    context.tr(
                      'تنظیمات اندروید در دسترس نیست.',
                      'Android settings are unavailable.',
                    ),
                  );
                }
              }
            },
            label: Text(
              context.tr(
                'تنظیمات اعلان اندروید',
                'Android notification settings',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
