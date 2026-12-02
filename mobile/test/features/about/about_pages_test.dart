import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/features/about/about_strings.dart';
import 'package:titik_bogor/features/about/presentation/about_links.dart';
import 'package:titik_bogor/features/about/presentation/credits_screen.dart';
import 'package:titik_bogor/features/about/presentation/privacy_policy_screen.dart';

void main() {
  testWidgets('the credits page names OpenStreetMap, the routing provider and the fonts', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CreditsScreen()));

    expect(find.text(AboutStrings.creditsTitle), findsOneWidget);
    expect(find.text(AboutStrings.creditsMapAttribution), findsOneWidget);
    expect(find.textContaining('OpenRouteService'), findsOneWidget);
    expect(find.textContaining('Fraunces'), findsOneWidget);
    expect(find.byKey(const Key('show-licenses')), findsOneWidget);
  });

  testWidgets('the privacy page covers data, location, third parties and deleting the account', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PrivacyPolicyScreen()));

    expect(find.text(AboutStrings.privacyTitle), findsOneWidget);
    expect(find.text(AboutStrings.privacyDataHeading), findsOneWidget);
    expect(find.text(AboutStrings.privacyLocationHeading), findsOneWidget);
    expect(find.text(AboutStrings.privacyThirdHeading), findsOneWidget);
    expect(find.text(AboutStrings.privacyRightsHeading), findsOneWidget);
    // No contact email is set in tests, so that section stays out.
    expect(find.text(AboutStrings.privacyContactHeading), findsNothing);
  });

  testWidgets('the profile links open the credits and the privacy pages', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AboutLinks())));

    await tester.tap(find.byKey(const Key('about-credits')));
    await tester.pumpAndSettle();
    expect(find.byType(CreditsScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(CreditsScreen), findsNothing);

    await tester.tap(find.byKey(const Key('about-privacy')));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
  });
}
