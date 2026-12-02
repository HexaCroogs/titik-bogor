import 'package:flutter/material.dart';

/// The map pins: one picture per category (brown Kafe, green Warkop, yellow Warmindo,
/// blue-grey Lainnya). The pictures are in `assets/pins/`.
abstract final class CafePins {
  /// The size a pin is drawn at, in logical pixels. The pictures are exactly three times as big.
  static const double width = 45;
  static const double height = 46;

  /// How far down the picture the tip of the pin is (0 = top, 1 = bottom). The tip, not the
  /// middle of the picture, has to sit on the cafe's location.
  static const double tipFraction = 131 / 138;

  /// For a map marker: puts the tip of the pin on the point.
  static const Alignment markerAlignment = Alignment(0, 1 - 2 * tipFraction);

  /// For scaling: grows or shrinks the pin around its tip, so the tip stays on the point.
  static const Alignment tipAlignment = Alignment(0, 2 * tipFraction - 1);

  /// The picture for a category slug. Anything unknown gets the "Lainnya" pin.
  static String assetFor(String? slug) {
    return switch (slug) {
      'kafe' => 'assets/pins/pin_kafe.png',
      'warkop' => 'assets/pins/pin_warkop.png',
      'warmindo' => 'assets/pins/pin_warmindo.png',
      _ => 'assets/pins/pin_lainnya.png',
    };
  }
}

/// A pin picture for the given category.
class CafePin extends StatelessWidget {
  const CafePin({super.key, required this.slug, this.label});

  /// The category's slug: `kafe`, `warkop`, `warmindo` or `lainnya`.
  final String? slug;

  /// What a screen reader says, for example the cafe's name.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      CafePins.assetFor(slug),
      width: CafePins.width,
      height: CafePins.height,
      semanticLabel: label,
    );
  }
}
