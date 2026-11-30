import 'dart:async';

import 'package:ai_la_ke_gia_mao/core/config/app_config.dart';
import 'package:ai_la_ke_gia_mao/core/config/app_environment.dart';
import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_controller.dart';
import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_state.dart';
import 'package:ai_la_ke_gia_mao/features/auth/domain/auth_repository.dart';
import 'package:ai_la_ke_gia_mao/features/profile/domain/profile_repository.dart';
import 'package:ai_la_ke_gia_mao/features/profile/domain/player_profile.dart';
import 'package:ai_la_ke_gia_mao/features/room/domain/room_repository.dart';
import 'package:ai_la_ke_gia_mao/features/game/domain/game_repository.dart';
import 'package:ai_la_ke_gia_mao/features/economy/application/economy_controller.dart';
import 'package:ai_la_ke_gia_mao/features/economy/domain/economy.dart';
import 'package:ai_la_ke_gia_mao/features/economy/domain/economy_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

class FakeEconomy implements EconomyRepository {
  EconomySnapshot value = EconomySnapshot(profile: sampleProfile, items: []);
  Completer<EconomySnapshot>? gate;
  EconomyFailure? error;
  final requests = <String>[];
  final prices = <int>[];
  EconomyFailure? purchaseError;
  int loads = 0;
  final cursors = <int?>[];
  @override
  Future<EconomySnapshot> load() async {
    loads++;
    if (error != null) throw EconomyException(error!);
    return value;
  }

  @override
  Future<EconomySnapshot> purchase(
    String item,
    String request,
    int expectedPrice,
  ) async {
    requests.add(request);
    prices.add(expectedPrice);
    if (purchaseError != null) throw EconomyException(purchaseError!);
    if (error != null) throw EconomyException(error!);
    return gate == null ? value : await gate!.future;
  }

  @override
  Future<EconomySnapshot> equip(CosmeticKind slot, String? id) => load();
  @override
  Future<CoinHistoryPage> history({int? beforeId}) async {
    cursors.add(beforeId);
    return CoinHistoryPage([
      CoinTransaction.fromJson({
        'id': beforeId == null ? 20 : 10,
        'amount': 0,
        'balance_after': 0,
        'reason': 'opening',
        'created_at': '2026-01-01T00:00:00Z',
      }),
    ], beforeId == null ? 20 : null);
  }
}

ProviderContainer economyContainer(FakeEconomy repo) => ProviderContainer(
  overrides: [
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
    economyRepositoryProvider.overrideWithValue(repo),
  ],
);

