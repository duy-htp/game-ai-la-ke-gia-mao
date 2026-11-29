import 'package:ai_la_ke_gia_mao/app/app.dart';
import 'package:ai_la_ke_gia_mao/core/router/app_router.dart';
import 'package:flutter/material.dart';

import 'dart:async';

import 'package:ai_la_ke_gia_mao/core/config/app_config.dart';
import 'package:ai_la_ke_gia_mao/core/config/app_environment.dart';
import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_controller.dart';
import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_state.dart';
import 'package:ai_la_ke_gia_mao/features/auth/domain/auth_repository.dart';
import 'package:ai_la_ke_gia_mao/features/game/domain/game_repository.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/application/monetization_controller.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/domain/ads_service.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/domain/monetization_repository.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/domain/monetization_state.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/domain/purchase_service.dart';
import 'package:ai_la_ke_gia_mao/features/profile/domain/profile_repository.dart';
import 'package:ai_la_ke_gia_mao/features/room/domain/room_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets('Profile displays authoritative remaining and daily maximum', (
    tester,
  ) async {
    final repository = FakeMonetizationRepository(false)..used = 9;
    final c = await _container(repository: repository);
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const App()),
    );
    await tester.pumpAndSettle();
    c.read(appRouterProvider).go('/profile');
    await tester.pumpAndSettle();
    expect(find.text('Còn 1/10 lượt hôm nay'), findsOneWidget);
    repository.used = 10;
    await c.read(monetizationControllerProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(find.text('Còn 0/10 lượt hôm nay'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('watch-rewarded-ad')),
    );
    expect(button.onPressed, isNull);
  });

  test('delayed SSV polls until authoritative tenth grant, never credits client coins', () async {
    final repository = FakeMonetizationRepository(false)
      ..used = 9
      ..grantOnFetch = 4;
    final ads = FakeAds();
    final c = await _container(ads: ads, repository: repository);
    addTearDown(c.dispose);
    expect(
      c
          .read(monetizationControllerProvider)
          .authoritative!
          .rewardedRemainingToday,
      1,
    );
    await c.read(monetizationControllerProvider.notifier).watchRewarded();
    final state = c.read(monetizationControllerProvider).authoritative!;
    expect(repository.fetchCalls, 4);
    expect(repository.challengeCalls, 1);
    expect(ads.shownChallenge, 'a' * 64);
    expect(state.rewardedDailyMaximum, 10);
    expect(state.rewardedUsedToday, 10);
    expect(state.rewardedRemainingToday, 0);
    expect(state.canWatchRewardedAd, false);
    expect(
      (c.read(appSessionControllerProvider) as AppSessionReady).profile.coins,
      sampleProfile.coins,
    );
    expect(
      await c.read(monetizationControllerProvider.notifier).watchRewarded(),
      RewardedAdOutcome.unavailable,
    );
    expect(repository.challengeCalls, 1);
  });

  test(
    'challenge failure never shows ad and later retry remains usable',
    () async {
      final repository = FakeMonetizationRepository(false)
        ..challengeError = StateError('offline');
      final ads = FakeAds(rewardedOutcome: RewardedAdOutcome.closedEarly);
      final c = await _container(ads: ads, repository: repository);
      addTearDown(c.dispose);
      expect(
        await c.read(monetizationControllerProvider.notifier).watchRewarded(),
        RewardedAdOutcome.failed,
      );
      expect(ads.rewardedCalls, 0);
      repository.challengeError = null;
      expect(
        await c.read(monetizationControllerProvider.notifier).watchRewarded(),
        RewardedAdOutcome.closedEarly,
      );
      expect(repository.fetchCalls, 1);
    },
  );

  test(
    'state parses backend maximum instead of assuming a widget constant',
    () {
      final state = MonetizationState.fromJson({
        'remove_ads': false,
        'rewarded_used_today': 9,
        'rewarded_remaining_today': 1,
        'rewarded_daily_maximum': 10,
        'can_watch_rewarded_ad': true,
        'day_resets_at': '2026-10-19T00:00:00Z',
      });
      expect(state.rewardedDailyMaximum, 10);
      expect(state.rewardedRemainingToday, 1);
    },
  );

  test(
    'first result suppressed and interstitial appears every third result',
    () async {
      final ads = FakeAds();
      final c = await _container(ads: ads);
      addTearDown(c.dispose);
      final controller = c.read(monetizationControllerProvider.notifier);
      await controller.onResultVisible();
      await controller.onResultVisible();
      expect(ads.interstitialCalls, 0);
      await controller.onResultVisible();
      expect(ads.interstitialCalls, 1);
    },
  );

  test(
    'Remove Ads suppresses interstitials but not optional rewarded ads',
    () async {
      final ads = FakeAds(rewardedOutcome: RewardedAdOutcome.closedEarly);
      final c = await _container(ads: ads, removeAds: true);
      addTearDown(c.dispose);
      final controller = c.read(monetizationControllerProvider.notifier);
      for (var i = 0; i < 3; i++) {
        await controller.onResultVisible();
      }
      expect(ads.interstitialCalls, 0);
      expect(await controller.watchRewarded(), RewardedAdOutcome.closedEarly);
      expect(ads.rewardedCalls, 1);
    },
  );

  test(
    'duplicate rewarded tap is guarded and completion refetches authority',
    () async {
      final ads = FakeAds(
        rewardedOutcome: RewardedAdOutcome.completed,
        holdReward: true,
      );
      final monetization = FakeMonetizationRepository(false);
      final c = await _container(ads: ads, repository: monetization);
      addTearDown(c.dispose);
      final controller = c.read(monetizationControllerProvider.notifier);
      final first = controller.watchRewarded();
      expect(await controller.watchRewarded(), RewardedAdOutcome.unavailable);
      ads.completeReward();
      expect(await first, RewardedAdOutcome.completed);
      expect(ads.rewardedCalls, 1);
      expect(monetization.fetchCalls, 7);
    },
  );

  test('delayed purchase webhook reconciles server entitlement', () async {
    final repository = FakeMonetizationRepository(false)
      ..entitlementOnFetch = 4;
    final c = await _container(repository: repository);
    addTearDown(c.dispose);
    expect(
      await c.read(monetizationControllerProvider.notifier).purchaseRemoveAds(),
      PurchaseOutcome.submitted,
    );
    expect(repository.fetchCalls, 4);
    expect(c.read(monetizationControllerProvider).suppressInterstitial, true);
  });

  test('purchase and restore outcomes trigger authoritative refresh only when submitted', () async {
    final purchase = FakePurchase();
    final repository = FakeMonetizationRepository(false);
    final c = await _container(purchase: purchase, repository: repository);
    addTearDown(c.dispose);
    final controller = c.read(monetizationControllerProvider.notifier);
    expect(await controller.purchaseRemoveAds(), PurchaseOutcome.submitted);
    expect(await controller.restorePurchases(), RestoreOutcome.submitted);
    expect(repository.fetchCalls, 13);
    expect(purchase.identifiedAs, sampleProfile.id);
  });
}

