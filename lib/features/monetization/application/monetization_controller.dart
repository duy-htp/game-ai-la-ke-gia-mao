import '../../../core/logging/local_diagnostics.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../profile/application/profile_controller.dart';
import '../domain/ads_service.dart';
import '../domain/monetization_repository.dart';
import '../domain/monetization_state.dart';
import '../domain/purchase_service.dart';

// Fixed, bounded retries; no reward is inferred from a client callback.
final rewardedPollDelayProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 2),
);

class MonetizationViewState {
  const MonetizationViewState({
    this.authoritative,
    this.product,
    this.loading = false,
    this.message,
    this.error,
  });
  final MonetizationState? authoritative;
  final StoreProduct? product;
  final bool loading;
  final String? message;
  final AppError? error;
  bool get suppressInterstitial => authoritative?.removeAds ?? false;
}

class MonetizationController extends Notifier<MonetizationViewState> {
  int _completedGamesThisSession = 0;
  bool _rewardInFlight = false;
  bool _purchaseInFlight = false;
  int _refreshGeneration = 0;
  String? _owner;

  @override
  MonetizationViewState build() {
    final ads = ref.read(adsServiceProvider);
    ref.onDispose(() => unawaited(ads.dispose()));
    return const MonetizationViewState();
  }

  Future<void> initialize() async {
    final session = ref.read(appSessionControllerProvider);
    if (session is! AppSessionReady) return;
    if (_owner != session.profile.id) {
      _owner = session.profile.id;
      _refreshGeneration++;
      state = const MonetizationViewState();
    }
    try {
      await ref
          .read(adsServiceProvider)
          .initialize()
          .timeout(const Duration(seconds: 3));
      await ref
          .read(adsServiceProvider)
          .identify(session.profile.id)
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      // Monetization initialization is never allowed to block core startup.
    }
    try {
      await ref
          .read(purchaseServiceProvider)
          .identify(session.profile.id)
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
    if (!ref.mounted) return;
    ref.invalidate(adsPrivacyRequiredProvider);
    await refresh();
    StoreProduct? product;
    try {
      product = await ref
          .read(purchaseServiceProvider)
          .loadRemoveAdsProduct()
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
    if (!ref.mounted) return;
    final current = ref.read(appSessionControllerProvider);
    if (current is! AppSessionReady ||
        current.profile.id != session.profile.id) {
      return;
    }
    state = MonetizationViewState(
      authoritative: state.authoritative,
      product: product,
      error: state.error,
    );
  }

  Future<void> refresh() async {
    final repository = ref.read(monetizationRepositoryProvider);
    if (repository == null) return;
    final previous = state;
    final session = ref.read(appSessionControllerProvider);
    if (session is! AppSessionReady) return;
    final uid = session.profile.id;
    final generation = ++_refreshGeneration;
    try {
      final value = await repository.fetchMyState().timeout(
        const Duration(seconds: 5),
      );
      if (!ref.mounted || generation != _refreshGeneration) return;
      final current = ref.read(appSessionControllerProvider);
      if (current is! AppSessionReady || current.profile.id != uid) return;
      state = MonetizationViewState(
        authoritative: value,
        product: previous.product,
      );
    } catch (error) {
      if (!ref.mounted || generation != _refreshGeneration) return;
      final current = ref.read(appSessionControllerProvider);
      if (current is! AppSessionReady || current.profile.id != uid) return;
      // Keep the last confirmed true entitlement to conservatively suppress ads.
      state = MonetizationViewState(
        authoritative: previous.authoritative,
        product: previous.product,
        error: error is AppError ? error : const UnexpectedAppError(),
      );
    }
  }

  Future<void> onResultVisible() async {
    _completedGamesThisSession++;
    if (_completedGamesThisSession == 1 ||
        _completedGamesThisSession % 3 != 0 ||
        state.suppressInterstitial) {
      return;
    }
    await ref.read(adsServiceProvider).showInterstitial();
  }

  Future<RewardedAdOutcome> watchRewarded() async {
    if (_rewardInFlight ||
        !(state.authoritative?.canWatchRewardedAd ?? false)) {
      return RewardedAdOutcome.unavailable;
    }
    _rewardInFlight = true;
    try {
      final repository = ref.read(monetizationRepositoryProvider);
      if (repository == null) return RewardedAdOutcome.unavailable;
      final session = ref.read(appSessionControllerProvider);
      if (session is! AppSessionReady) return RewardedAdOutcome.unavailable;
      final uid = session.profile.id;
      final usedBefore = state.authoritative!.rewardedUsedToday;
      final resetBefore = state.authoritative!.dayResetsAt;
      final challenge = await repository.createRewardChallenge().timeout(
        const Duration(seconds: 5),
      );
      final current = ref.read(appSessionControllerProvider);
      if (current is! AppSessionReady || current.profile.id != uid) {
        return RewardedAdOutcome.unavailable;
      }
      final outcome = await ref
          .read(adsServiceProvider)
          .showRewarded(challenge);
      if (outcome == RewardedAdOutcome.completed) {
        var observed = false;
        final delay = ref.read(rewardedPollDelayProvider);
        for (var attempt = 0; attempt < 6; attempt++) {
          if (attempt > 0) await Future<void>.delayed(delay);
          if (!ref.mounted) break;
          final active = ref.read(appSessionControllerProvider);
          if (active is! AppSessionReady || active.profile.id != uid) break;
          await Future.wait([
            refresh(),
            ref.read(profileControllerProvider.notifier).refresh(),
          ]).timeout(const Duration(seconds: 5));
          if (!ref.mounted) break;
          final latest = state.authoritative;
          if (latest != null &&
              (latest.rewardedUsedToday > usedBefore ||
                  latest.dayResetsAt != resetBefore ||
                  !latest.canWatchRewardedAd)) {
            observed = true;
            break;
          }
        }
        if (!observed && ref.mounted) {
          LocalDiagnostics.shared.record(
            DiagnosticEvent.rewardDelay,
            DiagnosticCategory.pending,
          );
        }
      }
      return outcome;
    } catch (_) {
      LocalDiagnostics.shared.record(
        DiagnosticEvent.rewardDelay,
        DiagnosticCategory.unavailable,
      );
      return RewardedAdOutcome.failed;
    } finally {
      _rewardInFlight = false;
    }
  }

  Future<void> _pollEntitlement(String uid) async {
    final delay = ref.read(rewardedPollDelayProvider);
    for (var attempt = 0; attempt < 6; attempt++) {
      if (attempt > 0) await Future<void>.delayed(delay);
      if (!ref.mounted) return;
      final session = ref.read(appSessionControllerProvider);
      if (session is! AppSessionReady || session.profile.id != uid) return;
      await refresh();
      if (!ref.mounted || state.authoritative?.removeAds == true) return;
    }
  }

  Future<PurchaseOutcome> purchaseRemoveAds() async {
    final session = ref.read(appSessionControllerProvider);
    if (_purchaseInFlight || session is! AppSessionReady) {
      return PurchaseOutcome.unavailable;
    }
    _purchaseInFlight = true;
    try {
      final service = ref.read(purchaseServiceProvider);
      await service.identify(session.profile.id);
      if (!ref.mounted) return PurchaseOutcome.unavailable;
      final current = ref.read(appSessionControllerProvider);
      if (current is! AppSessionReady ||
          current.profile.id != session.profile.id) {
        return PurchaseOutcome.unavailable;
      }
      final outcome = await service.purchaseRemoveAds();
      if (outcome == PurchaseOutcome.submitted && ref.mounted) {
        await _pollEntitlement(session.profile.id);
      }
      return outcome;
    } catch (_) {
      return PurchaseOutcome.failed;
    } finally {
      _purchaseInFlight = false;
    }
  }

  Future<RestoreOutcome> restorePurchases() async {
    final session = ref.read(appSessionControllerProvider);
    if (_purchaseInFlight || session is! AppSessionReady) {
      return RestoreOutcome.unavailable;
    }
    _purchaseInFlight = true;
    try {
      final service = ref.read(purchaseServiceProvider);
      await service.identify(session.profile.id);
      if (!ref.mounted) return RestoreOutcome.unavailable;
      final current = ref.read(appSessionControllerProvider);
      if (current is! AppSessionReady ||
          current.profile.id != session.profile.id) {
        return RestoreOutcome.unavailable;
      }
      final outcome = await service.restorePurchases();
      if (outcome == RestoreOutcome.submitted && ref.mounted) {
        await _pollEntitlement(session.profile.id);
      }
      return outcome;
    } catch (_) {
      return RestoreOutcome.failed;
    } finally {
      _purchaseInFlight = false;
    }
  }
}

final monetizationControllerProvider =
    NotifierProvider<MonetizationController, MonetizationViewState>(
      MonetizationController.new,
    );
