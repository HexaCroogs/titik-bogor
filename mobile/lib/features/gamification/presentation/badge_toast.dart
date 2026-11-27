import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../data/gamification_models.dart';

/// How long each badge toast stays on screen.
const badgeToastDuration = Duration(seconds: 3);

/// Shows each of [badges] as a toast at the top of the screen, one after the
/// other, for about three seconds each. Tapping a toast closes it early.
///
/// Take the [overlay] before the screen that unlocked the badge closes:
/// `Overlay.of(context, rootOverlay: true)`. The toast lives in that overlay, so it
/// stays when the form or the screen is gone.
void showBadgeToasts(OverlayState overlay, List<BadgeSummary> badges) {
  if (badges.isEmpty) return;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _BadgeToast(badges: badges, onDone: () => entry.remove()),
  );

  overlay.insert(entry);
}

class _BadgeToast extends StatefulWidget {
  const _BadgeToast({required this.badges, required this.onDone});

  final List<BadgeSummary> badges;
  final VoidCallback onDone;

  @override
  State<_BadgeToast> createState() => _BadgeToastState();
}

class _BadgeToastState extends State<_BadgeToast> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 240),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<double> _slide = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.emphasized,
    reverseCurve: Curves.easeIn,
  );

  Timer? _timer;
  int _index = 0;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _enter();
  }

  void _enter() {
    _leaving = false;
    _controller.forward(from: 0);
    _timer = Timer(badgeToastDuration, _leave);
  }

  Future<void> _leave() async {
    if (_leaving) return;

    _leaving = true;
    _timer?.cancel();

    await _controller.reverse();

    if (!mounted) return;

    if (_index + 1 < widget.badges.length) {
      setState(() => _index++);
      _enter();
    } else {
      widget.onDone();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = widget.badges[_index];
    final textTheme = Theme.of(context).textTheme;

    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 16,
      right: 16,
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, -0.4), end: Offset.zero).animate(_slide),
          child: Semantics(
            liveRegion: true,
            child: GestureDetector(
              key: Key('badge-toast-${badge.code}'),
              behavior: HitTestBehavior.opaque,
              onTap: _leave,
              child: Material(
                color: AppColors.card,
                elevation: 6,
                shadowColor: AppColors.ink.withValues(alpha: 0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.gold),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    spacing: 12,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0x33D89A3F),
                          shape: BoxShape.circle,
                        ),
                        child: Text(badge.icon, style: const TextStyle(fontSize: 22)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.newBadge(badge.name),
                              style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
                            ),
                            Text(badge.description, style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
