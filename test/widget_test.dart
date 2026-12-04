import 'package:campuslife/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('launches CampusLife', (tester) async {
    await tester.pumpWidget(const CampusLife());
    expect(find.text('CampusLife'), findsOneWidget);
  });
}
