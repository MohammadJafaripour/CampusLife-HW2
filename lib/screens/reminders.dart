import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/deadlines.dart';
import '../data/reminders.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'agenda_views.dart';
import 'courses.dart';
import 'items.dart';
import 'notification_settings.dart';

String deadlineFilterLabel(BuildContext context, DeadlineFilter filter) =>
    switch (filter) {
      DeadlineFilter.all => context.tr('همه', 'All'),
      DeadlineFilter.today => context.tr('امروز', 'Today'),
      DeadlineFilter.nextSevenDays => context.tr('۷ روز آینده', 'Next 7 days'),
      DeadlineFilter.overdue => context.tr('عقب‌افتاده', 'Overdue'),
    };

class RemindersPage extends StatefulWidget {
  const RemindersPage({this.initialFilter = DeadlineFilter.all, super.key});
  final DeadlineFilter initialFilter;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  late DeadlineFilter filter = widget.initialFilter;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('یادآورها و اعلان‌ها', 'Reminders and notifications'),
          subtitle: context.tr(
            'مهلت‌ها و اعلان‌های محلی',
            'Deadlines and local alerts',
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('تنظیمات اعلان‌ها', 'Notification settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () =>
                openCampusPage(context, const NotificationSettingsPage()),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store.deadlineClock,
        builder: (context, _) {
          final deadlines = store.deadlines.matching(filter);
          final now = store.now();
          final otherReminders = filter == DeadlineFilter.all
              ? reminderPlan(store.data, now)
                    .where(
                      (reminder) =>
                          (reminder.entry.meeting != null ||
                              reminder.entry.courseId == null) &&
                          reminder.at.isAfter(now),
                    )
                    .take(40)
                    .toList()
              : const <CampusReminder>[];

          return CampusList(
            children: [
              if (!store.data.settings.alerts)
                CampusCard(
                  child: Text(
                    context.tr(
                      'اعلان دستگاه خاموش است.',
                      'Device notifications are off.',
                    ),
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final option in DeadlineFilter.values)
                    FilterChip(
                      label: Text(deadlineFilterLabel(context, option)),
                      selected: filter == option,
                      onSelected: (_) => setState(() => filter = option),
                    ),
                ],
              ),
              for (final deadline in deadlines)
                _DeadlineCard(
                  deadline,
                  key: ValueKey('deadline-${deadline.item.id}'),
                ),
              if (deadlines.isEmpty)
                CampusEmpty(
                  title: context.tr(
                    'مهلتی در این بازه نیست.',
                    'No deadlines in this view.',
                  ),
                  icon: Icons.event_available_outlined,
                ),
              if (otherReminders.isNotEmpty)
                SectionTitle(
                  context.tr(
                    'یادآور کلاس‌ها و رویدادها',
                    'Class and event reminders',
                  ),
                ),
              for (final reminder in otherReminders)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${context.calendarDate(reminder.at, weekday: true)} • ${context.clockTime(reminder.at)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    AgendaCard(reminder.entry, showTime: false),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DeadlineCard extends StatelessWidget {
  const _DeadlineCard(this.deadline, {super.key});
  final CampusDeadline deadline;

  String countdown(BuildContext context) {
    final days = deadline.daysLeft.abs();
    if (deadline.overdue) {
      if (days == 0) return context.tr('مهلت گذشته', 'Deadline passed');
      return context.tr(
        '${context.digits(days)} روز گذشته',
        days == 1 ? '1 day overdue' : '$days days overdue',
      );
    }
    if (days == 0) return context.tr('امروز', 'Due today');
    return context.tr(
      '${context.digits(days)} روز مانده',
      days == 1 ? '1 day left' : '$days days left',
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = deadline.item;
    final course = context.campus.data.course(item.courseId);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tone = deadline.overdue ? colors.error : colors.primary;

    return CampusCard(
      onTap: () => openCampusPage(context, ItemPage(item.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(itemIcon(item.kind), color: itemColor(context, item.kind)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.itemTitle(item),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (course != null) courseTitle(context, course),
                    context.calendarDate(deadline.due, weekday: true),
                    context.clockTime(deadline.due),
                  ].join(' • '),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: Text(
                      countdown(context),
                      style: TextStyle(
                        color: tone,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
