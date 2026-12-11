import 'dart:convert';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../dates.dart';
import '../design.dart';
import '../documents.dart';
import '../forms.dart';
import '../onboarding.dart';
import '../security.dart';
import 'courses.dart';
import 'semesters.dart';
import 'notification_settings.dart';

const defaultProfileAvatar = 'assets/profile/default-avatar.webp';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final settings = store.data.settings;
    final term = store.data.active;
    final name = context.persian
        ? settings.name
        : settings.english ?? settings.name;
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('پروفایل دانشجو', 'Student profile'),
          subtitle: context.tr(
            'اطلاعات دانشجو و تنظیمات',
            'Student information and settings',
          ),
        ),
      ),
      body: CampusList(
        children: [
          CampusCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 32,
                  child: ClipOval(
                    child: CampusImage(
                      settings.avatar,
                      fallbackAsset: defaultProfileAvatar,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      if (settings.major.isNotEmpty)
                        Text(
                          settings.major == 'مهندسی کامپیوتر'
                              ? context.tr(
                                  settings.major,
                                  'Computer Engineering',
                                )
                              : settings.major,
                        ),
                      if (settings.faculty.isNotEmpty)
                        Text(
                          settings.faculty == 'دانشکده مهندسی کامپیوتر'
                              ? context.tr(
                                  settings.faculty,
                                  'Computer Engineering Department',
                                )
                              : settings.faculty,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if (settings.gpa != null)
                        Text(
                          context.tr(
                            'معدل ${context.grade(settings.gpa!)}',
                            'GPA ${context.grade(settings.gpa!)}',
                          ),
                        ),
                      if (settings.number.isNotEmpty)
                        Text(
                          context.tr(
                            'شماره دانشجویی: ${context.digits(settings.number)}',
                            'Student ID: ${settings.number}',
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: context.tr('ویرایش پروفایل', 'Edit student profile'),
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () =>
                      openCampusForm(context, ProfileForm(settings)),
                ),
              ],
            ),
          ),
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(context.tr('پوسته ظاهری', 'Appearance')),
                const SizedBox(height: 6),
                ThemeChoice(
                  mode: ThemeMode.values.byName(settings.theme),
                  onChanged: (value) => context.saveCampus(
                    () =>
                        store.edit((data) => data.settings.theme = value.name),
                  ),
                ),
              ],
            ),
          ),
          SettingCard(
            icon: Icons.school_outlined,
            title: context.tr('مدیریت نیم‌سال‌ها', 'Semesters'),
            subtitle: term == null ? null : termTitle(context, term),
            onTap: () => openCampusPage(context, const SemestersPage()),
          ),
          SettingCard(
            icon: Icons.language,
            title: context.tr('زبان و تقویم', 'Language and calendar'),
            subtitle: settings.locale == 'fa' ? 'فارسی' : 'English',
            onTap: () => openCampusForm(context, LanguageForm(settings)),
          ),
          SettingCard(
            icon: Icons.notifications_outlined,
            title: context.tr(
              'اعلان‌ها و یادآورها',
              'Notifications and reminders',
            ),
            onTap: () =>
                openCampusPage(context, const NotificationSettingsPage()),
          ),
          SettingCard(
            icon: Icons.backup_outlined,
            title: context.tr('پشتیبان‌گیری', 'Backups'),
            subtitle: context.tr('پشتیبان و بازیابی', 'Export and restore'),
            onTap: () => openCampusPage(context, const DataManagementPage()),
          ),
          SettingCard(
            icon: Icons.fingerprint,
            title: context.tr('امنیت و ورود', 'App lock and security'),
            subtitle: context.tr('پین و زیست‌سنجی', 'PIN and biometrics'),
            onTap: () => openCampusPage(context, const SecuritySettingsPage()),
          ),
        ],
      ),
    );
  }
}

