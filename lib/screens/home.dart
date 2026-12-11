import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/agenda.dart';
import '../data/deadlines.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'agenda_views.dart';
import 'courses.dart';
import 'items.dart';
import 'reminders.dart';
import 'search.dart';
import 'timetable.dart';

class HomePage extends StatelessWidget {
  const HomePage({required this.openTab, super.key});
  final ValueChanged<int> openTab;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final data = store.data;
    final settings = data.settings;
    final now = store.now();
    final term = data.active;
    final courses = data.coursesIn(term?.id);
    final credits = courses.fold<int>(0, (sum, item) => sum + item.credits);
    final assignments =
        data.activeItems
            .where((item) => item.kind == ItemKind.assignment && !item.complete)
            .toList()
          ..sort((left, right) => left.due!.compareTo(right.due!));
    final agenda = dayAgenda(data, now);
    final upcoming = upcomingAgenda(data, now);
    final classes = agenda
        .where((entry) => entry.type == AgendaType.session)
        .toList();
    final upcomingAssignments = upcoming
        .where((entry) => entry.type == AgendaType.assignment)
        .take(2)
        .toList();
    final otherUpcoming = upcoming
        .where((entry) => entry.type != AgendaType.assignment)
        .take(3);
    final name = context.persian
        ? settings.name
        : settings.english ?? settings.name;
    final short = context.tr('مشاهده برنامه', 'View timetable');

    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('سلام، $name', 'Hello, $name'),
          subtitle: context.calendarDate(now, year: true, weekday: true),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('جستجوی سراسری', 'Global search'),
            onPressed: () => openCampusPage(context, const GlobalSearchPage()),
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: context.tr(
              'یادآورها و اعلان‌ها',
              'Reminders and notifications',
            ),
            onPressed: () => openCampusPage(context, const RemindersPage()),
            icon: const Icon(Icons.notifications_none),
          ),
        ],
      ),
      body: CampusList(
        children: [
          if (term != null)
            Text(
              termTitle(context, term),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          LayoutBuilder(
            builder: (context, box) {
              final cards = [
                _Metric(
                  context.tr('معدل کل', 'GPA'),
                  settings.gpa == null ? '—' : context.grade(settings.gpa!),
                  Icons.auto_graph,
                ),
                _Metric(
                  context.tr('واحدهای جاری', 'Credits'),
                  context.digits(credits),
                  Icons.school_outlined,
                ),
                _Metric(
                  context.tr('تمرین‌های فعال', 'Open assignments'),
                  context.digits(assignments.length),
                  Icons.assignment_outlined,
                ),
              ];
              if (box.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(12) > 19) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: cards
                      .map(
                        (card) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: card,
                        ),
                      )
                      .toList(),
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, card) in cards.indexed) ...[
                    if (index != 0) const SizedBox(width: 8),
                    Expanded(child: card),
                  ],
                ],
              );
            },
          ),
          SectionTitle(
            context.tr('کلاس‌های امروز', 'Today’s classes'),
            action: TextButton(onPressed: () => openTab(1), child: Text(short)),
          ),
          for (final entry in classes)
            MeetingCard(
              entry.meeting!,
              onTap: () => openCampusPage(
                context,
                MeetingPage(entry.meeting!.id, entry.time),
              ),
            ),
          if (classes.isEmpty)
            CampusEmpty(
              title: context.tr('امروز کلاسی ندارید.', 'No classes today.'),
              icon: Icons.school_outlined,
            ),
          SectionTitle(
            context.tr('مهلت‌ها و تکالیف', 'Deadlines and assignments'),
            action: TextButton(
              onPressed: () => openCampusPage(context, const AssignmentsPage()),
              child: Text(context.tr('همه تکالیف', 'All assignments')),
            ),
          ),
          const _DeadlineSummary(),
          for (final entry in upcomingAssignments) ActivityTile(entry.item!),
          if (upcomingAssignments.isEmpty && assignments.isNotEmpty)
            ActivityTile(assignments.first),
          if (assignments.isEmpty)
            CampusEmpty(
              title: context.tr('تکلیف بازی ندارید.', 'No open assignments.'),
              icon: Icons.assignment_outlined,
            ),
          if (otherUpcoming.isNotEmpty) ...[
            SectionTitle(context.tr('پیش رو', 'Coming up')),
            for (final entry in otherUpcoming)
              AgendaCard(entry, showTime: false),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'quick-add',
        tooltip: context.tr('ثبت سریع فعالیت', 'Quick add'),
        onPressed: () async {
          final kind = await showModalBottomSheet<ItemKind>(
            context: context,
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final kind in [
                    ItemKind.assignment,
                    ItemKind.project,
                    ItemKind.exam,
                    ItemKind.event,
                  ])
                    ListTile(
                      leading: Icon(itemIcon(kind)),
                      title: Text(context.kindLabel(kind)),
                      enabled: kind == ItemKind.event || courses.isNotEmpty,
                      onTap: () => Navigator.pop(context, kind),
                    ),
                ],
              ),
            ),
          );
          if (kind != null && context.mounted) {
            await openCampusForm(context, AcademicForm(kind: kind));
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.title, this.value, this.icon, {this.onTap});
  final String title;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CampusCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(height: 7),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _DeadlineSummary extends StatelessWidget {
  const _DeadlineSummary();

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    return ListenableBuilder(
      listenable: store.deadlineClock,
      builder: (context, _) {
        final overview = store.deadlines;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (filter, icon) in [
              (DeadlineFilter.nextSevenDays, Icons.upcoming_outlined),
              (DeadlineFilter.overdue, Icons.history_toggle_off),
            ]) ...[
              if (filter == DeadlineFilter.overdue) const SizedBox(width: 8),
              Expanded(
                child: _Metric(
                  deadlineFilterLabel(context, filter),
                  context.digits(overview.matching(filter).length),
                  icon,
                  onTap: () => openCampusPage(
                    context,
                    RemindersPage(initialFilter: filter),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class AssignmentsPage extends StatelessWidget {
  const AssignmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final assignments =
        context.campus.data.activeItems
            .where((item) => item.kind == ItemKind.assignment)
            .toList()
          ..sort((first, next) => first.due!.compareTo(next.due!));
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(context.tr('همه تکالیف', 'All assignments')),
      ),
      body: CampusList(
        children: [
          for (final assignment in assignments) ActivityTile(assignment),
          if (assignments.isEmpty)
            CampusEmpty(
              title: context.tr('تکلیفی ثبت نشده است.', 'No assignments.'),
            ),
        ],
      ),
    );
  }
}
