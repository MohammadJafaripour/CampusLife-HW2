import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/models.dart';
import '../dates.dart';
import '../design.dart';
import '../forms.dart';
import 'courses.dart';

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key});

  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  DateTime? selected;

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final data = store.data;
    final today = dateOnly(store.now());
    final day = selected ?? today;
    final start = startOfWeek(day, data.settings.weekStart);
    final term = data.active;
    final meetings = data.meetingsOn(day).toList()
      ..sort((left, right) => left.startMinute.compareTo(right.startMinute));
    final hasCourses = data.coursesIn(term?.id).isNotEmpty;
    final minute = store.now().hour * 60 + store.now().minute;
    final timeInsert = sameDay(day, today)
        ? meetings.indexWhere((item) => item.startMinute > minute)
        : -1;

    return Scaffold(
      appBar: AppBar(
        title: CampusTitle(
          context.tr('برنامه هفتگی', 'Timetable'),
          subtitle: term == null ? '' : termTitle(context, term),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('افزودن جلسه', 'Add session'),
            onPressed: hasCourses
                ? () => openCampusForm(context, SessionForm(initialDate: day))
                : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: CampusList(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: context.tr('هفته قبل', 'Previous week'),
                onPressed: () =>
                    setState(() => selected = relativeDay(day, -7)),
                icon: const BackButtonIcon(),
              ),
              Expanded(
                child: Text(
                  context.calendarDate(day, year: true, weekday: true),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: context.tr('هفته بعد', 'Next week'),
                onPressed: () => setState(() => selected = relativeDay(day, 7)),
                icon: Icon(
                  context.persian ? Icons.arrow_back : Icons.arrow_forward,
                ),
              ),
              IconButton(
                tooltip: context.tr('امروز', 'Today'),
                onPressed: () => setState(() => selected = today),
                icon: const Icon(Icons.today_outlined),
              ),
            ],
          ),
          Row(
            children: [
              for (var offset = 0; offset < 7; offset++)
                Expanded(
                  child: DayPill(
                    day: relativeDay(start, offset),
                    selected: sameDay(relativeDay(start, offset), day),
                    onTap: () =>
                        setState(() => selected = relativeDay(start, offset)),
                  ),
                ),
            ],
          ),
          if (meetings.isEmpty)
            CampusEmpty(
              title: hasCourses
                  ? context.tr(
                      'جلسه‌ای برای این روز ندارید.',
                      'No sessions on this day.',
                    )
                  : context.tr(
                      'ابتدا یک درس به نیم‌سال فعال اضافه کنید.',
                      'Add a course to the active semester first.',
                    ),
              icon: Icons.view_week_outlined,
            ),
          for (final (index, meeting) in meetings.indexed) ...[
            if (index == timeInsert && index > 0)
              Row(
                children: [
                  const Expanded(child: Divider()),
                  const SizedBox(width: 8),
                  Text(
                    context.tr(
                      'زمان جاری ${context.minuteLabel(minute)}',
                      'Now ${context.minuteLabel(minute)}',
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
            MeetingCard(
              meeting,
              onTap: () => openCampusForm(
                context,
                SessionForm(initialDate: day, existing: meeting),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class DayPill extends StatelessWidget {
  const DayPill({
    required this.day,
    required this.selected,
    required this.onTap,
    super.key,
  });
  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = context.weekdayName(day.weekday);
    final short = label.length > 4 ? label.substring(0, 3) : label;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        label: label,
        selected: selected,
        button: true,
        child: Material(
          color: selected ? scheme.primary : scheme.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 48,
              child: Center(
                child: Text(
                  short,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: selected ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MeetingCard extends StatelessWidget {
  const MeetingCard(this.meeting, {this.onTap, super.key});
  final Meeting meeting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final course = context.campus.data.course(meeting.courseId);
    if (course == null) return const SizedBox.shrink();
    final tone = Color(course.color);
    final topic = context.persian
        ? meeting.topic
        : meeting.topicEn ?? meeting.topic;
    return CampusCard(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: tone,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${context.minuteLabel(meeting.startMinute)} – ${context.minuteLabel(meeting.endMinute)}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    courseTitle(context, course),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    context.tr(
                      'کلاس ${context.digits(meeting.room)} • ${teacherName(context, course)}',
                      'Room ${meeting.room} • ${teacherName(context, course)}',
                    ),
                  ),
                  if (topic.isNotEmpty)
                    Text(
                      context.tr('مبحث: $topic', 'Topic: $topic'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconTile(Icons.class_outlined, color: tone),
          ],
        ),
      ),
    );
  }
}

class SessionForm extends StatefulWidget {
  const SessionForm({
    required this.initialDate,
    this.existing,
    this.initialCourse,
    super.key,
  });
  final DateTime initialDate;
  final Meeting? existing;
  final int? initialCourse;

  @override
  State<SessionForm> createState() => _SessionFormState();
}

class _SessionFormState extends State<SessionForm> {
  late DateTime day = widget.existing?.anchor ?? dateOnly(widget.initialDate);
  late int start = widget.existing?.startMinute ?? 480;
  late int finish = widget.existing?.endMinute ?? 600;
  late bool weekly = widget.existing?.weekly ?? true;
  int? chosen;
  late String room = widget.existing?.room ?? '';
  late String topic = widget.existing?.topic ?? '';

  @override
  Widget build(BuildContext context) {
    final store = context.campus;
    final data = store.data;
    final term = data.active;
    final courses = data.coursesIn(term?.id).toList();
    chosen ??=
        widget.existing?.courseId ??
        widget.initialCourse ??
        courses.firstOrNull?.id;
    return CampusForm(
      title: widget.existing == null
          ? context.tr('جلسه جدید', 'New session')
          : context.tr('ویرایش جلسه', 'Edit session'),
      fields: [
        DropdownButtonFormField<int>(
          initialValue: chosen,
          isExpanded: true,
          decoration: InputDecoration(labelText: context.tr('درس', 'Course')),
          items: courses
              .map(
                (course) => DropdownMenuItem(
                  value: course.id,
                  child: Text(courseTitle(context, course)),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => chosen = value),
        ),
        CampusDateInput(
          label: context.tr('روز جلسه', 'Session date'),
          value: day,
          onChange: (value) => setState(() => day = value),
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => setTime(start, (value) => start = value),
              icon: const Icon(Icons.schedule),
              label: Text(
                context.tr(
                  'شروع ${context.minuteLabel(start)}',
                  'Start ${context.minuteLabel(start)}',
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => setTime(finish, (value) => finish = value),
              icon: const Icon(Icons.schedule),
              label: Text(
                context.tr(
                  'پایان ${context.minuteLabel(finish)}',
                  'End ${context.minuteLabel(finish)}',
                ),
              ),
            ),
          ],
        ),
        campusTextField(
          context,
          label: context.tr('مکان برگزاری', 'Room'),
          value: room,
          onSave: (value) => room = value,
        ),
        campusTextField(
          context,
          label: context.tr('مبحث جلسه', 'Topic'),
          value: topic,
          onSave: (value) => topic = value,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('تکرار هفتگی', 'Repeat weekly')),
          value: weekly,
          onChanged: (value) => setState(() => weekly = value),
        ),
        if (widget.existing != null)
          TextButton.icon(
            onPressed: () async {
              if (!await confirmCampus(
                context,
                context.tr('حذف جلسه؟', 'Delete session?'),
                context.tr(
                  'این جلسه از برنامه هفتگی حذف می‌شود.',
                  'This session will be removed from the timetable.',
                ),
                context.tr('حذف', 'Delete'),
              )) {
                return;
              }
              if (!context.mounted) return;
              if (await context.saveCampus(
                    () => store.edit(
                      (data) => data.meetings.removeWhere(
                        (item) => item.id == widget.existing!.id,
                      ),
                    ),
                  ) &&
                  context.mounted) {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: Text(context.tr('حذف جلسه', 'Delete session')),
          ),
      ],
      save: () async {
        final course = data.course(chosen);
        if (course == null ||
            start >= finish ||
            term == null ||
            day.isBefore(term.starts) ||
            day.isAfter(term.ends)) {
          context.showCampusMessage(
            context.tr(
              'درس، تاریخ نیم‌سال و ساعت شروع و پایان را بررسی کنید.',
              'Check the course, semester dates and start/end times.',
            ),
          );
          return false;
        }
        final draft = Meeting(
          widget.existing?.id ?? 0,
          course.id,
          day,
          start,
          finish,
          room.isEmpty ? course.room : room,
          weekly: weekly,
          topic: topic,
          topicEn: widget.existing?.topic == topic
              ? widget.existing?.topicEn
              : null,
        );
        final clash = data.meetings
            .where(
              (other) =>
                  other.id != draft.id &&
                  data.course(other.courseId)?.semesterId == term.id &&
                  draft.overlaps(other),
            )
            .firstOrNull;
        if (clash != null &&
            !await confirmCampus(
              context,
              context.tr('تداخل زمانی', 'Schedule conflict'),
              context.tr(
                'این جلسه با ${courseTitle(context, data.course(clash.courseId)!)} هم‌زمان است.',
                'This overlaps with ${courseTitle(context, data.course(clash.courseId)!)}.',
              ),
              context.tr('ثبت با تداخل', 'Save anyway'),
            )) {
          return false;
        }
        if (!context.mounted) return false;
        return context.saveCampus(
          () => store.edit((value) {
            if (value.active?.id != term.id) {
              throw StateError('Semester changed.');
            }
            final item = Meeting(
              draft.id == 0 ? value.allocate() : draft.id,
              draft.courseId,
              draft.anchor,
              draft.startMinute,
              draft.endMinute,
              draft.room,
              weekly: draft.weekly,
              topic: draft.topic,
              topicEn: draft.topicEn,
            );
            value.meetings.removeWhere((item) => item.id == draft.id);
            value.meetings.add(item);
          }),
        );
      },
    );
  }

  Future<void> setTime(int current, ValueChanged<int> change) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked != null && mounted) {
      setState(() => change(picked.hour * 60 + picked.minute));
    }
  }
}
