import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/widgets/confetti_burst.dart';

void main() {
  testWidgets('the confetti plays to the very last frame without an error', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(width: 400, height: 800, child: ConfettiBurst()),
      ),
    );

    // Step through the whole 2.2 second animation, including the final frame.
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('the confetti draws nothing when animations are turned off', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: SizedBox(width: 400, height: 800, child: ConfettiBurst()),
        ),
      ),
    );

    expect(find.byType(Text), findsNothing);
  });
}