Future<ProviderContainer> _container({
  FakeAds? ads,
  FakePurchase? purchase,
  FakeMonetizationRepository? repository,
  bool removeAds = false,
}) async {
  final result = ProviderContainer(
    overrides: [
      rewardedPollDelayProvider.overrideWithValue(Duration.zero),
      appConfigProvider.overrideWithValue(
        const AppConfig(
          environment: AppEnvironment.development,
          supabaseUrl: 'http://localhost',
          supabaseAnonKey: 'test',
        ),
      ),
      authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      profileRepositoryProvider.overrideWithValue(
        FakeProfileRepository(profile: sampleProfile),
      ),
      roomRepositoryProvider.overrideWithValue(FakeRoomRepository()),
      gameRepositoryProvider.overrideWithValue(FakeGameRepository()),
      adsServiceProvider.overrideWithValue(ads ?? FakeAds()),
      purchaseServiceProvider.overrideWithValue(purchase ?? FakePurchase()),
      monetizationRepositoryProvider.overrideWithValue(
        repository ?? FakeMonetizationRepository(removeAds),
      ),
    ],
  );
  await result.read(appSessionControllerProvider.notifier).initialize();
  await result.read(monetizationControllerProvider.notifier).initialize();
  return result;
}

class FakeMonetizationRepository implements MonetizationRepository {
  int challengeCalls = 0;
  Object? challengeError;
  int used = 0;
  int? grantOnFetch;
  @override
  Future<String> createRewardChallenge() async {
    challengeCalls++;
    if (challengeError case final error?) throw error;
    return 'a' * 64;
  }

  FakeMonetizationRepository(this.removeAds);
  bool removeAds;
  int? entitlementOnFetch;
  int fetchCalls = 0;
  @override
  Future<MonetizationState> fetchMyState() async {
    fetchCalls++;
    if (fetchCalls == entitlementOnFetch) removeAds = true;
    if (fetchCalls == grantOnFetch) used++;
    return MonetizationState(
      removeAds: removeAds,
      rewardedUsedToday: used,
      rewardedRemainingToday: 10 - used,
      rewardedDailyMaximum: 10,
      canWatchRewardedAd: used < 10,
      dayResetsAt: DateTime.utc(2026, 9, 29),
    );
  }
}

class FakeAds implements AdsService {
  FakeAds({
    this.rewardedOutcome = RewardedAdOutcome.completed,
    this.holdReward = false,
  });
  final RewardedAdOutcome rewardedOutcome;
  final bool holdReward;
  int interstitialCalls = 0;
  int rewardedCalls = 0;
  String? shownChallenge;
  final _rewardCompleter = Completer<void>();
  void completeReward() => _rewardCompleter.complete();
  @override
  Future<void> initialize() async {}
  @override
  Future<void> identify(String authenticatedUserId) async {}
  @override
  Future<bool> showInterstitial() async {
    interstitialCalls++;
    return true;
  }

  @override
  Future<RewardedAdOutcome> showRewarded(String challenge) async {
    rewardedCalls++;
    shownChallenge = challenge;
    if (holdReward) await _rewardCompleter.future;
    return rewardedOutcome;
  }

  @override
  Future<void> dispose() async {}
}

class FakePurchase implements PurchaseService {
  String? identifiedAs;
  @override
  Future<void> identify(String authenticatedUserId) async {
    identifiedAs = authenticatedUserId;
  }

  @override
  Future<StoreProduct?> loadRemoveAdsProduct() async => const StoreProduct(
    id: MonetizationProducts.removeAds,
    localizedPrice: r'$1.99',
  );
  @override
  Future<PurchaseOutcome> purchaseRemoveAds() async =>
      PurchaseOutcome.submitted;
  @override
  Future<RestoreOutcome> restorePurchases() async => RestoreOutcome.submitted;
}
