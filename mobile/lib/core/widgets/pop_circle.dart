import 'package:flutter/material.dart';

import '../motion/app_motion.dart';

/// A tinted circle that pops in (grows past full size, then settles).
class PopCircle extends StatefulWidget {
  const PopCircle({super.key, required this.tint, required this.child, this.size = 96});

  final Color tint;
  final Widget child;
  final double size;

  @override
  State<PopCircle> createState() => _PopCircleState();
}

class _PopCircleState extends State<PopCircle> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.pop,
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(begin: 0.3, end: 1.12).chain(CurveTween(curve: Curves.easeOut)),
      weight: 70,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.12, end: 1).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 30,
    ),
  ]).animate(_controller);

  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.7, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the "remove animations" accessibility setting.
    if (MediaQuery.disableAnimationsOf(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          width: widget.size,
          height: widget.size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: widget.tint, shape: BoxShape.circle),
          child: widget.child,
        ),
      ),
    );
  }
}
