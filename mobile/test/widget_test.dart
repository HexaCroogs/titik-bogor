import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/features/health/data/health_repository.dart';

void main() {
  testWidgets('shows the API status when the health check succeeds',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthStatusProvider.overrideWith((ref) async => 'ok'),
        ],
        child: const TitikBogorApp(),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('API status: ok'), findsOneWidget);
  });
}