import 'package:campuslife/data/deadlines.dart';
import 'package:campuslife/data/mock_data.dart';
import 'package:campuslife/data/models.dart';
import 'package:campuslife/data/store.dart';
import 'package:campuslife/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 11, 23, 45);

  test(
    'uses the local date, exact due time, extensions, and active semester',
    () {
      final data = makeMockData(now);
      data.items
        ..clear()
        ..addAll([
          AcademicItem(
            31,
            ItemKind.assignment,
            'Due tonight',
            courseId: 3,
            date: DateTime(2026, 12, 11, 23, 59),
          ),
          AcademicItem(
            32,
            ItemKind.quiz,
            'Due tomorrow',
            courseId: 3,
            date: DateTime(2026, 12, 12, 0, 5),
          ),
          AcademicItem(
            33,
            ItemKind.exam,
            'Due earlier today',
            courseId: 3,
            date: DateTime(2026, 12, 11, 23),
          ),
          AcademicItem(
            34,
            ItemKind.assignment,
            'Extended',
            courseId: 3,
            date: DateTime(2026, 12, 10),
            extensions: [DeadlineExtension(DateTime(2026, 12, 17), now, '')],
          ),
          AcademicItem(
            35,
            ItemKind.assignment,
            'Outside the week',
            courseId: 3,
            date: DateTime(2026, 12, 18),
          ),
          AcademicItem(
            36,
            ItemKind.assignment,
            'Completed',
            courseId: 3,
            date: DateTime(2026, 12, 12),
            complete: true,
          ),
          AcademicItem(
            37,
            ItemKind.assignment,
            'Archived',
            courseId: 8,
            date: DateTime(2026, 12, 12),
          ),
          AcademicItem(
            38,
            ItemKind.event,
            'Personal event',
            date: DateTime(2026, 12, 12),
          ),
        ]);

      final overview = DeadlineOverview(data, now);
      Iterable<int> ids(DeadlineFilter filter) =>
          overview.matching(filter).map((deadline) => deadline.item.id);
      expect(ids(DeadlineFilter.all), [31, 32, 34, 35, 33]);
      expect(ids(DeadlineFilter.nextSevenDays), [31, 32, 34]);
      expect(ids(DeadlineFilter.today), [31, 33]);
      expect(ids(DeadlineFilter.overdue), [33]);
      expect(overview.matching(DeadlineFilter.all).elementAt(1).daysLeft, 1);
      expect(overview.matching(DeadlineFilter.all).elementAt(2).daysLeft, 6);
      expect(overview.isCurrent(DateTime(2026, 12, 12)), isFalse);
    },
  );

  test(
    'refreshes the shared deadline list after data or clock changes',
    () async {
      var clock = now;
      final store = CampusStore(MemoryCampusStorage(), clock: () => clock);
      addTearDown(store.dispose);
      await store.load();

      final original = store.deadlines;
      expect(store.deadlines, same(original));
      await store.edit((data) {
        final item = data.item(15)!;
        item.extensions.add(DeadlineExtension(DateTime(2026, 12, 18), now, ''));
      });
      final revised = store.deadlines;
      final extended = revised
          .matching(DeadlineFilter.all)
          .firstWhere((i) => i.item.id == 15);
      expect(extended.daysLeft, 7);
      expect(extended.due, DateTime(2026, 12, 18));
      expect(revised, isNot(same(original)));
      clock = DateTime(2026, 12, 12);
      expect(store.deadlines, isNot(same(revised)));
    },
  );

  testWidgets('home opens the matching filter and upcoming deadline details', (
    tester,
  ) async {
    final storage = MemoryCampusStorage();
    final setup = CampusStore(storage, clock: () => now);
    await setup.load();
    await setup.edit((data) {
      data.settings.onboarded = true;
      data.settings.locale = 'en';
      data.items.clear();
      data.items.add(
        AcademicItem(
          data.allocate(),
          ItemKind.assignment,
          'Read the chapter',
          courseId: 3,
          date: DateTime(2026, 12, 12, 0, 5),
          remindMinutes: -1,
        ),
      );
    });
    setup.dispose();

    await tester.pumpWidget(CampusLife(storage: storage, clock: () => now));
    await tester.pumpAndSettle();
    final near = find.text('Next 7 days');
    await tester.scrollUntilVisible(
      near,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(near);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Next 7 days'))
          .selected,
      isTrue,
    );
    expect(find.text('Device notifications are off.'), findsOneWidget);
    expect(find.text('1 day left'), findsOneWidget);
    await tester.tap(find.text('Read the chapter'));
    await tester.pumpAndSettle();
    expect(find.text('Read the chapter'), findsOneWidget);
  });
}
