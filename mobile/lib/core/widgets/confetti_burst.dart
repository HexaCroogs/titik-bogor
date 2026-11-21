import 'dart:math' as math;

import 'package:flutter/material.dart';

class _Piece {
  const _Piece({
    required this.x,
    required this.delay,
    required this.size,
    required this.emoji,
    required this.spin,
  });

  final double x;
  final double delay;
  final double size;
  final String emoji;
  final double spin;
}

/// A shower of falling emoji for a success screen (design: `confetti()`).
/// It plays once, takes no touches and is skipped when animations are off.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.count = 32});

  final int count;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  static const _emoji = ['\u{1F389}', '\u2728', '\u2615', '\u{1F38A}', '\u2B50'];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  late final List<_Piece> _pieces = () {
    final random = math.Random(7);

    return List.generate(widget.count, (i) {
      return _Piece(
        x: random.nextDouble(),
        delay: random.nextDouble() * 0.35,
        size: 16 + random.nextDouble() * 10,
        emoji: _emoji[random.nextInt(_emoji.length)],
        spin: (random.nextDouble() - 0.5) * 6,
      );
    });
  }();

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  for (final piece in _pieces)
                    _fallingPiece(piece, constraints.maxWidth, constraints.maxHeight),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _fallingPiece(_Piece piece, double width, double height) {
    final t = ((_controller.value - piece.delay) / (1 - piece.delay)).clamp(0.0, 1.0);
    final eased = Curves.easeIn.transform(t);
    // Fades out over the last 30% of the fall. Rounding can push this just
    // below zero on the final frame, and Opacity refuses values outside 0..1.
    final opacity = (t < 0.7 ? 1.0 : 1 - (t - 0.7) / 0.3).clamp(0.0, 1.0).toDouble();

    return Positioned(
      left: piece.x * (width - piece.size),
      top: -30 + eased * (height + 60),
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: t * piece.spin * math.pi,
          child: Text(piece.emoji, style: TextStyle(fontSize: piece.size)),
        ),
      ),
    );
  }
}
