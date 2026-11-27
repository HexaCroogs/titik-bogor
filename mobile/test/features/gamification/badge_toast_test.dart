import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/features/gamification/data/gamification_models.dart';
import 'package:titik_bogor/features/gamification/presentation/badge_toast.dart';

const pengulas = BadgeSummary(
  id: 11,
  code: 'reviewer',
  name: 'Pengulas',
  description: '3 ulasan',
  icon: '\u{270D}\u{FE0F}',
);

const penjelajah = BadgeSummary(
  id: 4,
  code: 'explorer',
  name: 'Penjelajah',
  description: '5 tempat berbeda',
  icon: '\u{1F9ED}',
);

/// A screen with one button that shows the toasts for [badges].
Future<void> pumpHost(WidgetTester tester, List<BadgeSummary> badges) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              key: const Key('show'),
              onPressed: () => showBadgeToasts(Overlay.of(context, rootOverlay: true), badges),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> show(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('show')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the badge with its icon, name and description', (tester) async {
    await pumpHost(tester, const [pengulas]);
    await show(tester);

    expect(find.byKey(const Key('badge-toast-reviewer')), findsOneWidget);
    expect(find.text(AppStrings.newBadge('Pengulas')), findsOneWidget);
    expect(find.text('3 ulasan'), findsOneWidget);
    expect(find.text('\u{270D}\u{FE0F}'), findsOneWidget);
  });

  testWidgets('stays for about three seconds and then leaves by itself', (tester) async {
    await pumpHost(tester, const [pengulas]);
    await show(tester);

    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('badge-toast-reviewer')), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('badge-toast-reviewer')), findsNothing);
  });

  testWidgets('tapping the toast closes it early', (tester) async {
    await pumpHost(tester, const [pengulas]);
    await show(tester);

    await tester.tap(find.byKey(const Key('badge-toast-reviewer')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('badge-toast-reviewer')), findsNothing);
  });

  testWidgets('several badges are shown one after the other', (tester) async {
    await pumpHost(tester, const [pengulas, penjelajah]);
    await show(tester);

    expect(find.byKey(const Key('badge-toast-reviewer')), findsOneWidget);
    expect(find.byKey(const Key('badge-toast-explorer')), findsNothing);

    await tester.pump(badgeToastDuration);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('badge-toast-reviewer')), findsNothing);
    expect(find.byKey(const Key('badge-toast-explorer')), findsOneWidget);

    await tester.pump(badgeToastDuration);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('badge-toast-explorer')), findsNothing);
  });

  testWidgets('no badges, no toast', (tester) async {
    await pumpHost(tester, const []);
    await show(tester);

    expect(find.textContaining('Badge baru'), findsNothing);
  });
}
