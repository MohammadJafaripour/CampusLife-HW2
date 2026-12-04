import 'package:campuslife/data/agenda.dart';
import 'package:campuslife/data/models.dart';
import 'package:campuslife/data/reminders.dart';
import 'package:campuslife/data/store.dart';
import 'package:campuslife/dates.dart';
import 'package:campuslife/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shamsi_date/shamsi_date.dart';

void main() {
  final now = DateTime(2026, 12, 4, 9);

  Future<MemoryCampusStorage> demo({
    String locale = 'en',
    String theme = 'light',
  }) async {
    final storage = MemoryCampusStorage();
    final store = CampusStore(storage, clock: () => now);
    await store.load();
    await store.edit((data) {
      data.settings.onboarded = true;
      data.settings.locale = locale;
      data.settings.theme = theme;
    });
    store.dispose();
    return storage;
  }

  test('recurring sessions detect overlaps but allow back-to-back classes', () {
    final first = Meeting(1, 1, now, 480, 600, 'A');
    expect(
      first.overlaps(
        Meeting(2, 1, relativeDay(now, 7), 570, 660, 'B', weekly: false),
      ),
      isTrue,
    );
    expect(first.overlaps(Meeting(3, 1, now, 600, 660, 'C')), isFalse);
    expect(
      first.overlaps(Meeting(4, 1, relativeDay(now, 1), 480, 600, 'D')),
      isFalse,
    );
    expect(first.occursOn(relativeDay(now, 7)), isTrue);
  });

  test('Jalali month and week navigation cross a new year', () {
    final esfand = Jalali(1404, 12, 20).toDateTime();
    final farvardin = shiftMonth(esfand, 1, true);
    expect(Jalali.fromDateTime(farvardin), Jalali(1405, 1, 1));
    expect(monthDay(farvardin, true), 1);
    expect(monthFirst(esfand, true), Jalali(1404, 12, 1).toDateTime());
    expect(
      startOfWeek(farvardin, DateTime.saturday).weekday,
      DateTime.saturday,
    );
  });

  test('archive keeps activity data and removes old classes from the active agenda', () async {
    final store = CampusStore(await demo(), clock: () => now);
    await store.load();
    final old = store.data.active!.id;
    expect(
      dayAgenda(
        store.data,
        now,
      ).any((entry) => entry.type == AgendaType.session),
      isTrue,
    );
    await store.edit((data) {
      data.active!.archived = true;
      data.semesters.add(
        Semester(
          data.allocate(),
          'New term',
          dateOnly(now),
          relativeDay(now, 90),
        ),
      );
    });
    expect(store.data.coursesIn(store.data.active!.id), isEmpty);
    expect(store.data.coursesIn(old), hasLength(5));
    expect(store.data.item(15)!.checklist, hasLength(3));
    expect(
      dayAgenda(
        store.data,
        now,
      ).where((entry) => entry.type == AgendaType.session),
      isEmpty,
    );
  });

  test(
    'reschedules an extended reminder and cancels it after completion',
    () async {
      final store = CampusStore(await demo(), clock: () => now);
      await store.load();
      DateTime? trigger() => reminderPlan(
        store.data,
        now,
      ).where((entry) => entry.key == 'item-15').firstOrNull?.at;
      final first = trigger();
      expect(first, isNotNull);
      await store.edit((data) {
        final item = data.item(15)!;
        item.extensions.add(
          DeadlineExtension(
            relativeDay(item.due!, 2).add(const Duration(hours: 18)),
            now,
            'New deadline',
          ),
        );
      });
      expect(trigger(), isNot(first));
      await store.edit((data) => data.item(15)!.complete = true);
      expect(trigger(), isNull);
    },
  );

  test(
    'keeps a pending inexact alarm while its activity is still ahead',
    () async {
      final store = CampusStore(await demo(), clock: () => now);
      await store.load();
      await store.edit((data) {
        data.item(23)!.date = now.add(const Duration(minutes: 30));
        data.item(23)!.remindMinutes = 60;
      });
      final candidate = reminderPlan(
        store.data,
        now,
      ).firstWhere((item) => item.key == 'item-23');
      expect(candidate.at.isBefore(now), isTrue);
      expect(candidate.entry.time.isAfter(now), isTrue);
    },
  );

  testWidgets('edits the assignment checklist and persists progress', (
    tester,
  ) async {
    final storage = await demo();
    await tester.pumpWidget(CampusLife(storage: storage, clock: () => now));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Data Structures'));
    await tester.pumpAndSettle();
    expect(find.text('Checklist (2 of 3)'), findsOneWidget);
    await tester.tap(find.text('AVL rotations'));
    await tester.pumpAndSettle();
    expect(find.text('Checklist (3 of 3)'), findsOneWidget);
    final snapshot = CampusStore.decode((await storage.read())!);
    expect(snapshot.item(15)!.checked, 3);
  });

  testWidgets('adds a calendar event while showing the selected day', (
    tester,
  ) async {
    final storage = await demo();
    await tester.pumpWidget(CampusLife(storage: storage, clock: () => now));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Campus demo',
    );
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final snapshot = CampusStore.decode((await storage.read())!);
    expect(
      snapshot.items.any(
        (item) => item.title == 'Campus demo' && sameDay(item.date!, now),
      ),
      isTrue,
    );
    final event = find.text('Campus demo');
    await tester.scrollUntilVisible(
      event,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(event);
    await tester.pumpAndSettle();
    expect(find.text('Campus demo'), findsOneWidget);
  });

  testWidgets('opens the primary destinations on a narrow RTL dark screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      CampusLife(
        storage: await demo(locale: 'fa', theme: 'dark'),
        clock: () => now,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(NavigationBar))),
      TextDirection.rtl,
    );
    expect(
      Theme.of(tester.element(find.byType(NavigationBar))).brightness,
      Brightness.dark,
    );
    for (final label in ['برنامه', 'دروس', 'تقویم', 'پروفایل', 'خانه']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