void main() {
  test(
    'price conflict refreshes catalog and requires a new explicit purchase',
    () async {
      final repo = FakeEconomy()..purchaseError = EconomyFailure.priceChanged;
      final container = economyContainer(repo);
      addTearDown(container.dispose);
      await container.read(appSessionControllerProvider.notifier).initialize();
      final sub = container.listen(economyControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = container.read(economyControllerProvider.notifier);
      expect(await controller.purchase('avatar_robot', 300), false);
      expect(repo.loads, 1);
      expect(repo.requests.length, 1);
      expect(
        container.read(economyControllerProvider).error,
        EconomyFailure.priceChanged,
      );
      expect(container.read(economyControllerProvider).data, repo.value);
      repo.purchaseError = null;
      expect(await controller.purchase('avatar_robot', 400), true);
      expect(repo.prices, [300, 400]);
      expect(repo.requests[0], isNot(repo.requests[1]));
    },
  );
  test(
    'older profile refresh cannot overwrite confirmed purchase balance',
    () async {
      final container = economyContainer(FakeEconomy());
      addTearDown(container.dispose);
      final session = container.read(appSessionControllerProvider.notifier);
      await session.initialize();
      final confirmed = PlayerProfile(
        id: sampleProfile.id,
        username: sampleProfile.username,
        avatarId: sampleProfile.avatarId,
        coins: 17,
        xp: sampleProfile.xp,
        level: sampleProfile.level,
        createdAt: sampleProfile.createdAt,
        updatedAt: sampleProfile.updatedAt.add(const Duration(seconds: 1)),
      );
      session.setProfile(confirmed);
      session.setProfile(sampleProfile);
      expect(
        (container.read(
          appSessionControllerProvider,
        ) as AppSessionReady).profile.coins,
        17,
      );
    },
  );

  test(
    'uncertain purchase retries same ID; no optimistic balance or success',
    () async {
      final repo = FakeEconomy()..error = EconomyFailure.network;
      final container = economyContainer(repo);
      addTearDown(container.dispose);
      await container.read(appSessionControllerProvider.notifier).initialize();
      final sub = container.listen(economyControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = container.read(economyControllerProvider.notifier);
      expect(await controller.purchase('avatar_robot', 300), false);
      expect(
        (container.read(
          appSessionControllerProvider,
        ) as AppSessionReady).profile.coins,
        0,
      );
      repo.error = null;
      expect(await controller.purchase('avatar_robot', 300), true);
      expect(repo.requests.length, 2);
      expect(repo.requests[0], repo.requests[1]);
    },
  );
  test('in-flight purchase prevents duplicate requests and stale result is ignored', () async {
    final repo = FakeEconomy()..gate = Completer<EconomySnapshot>();
    final container = economyContainer(repo);
    addTearDown(container.dispose);
    await container.read(appSessionControllerProvider.notifier).initialize();
    final sub = container.listen(economyControllerProvider, (_, _) {});
    addTearDown(sub.close);
    final controller = container.read(economyControllerProvider.notifier);
    final pending = controller.purchase('avatar_robot', 300);
    expect(container.read(economyControllerProvider).busy, true);
    expect(await controller.purchase('avatar_robot', 300), false);
    expect(repo.requests.length, 1);
    await container.read(appSessionControllerProvider.notifier).initialize();
    repo.gate!.complete(repo.value);
    expect(await pending, false);
    expect(container.read(economyControllerProvider).data, isNull);
  });
  test('history uses server cursor and reset replaces pages', () async {
    final repo = FakeEconomy();
    final container = economyContainer(repo);
    addTearDown(container.dispose);
    await container.read(appSessionControllerProvider.notifier).initialize();
    final sub = container.listen(economyControllerProvider, (_, _) {});
    addTearDown(sub.close);
    final controller = container.read(economyControllerProvider.notifier);
    await controller.loadHistory(reset: true);
    await controller.loadHistory();
    expect(repo.cursors, [null, 20]);
    expect(container.read(economyControllerProvider).history.map((e) => e.id), [
      20,
      10,
    ]);
    await controller.loadHistory();
    expect(repo.cursors.length, 2);
    await controller.loadHistory(reset: true);
    expect(container.read(economyControllerProvider).history.length, 1);
  });
  test('load error exposes retry and then authoritative catalog', () async {
    final repo = FakeEconomy()..error = EconomyFailure.network;
    final container = economyContainer(repo);
    addTearDown(container.dispose);
    await container.read(appSessionControllerProvider.notifier).initialize();
    final sub = container.listen(economyControllerProvider, (_, _) {});
    addTearDown(sub.close);
    final controller = container.read(economyControllerProvider.notifier);
    await controller.refresh();
    expect(
      container.read(economyControllerProvider).error,
      EconomyFailure.network,
    );
    repo.error = null;
    await controller.refresh();
    expect(container.read(economyControllerProvider).data, repo.value);
    expect(container.read(economyControllerProvider).error, isNull);
  });
  test(
    'cross-account response cannot overwrite profile or inventory',
    () async {
      final repo = FakeEconomy();
      repo.value = EconomySnapshot(
        profile: PlayerProfile(
          id: 'another-user',
          username: 'Other',
          avatarId: 'avatar_01',
          coins: 999,
          xp: 0,
          level: 1,
          createdAt: sampleProfile.createdAt,
          updatedAt: sampleProfile.updatedAt,
        ),
        items: [],
      );
      final container = economyContainer(repo);
      addTearDown(container.dispose);
      await container.read(appSessionControllerProvider.notifier).initialize();
      final sub = container.listen(economyControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(economyControllerProvider.notifier).refresh();
      expect(container.read(economyControllerProvider).data, isNull);
      expect(
        (container.read(
          appSessionControllerProvider,
        ) as AppSessionReady).profile.id,
        sampleProfile.id,
      );
    },
  );
}
