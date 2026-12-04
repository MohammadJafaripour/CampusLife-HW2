import 'models.dart';

enum AgendaType { session, assignment, project, assessment, event }

class AgendaEntry {
  const AgendaEntry({
    required this.time,
    required this.type,
    required this.courseId,
    this.meeting,
    this.item,
  });
  final DateTime time;
  final AgendaType type;
  final int? courseId;
  final Meeting? meeting;
  final AcademicItem? item;

  static AgendaEntry fromItem(AcademicItem item) => AgendaEntry(
    time: item.due!,
    courseId: item.courseId,
    item: item,
    type: switch (item.kind) {
      ItemKind.assignment => AgendaType.assignment,
      ItemKind.phase || ItemKind.project => AgendaType.project,
      ItemKind.exam || ItemKind.quiz => AgendaType.assessment,
      ItemKind.event => AgendaType.event,
    },
  );

  static AgendaEntry fromMeeting(Meeting meeting, DateTime date) => AgendaEntry(
    time: DateTime(
      date.year,
      date.month,
      date.day,
      meeting.startMinute ~/ 60,
      meeting.startMinute % 60,
    ),
    type: AgendaType.session,
    courseId: meeting.courseId,
    meeting: meeting,
  );
}

List<AgendaEntry> dayAgenda(CampusData data, DateTime day) => [
  for (final meeting in data.meetingsOn(day))
    AgendaEntry.fromMeeting(meeting, day),
  for (final item in data.activeItems)
    if (item.due != null && sameDay(item.due!, day)) AgendaEntry.fromItem(item),
]..sort((first, next) => first.time.compareTo(next.time));

List<AgendaEntry> upcomingAgenda(CampusData data, DateTime now) => [
  for (final item in data.activeItems)
    if (!item.complete && item.due != null && !item.due!.isBefore(now))
      AgendaEntry.fromItem(item),
]..sort((first, next) => first.time.compareTo(next.time));
