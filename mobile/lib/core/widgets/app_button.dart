import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Full-width button from the design. Shows a spinner while [loading].
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.ghost = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  /// The outlined, transparent style (design: `.btn.ghost`).
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    // While loading the button keeps its colors but ignores taps.
    final VoidCallback? onTap = loading ? () {} : onPressed;

    final child = loading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: ghost ? AppColors.rust : AppColors.card,
            ),
          )
        : Text(label);

    return SizedBox(
      width: double.infinity,
      child: ghost
          ? OutlinedButton(onPressed: onTap, child: child)
          : FilledButton(onPressed: onTap, child: child),
    );
  }
}
