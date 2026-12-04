import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/agenda.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'agenda_views.dart';
import 'courses.dart';
import 'items.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime? picked;
  bool week = true;
  int? courseFilter;
  AgendaType? typeFilter;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final data = store.data;
    final today = dateOnly(store.now());
    final day = picked ?? today;
    final courses = data.coursesIn(data.active?.id).toList();
    final course = courses.any((course) => course.id == courseFilter)
        ? courseFilter
        : null;
    final startDay = data.settings.weekStart;
    final month = monthFirst(day, context.persian);
    final first = startOfWeek(week ? day : month, startDay);
    final nextMonth = shiftMonth(day, 1, context.persian);
    final sequentialDays = [
      for (var offset = 0; offset < 42; offset++)
        if (week
            ? offset < 7
            : startOfWeek(
                relativeDay(first, offset),
                startDay,
              ).isBefore(nextMonth))
          relativeDay(first, offset),
    ];
    List<AgendaEntry> filtered(DateTime date) => dayAgenda(data, date)
        .where(
          (entry) =>
              (typeFilter == null || entry.type == typeFilter) &&
              (course == null || entry.courseId == course),
        )
        .toList();
    final entries = filtered(day);
    void navigate(int step) => setState(
      () => picked = week
          ? relativeDay(day, 7 * step)
          : shiftMonth(day, step, context.persian),
    );

    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('تقویم دانشگاهی', 'Academic calendar'),
          subtitle: context.monthTitle(day),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('فهرست رویدادها', 'Event list'),
            icon: const Icon(Icons.event_note_outlined),
            onPressed: () => openCampusPage(context, const EventsPage()),
          ),
          IconButton(
            tooltip: context.tr('افزودن رویداد', 'Add event'),
            icon: const Icon(Icons.add),
            onPressed: () => openCampusForm(
              context,
              AcademicForm(kind: ItemKind.event, initialDate: day),
            ),
          ),
        ],
      ),
      body: CampusList(
        children: [
          CampusCard(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: context.tr('دورهٔ قبل', 'Previous period'),
                      onPressed: () => navigate(-1),
                      icon: const BackButtonIcon(),
                    ),
                    Expanded(
                      child: Text(
                        context.monthTitle(day),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('دورهٔ بعد', 'Next period'),
                      onPressed: () => navigate(1),
                      icon: Icon(
                        context.persian
                            ? Icons.arrow_back
                            : Icons.arrow_forward,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(context.tr('هفتگی', 'Week')),
                      selected: week,
                      onSelected: (_) => setState(() => week = true),
                    ),
                    ChoiceChip(
                      label: Text(context.tr('ماهانه', 'Month')),
                      selected: !week,
                      onSelected: (_) => setState(() => week = false),
                    ),
                    TextButton(
                      onPressed: () => setState(() => picked = today),
                      child: Text(context.tr('امروز', 'Today')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var offset = 0; offset < 7; offset++)
                      Expanded(
                        child: Text(
                          context
                              .weekdayName(relativeDay(first, offset).weekday)
                              .characters
                              .first,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                for (var row = 0; row < sequentialDays.length; row += 7)
                  Row(
                    children: [
                      for (final date in sequentialDays.skip(row).take(7))
                        Expanded(
                          child: _CalendarCell(
                            day: date,
                            selected: sameDay(date, day),
                            today: sameDay(date, today),
                            inMonth:
                                !date.isBefore(month) &&
                                date.isBefore(nextMonth),
                            markers: filtered(date)
                                .map((entry) => entry.type)
                                .toSet(),
                            onTap: () => setState(() => picked = date),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SizedBox(
                width: 155,
                child: DropdownButtonFormField<int>(
                  initialValue: typeFilter?.index ?? -1,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.tr('نوع فعالیت', 'Activity type'),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: -1,
                      child: Text(context.tr('همه', 'All')),
                    ),
                    for (final type in AgendaType.values)
                      DropdownMenuItem(
                        value: type.index,
                        child: Text(
                          agendaLabel(context, type),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (index) => setState(
                    () => typeFilter = index == -1
                        ? null
                        : AgendaType.values[index!],
                  ),
                ),
              ),
              SizedBox(
                width: 155,
                child: DropdownButtonFormField<int>(
                  key: ValueKey(course),
                  initialValue: course ?? -1,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.tr('درس', 'Course'),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: -1,
                      child: Text(context.tr('همه درس‌ها', 'All courses')),
                    ),
                    for (final course in courses)
                      DropdownMenuItem(
                        value: course.id,
                        child: Text(
                          courseTitle(context, course),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) =>
                      setState(() => courseFilter = id == -1 ? null : id),
                ),
              ),
            ],
          ),
          SectionTitle(
            context.tr(
              'برنامه‌های ${context.calendarDate(day, weekday: true)}',
              'Agenda for ${context.calendarDate(day, weekday: true)}',
            ),
          ),
          for (final entry in entries) AgendaCard(entry),
          if (entries.isEmpty)
            CampusEmpty(
              title: context.tr(
                'فعالیتی برای این روز پیدا نشد.',
                'No activities for this date.',
              ),
              icon: Icons.event_available,
            ),
        ],
      ),
    );
  }
}

class _CalendarCell extends StatelessWidget {
  const _CalendarCell({
    required this.day,
    required this.selected,
    required this.today,
    required this.inMonth,
    required this.markers,
    required this.onTap,
  });
  final DateTime day;
  final bool selected;
  final bool today;
  final bool inMonth;
  final Set<AgendaType> markers;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(10);
    return Semantics(
      label: context.calendarDate(day, year: true, weekday: true),
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: selected ? scheme.primaryContainer : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: today ? BorderSide(color: scheme.primary) : BorderSide.none,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    context.digits(monthDay(day, context.persian)),
                    style: TextStyle(
                      color: selected
                          ? scheme.onPrimaryContainer
                          : inMonth
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant.withValues(alpha: .65),
                      fontWeight: selected || today
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                  SizedBox(
                    height: 8,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final type in markers.take(4))
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1),
                            child: Icon(
                              Icons.circle,
                              size: 4,
                              color: agendaColor(context, type),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  EventCategory? category;

  @override
  Widget build(BuildContext context) {
    final events =
        context.campus.data.items
            .where(
              (item) =>
                  item.kind == ItemKind.event &&
                  (category == null || item.category == category),
            )
            .toList()
          ..sort((first, next) => first.date!.compareTo(next.date!));
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(context.tr('رویدادها', 'Events')),
        actions: [
          IconButton(
            tooltip: context.tr('افزودن رویداد', 'Add event'),
            icon: const Icon(Icons.add),
            onPressed: () => openCampusForm(
              context,
              const AcademicForm(kind: ItemKind.event),
            ),
          ),
        ],
      ),
      body: CampusList(
        children: [
          DropdownButtonFormField<int>(
            initialValue: category?.index ?? -1,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.tr('دسته‌بندی', 'Category'),
            ),
            items: [
              DropdownMenuItem(
                value: -1,
                child: Text(context.tr('همه', 'All')),
              ),
              for (final item in EventCategory.values)
                DropdownMenuItem(
                  value: item.index,
                  child: Text(context.eventCategory(item)),
                ),
            ],
            onChanged: (item) => setState(
              () => category = item == -1 ? null : EventCategory.values[item!],
            ),
          ),
          for (final event in events) ActivityTile(event),
          if (events.isEmpty)
            CampusEmpty(
              title: context.tr('رویدادی ثبت نشده است.', 'No events.'),
              icon: Icons.event,
            ),
        ],
      ),
    );
  }
}
