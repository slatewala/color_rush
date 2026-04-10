import 'package:flutter_test/flutter_test.dart';

import 'package:color_rush/main.dart';

void main() {
  testWidgets('App renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ColorRushApp());
    await tester.pump();

    expect(find.text('COLOR\nRUSH'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
  });
}
