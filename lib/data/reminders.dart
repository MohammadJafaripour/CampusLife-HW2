import 'agenda.dart';
import 'models.dart';
import 'store.dart';

class CampusReminder {
  const CampusReminder(this.key, this.at, this.entry);
  final String key;
  final DateTime at;
  final AgendaEntry entry;

  Map<String, Object?> platformArgs(CampusData data) {
    final course = data.course(entry.courseId);
    final item = entry.item;
    final fa = data.settings.locale == 'fa';
    final courseName = course == null
        ? ''
        : fa
        ? course.title
        : course.english ?? course.title;
    final headline = item == null
        ? courseName
        : fa
        ? item.title
        : item.english ?? item.title;
    final description = item == null
        ? (fa
              ? 'یادآور کلاس • ${entry.meeting!.room}'
              : 'Class reminder • Room ${entry.meeting!.room}')
        : courseName.isEmpty
        ? (fa ? 'یادآور رویداد' : 'Event reminder')
        : courseName;
    return {
      'key': key,
      'at': at.millisecondsSinceEpoch,
      'label': headline,
      'description': description,
      'target': item == null
          ? 'meeting:${entry.meeting!.id}:${entry.time.millisecondsSinceEpoch}'
          : 'item:${item.id}',
    };
  }
}

List<CampusReminder> reminderPlan(CampusData data, DateTime now) {
  CampusReminder? upcoming(AgendaEntry entry, int minutes, String key) {
    if (minutes < 0 || !entry.time.isAfter(now)) return null;
    final at = entry.time.subtract(Duration(minutes: minutes));
    if (!at.isAfter(now)) return null;
    return CampusReminder(key, at, entry);
  }

  final plan = <CampusReminder>[];
  for (final entry in upcomingAgenda(data, now)) {
    final item = entry.item!;
    final reminder = upcoming(
      entry,
      item.remindMinutes ?? data.settings.reminderMinutes,
      'item-${item.id}',
    );
    if (reminder != null) plan.add(reminder);
  }
  for (var offset = 0; offset < 21; offset++) {
    final day = relativeDay(now, offset);
    for (final meeting in data.meetingsOn(day)) {
      final entry = AgendaEntry.fromMeeting(meeting, day);
      final reminder = upcoming(
        entry,
        data.settings.reminderMinutes,
        'session-${meeting.id}-${day.month}-${day.day}',
      );
      if (reminder != null) plan.add(reminder);
    }
  }
  return plan..sort((left, right) => left.at.compareTo(right.at));
}

Future<void> syncCampusReminders(CampusStore store) async {
  final data = store.data;
  final plan = data.settings.alerts
      ? reminderPlan(data, store.now())
      : const <CampusReminder>[];
  await campusPlatform.invokeMethod<void>('syncReminders', {
    'plan': plan.map((item) => item.platformArgs(data)).toList(),
    'language': data.settings.locale,
  });
}
