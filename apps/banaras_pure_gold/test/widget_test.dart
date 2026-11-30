import 'package:banaras_pure_gold/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders branded overview and demo marker', (tester) async {
    await tester.pumpWidget(const BanarasPlantApp());
    expect(find.text('BANARAS PURE GOLD'), findsOneWidget);
    expect(find.text('Plant Overview'), findsOneWidget);
    expect(find.text('DEMO DATA'), findsOneWidget);
  });

  testWidgets('bottom navigation opens sales module', (tester) async {
    await tester.pumpWidget(const BanarasPlantApp());
    await tester.tap(find.text('Sales').last);
    await tester.pumpAndSettle();
    expect(find.text('Sales & Dispatch'), findsOneWidget);
  });
}
