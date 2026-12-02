import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';

/// "Kirim ulang kode": sends again, then waits a minute before it can be used again
/// (the server waits too), and says what happened.
class CodeResendButton extends StatefulWidget {
  const CodeResendButton({
    super.key,
    required this.onResend,
    this.initialSeconds = 0,
    this.sentMessage = AppStrings.codeResent,
  });

  /// Seconds the server makes people wait between two codes.
  static const cooldownSeconds = 60;

  final Future<void> Function() onResend;

  /// Seconds left to wait when the screen opens, e.g. right after a code was sent.
  final int initialSeconds;

  final String sentMessage;

  @override
  State<CodeResendButton> createState() => _CodeResendButtonState();
}

class _CodeResendButtonState extends State<CodeResendButton> {
  Timer? _timer;
  int _seconds = 0;
  bool _busy = false;
  String? _message;
  bool _failed = false;

  @override
  void initState() {
    super.initState();

    if (widget.initialSeconds > 0) _countDown(widget.initialSeconds);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Counts down one second at a time. Counting ticks, not the clock, keeps it simple.
  void _countDown(int seconds) {
    _timer?.cancel();
    _seconds = seconds;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      setState(() => _seconds--);

      if (_seconds <= 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      await widget.onResend();

      if (!mounted) return;

      setState(() {
        _failed = false;
        _message = widget.sentMessage;
      });
      _countDown(CodeResendButton.cooldownSeconds);
    } on ApiError catch (e) {
      if (!mounted) return;

      setState(() {
        _failed = true;
        _message = e.message;
      });

      if (e.code == 'CODE_COOLDOWN') _countDown(CodeResendButton.cooldownSeconds);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final waiting = _seconds > 0;
    final message = _message;

    return Column(
      children: [
        TextButton(
          key: const Key('resend'),
          onPressed: waiting || _busy ? null : _resend,
          child: Text(waiting ? AppStrings.resendIn(_seconds) : AppStrings.resendCode),
        ),
        if (message != null)
          Text(
            message,
            key: const Key('resend-message'),
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: _failed ? AppColors.red : AppColors.green,
            ),
          ),
      ],
    );
  }
}
