import 'package:flutter_test/flutter_test.dart';

import 'package:food_rescue/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ZeroHungerApp());
    expect(find.text('Zero Hunger'), findsOneWidget);
  });
}
