import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/widgets/count_up.dart';

void main() {
  testWidgets('CountUp counts from zero up to the value', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CountUp(value: 1284)));

    expect(find.text('0'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    final midway = tester.widget<Text>(find.byType(Text)).data;
    expect(midway, isNot('0'));
    expect(midway, isNot('1.284'));

    await tester.pumpAndSettle();
    expect(find.text('1.284'), findsOneWidget);
  });
}
