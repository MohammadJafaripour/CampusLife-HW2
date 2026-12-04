import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/agenda.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'courses.dart';
import 'items.dart';
import 'timetable.dart';

String agendaLabel(BuildContext context, AgendaType type) => switch (type) {
  AgendaType.session => context.tr('کلاس', 'Classes'),
  AgendaType.assignment => context.tr('تکلیف', 'Assignments'),
  AgendaType.project => context.tr('فاز پروژه', 'Project phases'),
  AgendaType.assessment => context.tr('آزمون و کوییز', 'Assessments'),
  AgendaType.event => context.tr('رویداد', 'Events'),
};

Color agendaColor(BuildContext context, AgendaType type) => switch (type) {
  AgendaType.session => Theme.of(context).colorScheme.secondary,
  AgendaType.assignment => itemColor(context, ItemKind.assignment),
  AgendaType.project => itemColor(context, ItemKind.phase),
  AgendaType.assessment => itemColor(context, ItemKind.exam),
  AgendaType.event =>
    Theme.of(context).colorScheme.brightness == Brightness.dark
        ? const Color(0xfffbbf24)
        : const Color(0xffb45309),
};

class AgendaCard extends StatelessWidget {
  const AgendaCard(this.entry, {this.showTime = true, super.key});
  final AgendaEntry entry;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final item = entry.item;
    if (item != null) return ActivityTile(item, leadingTime: showTime);
    final meeting = entry.meeting!;
    final course = context.campus.data.course(meeting.courseId);
    if (course == null) return const SizedBox.shrink();
    return CampusCard(
      onTap: () => openCampusPage(context, MeetingPage(meeting.id, entry.time)),
      child: Row(
        children: [
          IconTile(Icons.class_outlined, color: Color(course.color)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  courseTitle(context, course),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  context.tr(
                    'کلاس ${context.digits(meeting.room)} • ${teacherName(context, course)}',
                    'Room ${meeting.room} • ${teacherName(context, course)}',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            showTime
                ? context.clockTime(entry.time)
                : context.calendarDate(entry.time),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class MeetingPage extends StatelessWidget {
  const MeetingPage(this.id, this.day, {super.key});
  final int id;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final data = context.campus.data;
    final meeting = data.meetings
        .where((meeting) => meeting.id == id)
        .firstOrNull;
    final course = data.course(meeting?.courseId);
    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          course == null
              ? context.tr('جلسه کلاس', 'Class session')
              : courseTitle(context, course),
          subtitle: context.calendarDate(day, year: true, weekday: true),
        ),
        actions: [
          if (meeting != null && !data.isArchived(meeting.courseId))
            IconButton(
              tooltip: context.tr('ویرایش جلسه', 'Edit session'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => openCampusForm(
                context,
                SessionForm(initialDate: day, existing: meeting),
              ),
            ),
        ],
      ),
      body: CampusList(
        children: [
          if (meeting == null)
            CampusEmpty(
              title: context.tr('جلسه پیدا نشد.', 'Session not found.'),
            )
          else
            MeetingCard(meeting),
        ],
      ),
    );
  }
}
