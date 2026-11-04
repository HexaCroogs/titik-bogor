import 'package:flutter/material.dart';

import '../motion/app_motion.dart';
import '../theme/app_colors.dart';

/// Full-width button from the design. Shrinks slightly while pressed and
/// shows a spinner while [loading].
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.ghost = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  /// The outlined, transparent style (design: `.btn.ghost`).
  final bool ghost;

  /// Red fill, for destructive actions like deleting the account.
  final bool danger;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    // While loading the button keeps its colors but ignores taps.
    final VoidCallback? onTap = widget.loading ? () {} : widget.onPressed;

    final child = widget.loading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: widget.ghost ? AppColors.rust : AppColors.card,
            ),
          )
        : Text(widget.label);

    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: AppMotion.press,
        curve: Curves.easeOut,
        child: SizedBox(
          width: double.infinity,
          child: widget.ghost
              ? OutlinedButton(onPressed: onTap, child: child)
              : FilledButton(
                  style: widget.danger
                      ? FilledButton.styleFrom(backgroundColor: AppColors.red)
                      : null,
                  onPressed: onTap,
                  child: child,
                ),
        ),
      ),
    );
  }
}