class SettingCard extends StatelessWidget {
  const SettingCard({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    super.key,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CampusCard(
    onTap: onTap,
    child: Row(
      children: [
        IconTile(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (subtitle != null)
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Icon(context.persian ? Icons.chevron_left : Icons.chevron_right),
      ],
    ),
  );
}

class LanguageForm extends StatefulWidget {
  const LanguageForm(this.settings, {super.key});
  final StudentSettings settings;

  @override
  State<LanguageForm> createState() => _LanguageFormState();
}

class _LanguageFormState extends State<LanguageForm> {
  late Locale selected = Locale(widget.settings.locale);
  late int first = widget.settings.weekStart;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    return CampusForm(
      title: context.tr('زبان و تقویم', 'Language and calendar'),
      fields: [
        LanguageChoice(
          locale: selected,
          onChanged: (value) => setState(() => selected = value),
        ),
        DropdownButtonFormField<int>(
          initialValue: first,
          decoration: InputDecoration(
            labelText: context.tr('روز آغاز هفته', 'First day of week'),
          ),
          items: [
            for (var day = 1; day <= 7; day++)
              DropdownMenuItem(
                value: day,
                child: Text(context.weekdayName(day)),
              ),
          ],
          onChanged: (value) => first = value!,
        ),
      ],
      save: () => context.saveCampus(
        () => store.edit((data) {
          data.settings.locale = selected.languageCode;
          data.settings.weekStart = first;
        }),
      ),
    );
  }
}

class ProfileForm extends StatefulWidget {
  const ProfileForm(this.settings, {super.key});
  final StudentSettings settings;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late String name = widget.settings.name;
  late String major = widget.settings.major;
  late String faculty = widget.settings.faculty;
  late String number = widget.settings.number;
  late String gpa = widget.settings.gpa?.toString() ?? '';
  late String? avatar = widget.settings.avatar;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    return CampusForm(
      title: context.tr('ویرایش پروفایل', 'Edit profile'),
      fields: [
        CampusPhotoField(
          label: context.tr('انتخاب تصویر', 'Choose photo'),
          image: avatar,
          fallbackAsset: defaultProfileAvatar,
          onChange: (value) => setState(() => avatar = value),
        ),
        campusTextField(
          context,
          label: context.tr('نام دانشجو', 'Student name'),
          value: name,
          required: true,
          onSave: (value) => name = value,
        ),
        campusTextField(
          context,
          label: context.tr('رشته', 'Major'),
          value: major,
          onSave: (value) => major = value,
        ),
        campusTextField(
          context,
          label: context.tr('دانشکده', 'Faculty'),
          value: faculty,
          onSave: (value) => faculty = value,
        ),
        campusTextField(
          context,
          label: context.tr('شماره دانشجویی', 'Student ID'),
          value: number,
          keyboard: TextInputType.number,
          onSave: (value) => number = asciiDigits(value),
        ),
        campusTextField(
          context,
          label: context.tr('معدل', 'GPA'),
          value: gpa,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          onSave: (value) => gpa = asciiDigits(value.replaceAll('٫', '.')),
        ),
      ],
      save: () {
        final score = gpa.isEmpty ? null : double.tryParse(gpa);
        if (gpa.isNotEmpty &&
            (score == null || !score.isFinite || score < 0 || score > 20)) {
          context.showCampusMessage(
            context.tr(
              'معدل باید عددی بین صفر و ۲۰ باشد.',
              'GPA must be between 0 and 20.',
            ),
          );
          return Future.value(false);
        }
        return context.saveCampus(
          () => store.edit((data) {
            final settings = data.settings;
            if (settings.name != name) settings.english = null;
            settings.name = name;
            settings.major = major;
            settings.faculty = faculty;
            settings.number = number;
            settings.gpa = score;
            settings.avatar = avatar;
          }),
        );
      },
    );
  }
}

class DataManagementPage extends StatefulWidget {
  const DataManagementPage({super.key});
  @override
  State<DataManagementPage> createState() => _DataManagementPageState();
}

class _DataManagementPageState extends State<DataManagementPage> {
  bool busy = false;

  Future<void> chooseBackup(bool restore) async {
    final store = context.campus;
    setState(() => busy = true);
    try {
      if (!restore) {
        final saved = await campusPlatform.invokeMethod<bool>('saveBackup', {
          'text': store.export(),
        });
        if (mounted && saved == true) {
          context.showCampusMessage(
            context.tr('فایل پشتیبان ذخیره شد.', 'Backup saved.'),
          );
        }
        return;
      }
      final text = await campusPlatform.invokeMethod<String>('readBackup');
      if (!mounted || text == null) return;
      final candidate = CampusStore.decode(text);
      final accept = await confirmCampus(
        context,
        context.tr('بازیابی پشتیبان؟', 'Restore backup?'),
        context.tr(
          'اطلاعات فعلی با ${context.digits(candidate.courses.length)} درس از فایل پشتیبان جایگزین می‌شود.',
          'Replace current data with ${candidate.courses.length} courses from this backup.',
        ),
        context.tr('بازیابی', 'Restore'),
      );
      if (!mounted || !accept) return;
      await store.restore(text);
      if (mounted) {
        context.showCampusMessage(
          context.tr('اطلاعات بازیابی شد.', 'Backup restored.'),
        );
      }
    } catch (_) {
      if (mounted) {
        context.showCampusMessage(
          context.tr(
            'فایل پشتیبان معتبر یا قابل خواندن نیست.',
            'Could not read or write a valid backup.',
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
    final data = store.data;
    final assignments = data.items
        .where((item) => item.kind == ItemKind.assignment)
        .length;
    final kib = (utf8.encode(store.export()).length / 1024).toStringAsFixed(1);
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('مدیریت داده‌ها', 'Data management'),
          subtitle: context.tr('ذخیره‌سازی آفلاین', 'Offline storage'),
        ),
      ),
      body: CampusList(
        children: [
          CampusCard(
            child: Row(
              children: [
                const IconTile(Icons.lock_outline),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('حریم خصوصی محلی', 'Local privacy'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        context.tr(
                          'داده‌ها روی همین دستگاه ذخیره می‌شوند.',
                          'Data is kept on this device.',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          CampusCard(
            child: Text(
              context.tr(
                '${context.digits(kib)} کیلوبایت • ${context.digits(data.courses.length)} درس • ${context.digits(assignments)} تمرین',
                '$kib KiB • ${data.courses.length} courses • $assignments assignments',
              ),
            ),
          ),
          SectionTitle(context.tr('خروجی پشتیبان', 'Export backup')),
          FilledButton.icon(
            onPressed: busy ? null : () => chooseBackup(false),
            icon: const Icon(Icons.download_outlined),
            label: Text(context.tr('دریافت فایل JSON', 'Save JSON file')),
          ),
          SectionTitle(context.tr('بازیابی اطلاعات', 'Restore data')),
          OutlinedButton.icon(
            onPressed: busy ? null : () => chooseBackup(true),
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(context.tr('انتخاب فایل JSON', 'Choose JSON file')),
          ),
          if (busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}
