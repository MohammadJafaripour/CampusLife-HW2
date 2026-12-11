import 'models.dart';

enum DeadlineFilter { all, today, nextSevenDays, overdue }

class CampusDeadline {
  const CampusDeadline({
    required this.item,
    required this.due,
    required this.daysLeft,
    required this.overdue,
  });

  final AcademicItem item;
  final DateTime due;
  final int daysLeft;
  final bool overdue;

  bool matches(DeadlineFilter filter) => switch (filter) {
    DeadlineFilter.all => true,
    DeadlineFilter.today => daysLeft == 0,
    DeadlineFilter.nextSevenDays => !overdue && daysLeft >= 0 && daysLeft < 7,
    DeadlineFilter.overdue => overdue,
  };
}

class DeadlineOverview {
  DeadlineOverview(CampusData data, DateTime when) : _asOf = when.toLocal() {
    _refreshAt = relativeDay(_asOf, 1);
    DateTime dayNumber(DateTime date) =>
        DateTime.utc(date.year, date.month, date.day);

    final today = dayNumber(_asOf);
    final ahead = <CampusDeadline>[];
    final past = <CampusDeadline>[];
    for (final item in data.activeItems) {
      if (item.complete ||
          item.kind == ItemKind.event ||
          item.kind == ItemKind.project) {
        continue;
      }
      final due = item.due?.toLocal();
      if (due == null) continue;
      final overdue = due.isBefore(_asOf);
      final deadline = CampusDeadline(
        item: item,
        due: due,
        daysLeft: dayNumber(due).difference(today).inDays,
        overdue: overdue,
      );
      if (overdue) {
        past.add(deadline);
      } else {
        ahead.add(deadline);
        final afterDue = due.add(const Duration(microseconds: 1));
        if (afterDue.isBefore(_refreshAt)) _refreshAt = afterDue;
      }
    }
    ahead.sort((first, second) => first.due.compareTo(second.due));
    past.sort((first, second) => second.due.compareTo(first.due));
    _deadlines = List.unmodifiable([...ahead, ...past]);
  }

  final DateTime _asOf;
  late final List<CampusDeadline> _deadlines;
  late DateTime _refreshAt;

  bool isCurrent(DateTime time) {
    final local = time.toLocal();
    return local.timeZoneOffset == _asOf.timeZoneOffset &&
        !local.isBefore(_asOf) &&
        local.isBefore(_refreshAt);
  }

  Iterable<CampusDeadline> matching(DeadlineFilter filter) =>
      _deadlines.where((deadline) => deadline.matches(filter));
}
