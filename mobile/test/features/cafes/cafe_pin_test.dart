import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:titik_bogor/features/cafes/presentation/map_focus.dart';
import 'package:titik_bogor/features/cafes/presentation/widgets/cafe_pin.dart';

const _slugs = ['kafe', 'warkop', 'warmindo', 'lainnya'];

void main() {
  group('CafePins.assetFor', () {
    test('every category has its own picture', () {
      expect(CafePins.assetFor('kafe'), 'assets/pins/pin_kafe.png');
      expect(CafePins.assetFor('warkop'), 'assets/pins/pin_warkop.png');
      expect(CafePins.assetFor('warmindo'), 'assets/pins/pin_warmindo.png');
      expect(CafePins.assetFor('lainnya'), 'assets/pins/pin_lainnya.png');
    });

    test('an unknown or missing category gets the Lainnya pin', () {
      expect(CafePins.assetFor('toko-roti'), 'assets/pins/pin_lainnya.png');
      expect(CafePins.assetFor(null), 'assets/pins/pin_lainnya.png');
    });

    test('each picture exists in the three sharpness levels', () {
      for (final slug in _slugs) {
        final path = CafePins.assetFor(slug);

        expect(File(path).existsSync(), isTrue, reason: path);
        expect(File(path.replaceFirst('assets/pins/', 'assets/pins/2.0x/')).existsSync(), isTrue);
        expect(File(path.replaceFirst('assets/pins/', 'assets/pins/3.0x/')).existsSync(), isTrue);
      }
    });

    test('the app declares the pins folder', () {
      expect(File('pubspec.yaml').readAsStringSync(), contains('assets/pins/'));
    });
  });

  test('the tip of the pin sits on the point, whatever the scale', () {
    expect(CafePins.markerAlignment.y, lessThan(0));
    expect(CafePins.markerAlignment.y, greaterThan(-1));
    expect(CafePins.tipAlignment.y, closeTo(-CafePins.markerAlignment.y, 1e-9));
  });

  testWidgets('CafePin draws the picture of its category', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: CafePin(slug: 'warkop', label: 'Warkop Pak Eko')),
      ),
    );

    expect(find.image(const AssetImage('assets/pins/pin_warkop.png')), findsOneWidget);
    expect(tester.getSize(find.byType(Image)), const Size(CafePins.width, CafePins.height));
  });

  group('MapFocus', () {
    test('zooms in from far away', () {
      expect(MapFocus.zoomFor(13), MapFocus.zoom);
    });

    test('never zooms out', () {
      expect(MapFocus.zoomFor(18), 18);
    });

    test('glides in a straight line between two points', () {
      const from = LatLng(-6.0, 106.0);
      const to = LatLng(-7.0, 107.0);

      expect(MapFocus.between(from, to, 0), from);
      expect(MapFocus.between(from, to, 1), to);
      expect(MapFocus.between(from, to, 0.5).latitude, closeTo(-6.5, 1e-9));
      expect(MapFocus.between(from, to, 0.5).longitude, closeTo(106.5, 1e-9));
    });
  });
}

