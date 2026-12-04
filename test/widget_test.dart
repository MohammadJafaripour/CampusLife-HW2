import 'package:campuslife/data/store.dart';
import 'package:campuslife/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('changes language and navigates from onboarding', (tester) async {
    final storage = MemoryCampusStorage();
    await tester.pumpWidget(CampusLife(storage: storage));
    await tester.pumpAndSettle();
    await tester.tap(find.text('شروع'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start using CampusLife'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Courses'), findsNWidgets(2));
  });
}
