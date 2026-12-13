import 'package:flutter_test/flutter_test.dart';
import 'package:ninety/main.dart';

void main() {
  testWidgets('NINETY app renders its dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const NinetyApp());
    expect(find.text('NINETY'), findsOneWidget);
    expect(find.text('امروز، فرصت تازه'), findsOneWidget);
  });
}
