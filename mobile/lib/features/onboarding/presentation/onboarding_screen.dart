import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import 'onboarding_controller.dart';

class _SlideData {
  const _SlideData({
    required this.emoji,
    required this.accent,
    required this.tint,
    required this.label,
    required this.title,
    required this.body,
  });

  final String emoji;
  final Color accent;
  final Color tint;
  final String label;
  final String title;
  final String body;
}

const _slides = [
  _SlideData(
    emoji: '\u{1F5FA}\u{FE0F}',
    accent: AppColors.rust,
    tint: Color(0x1FB8481F),
    label: AppStrings.onb1Label,
    title: AppStrings.onb1Title,
    body: AppStrings.onb1Body,
  ),
  _SlideData(
    emoji: '\u{1F4CD}',
    accent: Color(0xFFCF9522),
    tint: Color(0x33D89A3F),
    label: AppStrings.onb2Label,
    title: AppStrings.onb2Title,
    body: AppStrings.onb2Body,
  ),
  _SlideData(
    emoji: '\u{1F3C6}',
    accent: AppColors.green,
    tint: Color(0x244E7A51),
    label: AppStrings.onb3Label,
    title: AppStrings.onb3Title,
    body: AppStrings.onb3Body,
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  bool _finishing = false;

  bool get _isLast => _page == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }

    _controller.animateToPage(
      _page + 1,
      duration: AppMotion.slideTrack,
      curve: AppMotion.emphasized,
    );
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;

    // The router moves on to the login screen by itself.
    await ref.read(onboardingControllerProvider.notifier).complete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                key: const Key('onboarding-pages'),
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) => _Slide(
                  data: _slides[index],
                  active: index == _page,
                ),
              ),
            ),
            _Dots(count: _slides.length, current: _page),
            BottomActionBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  AppButton(
                    key: const Key('onboarding-next'),
                    label: _isLast ? AppStrings.start : AppStrings.next,
                    onPressed: _next,
                  ),
                  AppButton(
                    key: const Key('onboarding-skip'),
                    label: AppStrings.skip,
                    ghost: true,
                    onPressed: _finish,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.data, required this.active});

  final _SlideData data;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 20,
        children: [
          _PopCircle(data: data, active: active),
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Text(
                data.label.toUpperCase(),
                style: textTheme.labelSmall?.copyWith(color: data.accent),
              ),
              Text(data.title, textAlign: TextAlign.center, style: textTheme.headlineSmall),
              Text(
                data.body,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The icon circle. It pops in (grows past full size, then settles) every
/// time its slide becomes the active one.
class _PopCircle extends StatefulWidget {
  const _PopCircle({required this.data, required this.active});

  final _SlideData data;
  final bool active;

  @override
  State<_PopCircle> createState() => _PopCircleState();
}

class _PopCircleState extends State<_PopCircle> with SingleTickerProviderStateMixin {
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
    if (widget.active) _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the "remove animations" accessibility setting.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(_PopCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _controller.forward(from: 0);
    }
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
          width: 96,
          height: 96,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: widget.data.tint, shape: BoxShape.circle),
          child: Text(widget.data.emoji, style: const TextStyle(fontSize: 40)),
        ),
      ),
    );
  }
}

/// The page dots. The active dot stretches into a pill.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              key: Key('dot-$i'),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              width: i == current ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == current ? AppColors.rust : AppColors.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
