import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'data/models.dart';
import 'design.dart';

extension CampusDates on BuildContext {
  String calendarDate(
    DateTime date, {
    bool year = false,
    bool weekday = false,
  }) {
    final material = MaterialLocalizations.of(this);
    if (!persian && year && weekday) return material.formatFullDate(date);
    final parts = Jalali.fromDateTime(date).formatter;
    final label = persian
        ? digits('${parts.d} ${parts.mN}${year ? ' ${parts.yyyy}' : ''}')
        : year
        ? material.formatShortDate(date)
        : material.formatShortMonthDay(date);
    if (!weekday) return label;
    return '${weekdayName(date.weekday)}${tr('،', ',')} $label';
  }

  String weekdayName(int weekday) => (persian
      ? const [
          'دوشنبه',
          'سه‌شنبه',
          'چهارشنبه',
          'پنجشنبه',
          'جمعه',
          'شنبه',
          'یکشنبه',
        ]
      : const [
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
          'Sunday',
        ])[weekday - 1];

  String minuteLabel(int minute) => digits(
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}',
  );

  String clockTime(DateTime time) => minuteLabel(time.hour * 60 + time.minute);

  String monthTitle(DateTime date) {
    if (!persian) return MaterialLocalizations.of(this).formatMonthYear(date);
    final value = Jalali.fromDateTime(date).formatter;
    return digits('${value.mN} ${value.yyyy}');
  }
}

DateTime startOfWeek(DateTime day, int firstDay) =>
    relativeDay(day, -((day.weekday - firstDay) % 7));

DateTime monthFirst(DateTime date, bool jalali) => shiftMonth(date, 0, jalali);

DateTime shiftMonth(DateTime date, int offset, bool jalali) {
  if (!jalali) return DateTime(date.year, date.month + offset);
  final value = Jalali.fromDateTime(date);
  return Jalali(value.year, value.month, 1).addMonths(offset).toDateTime();
}

int monthDay(DateTime date, bool jalali) =>
    jalali ? Jalali.fromDateTime(date).day : date.day;

Future<DateTime?> pickCampusDate(BuildContext context, DateTime initial) {
  if (!context.persian) {
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(initial.year < 1900 ? initial.year : 1900),
      lastDate: DateTime(initial.year > 2100 ? initial.year + 1 : 2101),
    );
  }
  final value = Jalali.fromDateTime(initial);
  var year = value.year;
  var month = value.month;
  var day = value.day;
  final from = year < 1300 ? year : 1300;
  final to = year > 1480 ? year : 1480;
  return showDialog<DateTime>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final max = Jalali(year, month, 1).monthLength;
        if (day > max) day = max;
        return AlertDialog(
          title: const Text('انتخاب تاریخ شمسی'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: year,
                decoration: const InputDecoration(labelText: 'سال'),
                items: [
                  for (var i = from; i <= to; i++)
                    DropdownMenuItem(value: i, child: Text(context.digits(i))),
                ],
                onChanged: (value) => setState(() => year = value!),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: month,
                decoration: const InputDecoration(labelText: 'ماه'),
                items: [
                  for (var i = 1; i <= 12; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(Jalali(year, i, 1).formatter.mN),
                    ),
                ],
                onChanged: (value) => setState(() => month = value!),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                key: ValueKey(max),
                initialValue: day,
                decoration: const InputDecoration(labelText: 'روز'),
                items: [
                  for (var i = 1; i <= max; i++)
                    DropdownMenuItem(value: i, child: Text(context.digits(i))),
                ],
                onChanged: (value) => setState(() => day = value!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, Jalali(year, month, day).toDateTime()),
              child: const Text('انتخاب'),
            ),
          ],
        );
      },
    ),
  );
}
