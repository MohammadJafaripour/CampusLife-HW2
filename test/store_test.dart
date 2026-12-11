import 'dart:convert';
import 'dart:io';

import 'package:campuslife/data/models.dart';
import 'package:campuslife/data/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 4, 9);

  test(
    'sets fresh profile defaults and migrates an old sample profile once',
    () async {
      final storage = MemoryCampusStorage();
      final store = CampusStore(storage, clock: () => now);
      addTearDown(store.dispose);
      await store.load();

      expect(store.data.settings.name, 'محمد جعفری پور');
      expect(store.data.settings.gpa, 16.74);
      final previous = jsonDecode(store.export()) as Map<String, dynamic>;
      final legacy = previous['settings'] as Map<String, dynamic>;
      legacy.remove('profileDefaultsVersion');
      legacy['name'] = 'حسین احمدی';
      legacy['english'] = 'Hossein Ahmadi';
      legacy['gpa'] = 18.45;
      await storage.write(jsonEncode(previous));
      await store.load();
      expect(store.data.settings.name, StudentSettings.defaultName);
      expect(store.data.settings.gpa, StudentSettings.defaultGpa);
      expect((await storage.read()), contains('"profileDefaultsVersion":1'));

      legacy['gpa'] = 17.5;
      legacy['avatar'] = 'saved-photo';
      await store.restore(jsonEncode(previous));
      expect(store.data.settings.name, StudentSettings.defaultName);
      expect(store.data.settings.gpa, 17.5);
      expect(store.data.settings.avatar, 'saved-photo');

      legacy['name'] = 'Other student';
      legacy['english'] = null;
      await store.restore(jsonEncode(previous));
      expect(store.data.settings.name, 'Other student');
      expect(store.data.settings.gpa, 17.5);
      expect(store.data.settings.avatar, 'saved-photo');
    },
  );

  test('serializes edits and persists changes into the next launch', () async {
    final folder = await Directory.systemTemp.createTemp('campuslife-test');
    addTearDown(() => folder.delete(recursive: true));
    final storage = FileCampusStorage(File('${folder.path}/campuslife.json'));
    final store = CampusStore(storage, clock: () => now);
    await store.load();

    await Future.wait([
      store.edit((data) => data.settings.name = 'Student'),
      store.edit((data) => data.item(15)!.checklist.last.done = true),
      store.edit((data) => data.settings.locale = 'en'),
    ]);
    final reopened = CampusStore(
      storage,
      clock: () => now.add(const Duration(days: 4)),
    );
    await reopened.load();
    expect(reopened.data.settings.name, 'Student');
    expect(reopened.data.settings.locale, 'en');
    expect(reopened.data.item(15)!.checked, 3);
    expect(reopened.data.item(15)!.date, store.data.item(15)!.date);
  });

  test(
    'rejects invalid backups without replacing the current snapshot',
    () async {
      final store = CampusStore(MemoryCampusStorage(), clock: () => now);
      await store.load();
      final original = store.export();
      await expectLater(
        store.restore('{"app":"CampusLife","version":42}'),
        throwsFormatException,
      );
      expect(store.export(), original);
      await store.edit((data) => data.removeCourse(3));
      expect(store.data.item(15), isNull);
      await store.restore(original);
      expect(store.data.item(15), isNotNull);
    },
  );

  test('tracks original due date, later extensions, completion and reopened status', () {
    final due = now.add(const Duration(days: 1));
    final item = AcademicItem(
      1,
      ItemKind.assignment,
      'Practice',
      date: due,
      checklist: [CheckItem('Step')],
    );
    expect(item.statusAt(now), ItemStatus.notStarted);
    item.checklist.single.done = true;
    expect(item.statusAt(now), ItemStatus.inProgress);
    final extended = due.add(const Duration(days: 1));
    item.extensions.add(DeadlineExtension(extended, now, 'Lab rescheduled'));
    expect(item.statusAt(due), ItemStatus.extended);
    expect(item.date, due);
    final after = extended.add(const Duration(minutes: 1));
    expect(item.statusAt(after), ItemStatus.overdue);
    item.complete = true;
    expect(item.statusAt(after), ItemStatus.completed);
    item.complete = false;
    expect(item.statusAt(after), ItemStatus.overdue);
  });
}
