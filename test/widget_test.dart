import 'package:flutter_test/flutter_test.dart';

import 'package:falidapp/main.dart';

void main() {
  testWidgets('App boots into login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('FalidAi'), findsOneWidget);
  });
}
