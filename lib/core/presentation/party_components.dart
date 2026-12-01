import 'package:flutter/material.dart';

import '../localization/localization_extension.dart';
import '../theme/app_colors.dart';

abstract final class PartyTokens {
  static const gap = 16.0, smallGap = 8.0, radius = 20.0, contentWidth = 720.0;
  static const motion = Duration(milliseconds: 180);
  static const brandGradient = LinearGradient(
    colors: [AppColors.indigo, AppColors.purple],
  );
  static EdgeInsets pagePadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return EdgeInsets.fromLTRB(
      width > contentWidth ? (width - contentWidth) / 2 + 20 : 20,
      20,
      width > contentWidth ? (width - contentWidth) / 2 + 20 : 20,
      24 + MediaQuery.paddingOf(context).bottom,
    );
  }
}

/// Does not retain outgoing children (especially role/secret data).
class PartyEntrance extends StatelessWidget {
  const PartyEntrance({super.key, required this.child, this.animate = true});
  final Widget child;
  final bool animate;
  @override
  Widget build(BuildContext context) {
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    if (!animate || reduced) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: PartyTokens.motion,
      child: child,
      builder: (context, value, child) => Opacity(opacity: value, child: child),
    );
  }
}

class PhaseHint extends StatelessWidget {
  const PhaseHint({
    super.key,
    required this.text,
    this.icon = Icons.info_outline,
  });
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon)),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}

class PartyStatus extends StatelessWidget {
  const PartyStatus({
    super.key,
    required this.message,
    this.onRetry,
    this.loading = false,
  });
  final String message;
  final VoidCallback? onRetry;
  final bool loading;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            CircularProgressIndicator(semanticsLabel: message)
          else
            const Icon(Icons.info_outline),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(context.l10n.retry),
            ),
        ],
      ),
    ),
  );
}

class CoinIndicator extends StatelessWidget {
  const CoinIndicator({super.key, required this.coins});
  final int coins;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.coinBalance(coins),
    excludeSemantics: true,
    child: Chip(
      avatar: const Icon(Icons.toll, color: AppColors.gold),
      label: Text(context.l10n.coinBalance(coins)),
    ),
  );
}

class PartyBrand extends StatelessWidget {
  const PartyBrand({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.identityMarkLabel,
    excludeSemantics: true,
    child: Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        gradient: PartyTokens.brandGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Icon(Icons.visibility_off_rounded, size: 42),
    ),
  );
}
