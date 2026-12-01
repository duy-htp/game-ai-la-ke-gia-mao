import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/localization_extension.dart';
import '../../../core/presentation/presentation_feedback.dart';
import '../../../core/theme/app_colors.dart';

class GameCountdown extends ConsumerStatefulWidget {
  const GameCountdown({
    required this.endsAt,
    required this.serverNow,
    required this.onElapsed,
    super.key,
  });
  final DateTime endsAt;
  final DateTime serverNow;
  final VoidCallback onElapsed;
  @override
  ConsumerState<GameCountdown> createState() => _GameCountdownState();
}

class _GameCountdownState extends ConsumerState<GameCountdown> {
  Timer? _timer;
  late DateTime _localDeadline;
  bool _fired = false;
  bool _warningArmed = false;
  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(covariant GameCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endsAt != widget.endsAt ||
        oldWidget.serverNow != widget.serverNow) {
      if (oldWidget.endsAt != widget.endsAt) _fired = false;
      _reset();
    }
  }

  void _reset() {
    _timer?.cancel();
    _warningArmed =
        widget.endsAt.difference(widget.serverNow) >
        const Duration(seconds: 10);
    _localDeadline = DateTime.now().add(
      widget.endsAt.difference(widget.serverNow),
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _tick();
  }

  void _tick() {
    if (!mounted) return;
    final remaining = _localDeadline.difference(DateTime.now());
    if (_warningArmed &&
        remaining > Duration.zero &&
        remaining <= const Duration(seconds: 10)) {
      _warningArmed = false;
      unawaited(
        ref
            .read(presentationFeedbackProvider)
            .emit(
              PresentationCue.countdown,
              event: 'countdown:${widget.endsAt.toIso8601String()}',
            ),
      );
    }
    if (!_localDeadline.isAfter(DateTime.now())) {
      _timer?.cancel();
      if (!_fired) {
        _fired = true;
        widget.onElapsed();
      }
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _localDeadline
        .difference(DateTime.now())
        .inSeconds
        .clamp(0, 3599);
    return Semantics(
      label: context.l10n.remainingTimeLabel,
      value: '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
      excludeSemantics: true,
      child: Chip(
        avatar: Icon(
          Icons.timer_outlined,
          color: seconds <= 10 ? AppColors.gold : AppColors.textMuted,
        ),
        label: Text(
          '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
          key: const Key('game-countdown'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
    );
  }
}
