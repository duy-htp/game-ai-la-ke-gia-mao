import 'dart:async';

import 'package:ai_la_ke_gia_mao/core/config/app_config.dart';
import 'package:ai_la_ke_gia_mao/core/config/app_environment.dart';
import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_controller.dart';
import 'package:ai_la_ke_gia_mao/features/auth/domain/auth_repository.dart';
import 'package:ai_la_ke_gia_mao/features/profile/domain/profile_repository.dart';
import 'package:ai_la_ke_gia_mao/features/room/domain/room_repository.dart';
import 'package:ai_la_ke_gia_mao/features/game/domain/game_repository.dart';
import 'package:ai_la_ke_gia_mao/features/social/application/social_controller.dart';
import 'package:ai_la_ke_gia_mao/features/social/domain/social_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

class FakeSocial implements SocialRepository {
  final events = StreamController<void>.broadcast();
  final calls = <({String method, Map<String, Object?> args})>[];
  Future<SocialJson> Function(String, Map<String, Object?>)? handler;
  @override
  Stream<void> changes() => events.stream;
  @override
  Future<SocialJson> call(
    String method, [
    Map<String, Object?>? parameters,
  ]) async {
    final args = parameters ?? {};
    calls.add((method: method, args: args));
    if (handler != null) return handler!(method, args);
    if (method == 'get_social_state')
      return {
        'self': {'code': 'ABCD1234'},
        'unread': 2,
        'limits': {'win_rate_min_games': 27},
      };
    return {'items': []};
  }
}

ProviderContainer socialContainer(FakeSocial repo) => ProviderContainer(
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
    socialRepositoryProvider.overrideWithValue(repo),
  ],
);
void main() {
  late FakeSocial repo;
  late ProviderContainer container;
  setUp(() async {
    repo = FakeSocial();
    container = socialContainer(repo);
    await container.read(appSessionControllerProvider.notifier).initialize();
    container.read(socialControllerProvider);
    await Future<void>.delayed(Duration.zero);
  });
  tearDown(() async {
    container.dispose();
    await repo.events.close();
  });
  test(
    'exact discovery normalizes code and surfaces safe server error',
    () async {
      repo.handler = (m, a) async {
        if (m == 'find_player') throw const SocialFailure('social_rate_limit');
        return {};
      };
      await container
          .read(socialControllerProvider.notifier)
          .find(' ab12cd34 ');
      expect(repo.calls.last.args['p_code'], 'AB12CD34');
      expect(
        container.read(socialControllerProvider).error,
        'social_rate_limit',
      );
      expect(container.read(socialControllerProvider).busy, false);
    },
  );
  test('request cursor comes from server and pages append', () async {
    repo.handler = (m, a) async => m == 'get_social_list'
        ? {
            'items': [
              {'id': a['p_before'] == null ? 11 : 7},
            ],
            'next_id': a['p_before'] == null ? 11 : null,
          }
        : {};
    final c = container.read(socialControllerProvider.notifier);
    await c.selectPage('incoming');
    await c.load(more: true);
    expect(container.read(socialControllerProvider).rows.map((r) => r['id']), [
      11,
      7,
    ]);
    expect(container.read(socialControllerProvider).next, isNull);
    expect(repo.calls.last.args['p_before'], 11);
  });
  test('late previous tab results cannot replace current tab', () async {
    final gate = Completer<SocialJson>();
    repo.handler = (m, a) async => a['p_kind'] == 'incoming'
        ? await gate.future
        : {
            'items': [
              {'id': 2},
            ],
          };
    final c = container.read(socialControllerProvider.notifier);
    final first = c.selectPage('incoming');
    await c.selectPage('friends');
    gate.complete({
      'items': [
        {'id': 1},
      ],
    });
    await first;
    expect(container.read(socialControllerProvider).rows.single['id'], 2);
  });
  test('room generation change ignores stale discovery', () async {
    final gate = Completer<SocialJson>();
    repo.handler = (m, a) => gate.future;
    final pending = container
        .read(socialControllerProvider.notifier)
        .find('ABCD1234');
    container.read(appSessionControllerProvider.notifier).setRoom(sampleRoom);
    gate.complete({
      'player': {'code': 'ZZZZ9999'},
    });
    await pending;
    expect(container.read(socialControllerProvider).rows, isEmpty);
    expect(container.read(socialControllerProvider).busy, false);
  });
  test(
    'session replacement rejects delayed mutation response and clears data',
    () async {
      final gate = Completer<SocialJson>();
      repo.handler = (m, a) async =>
          m == 'social_relationship_action' ? await gate.future : {};
      final action = container.read(socialControllerProvider.notifier).action(
        'social_relationship_action',
        {'p_action': 'request', 'p_code': 'ABCD1234'},
      );
      await container.read(appSessionControllerProvider.notifier).initialize();
      container.read(socialControllerProvider);
      gate.complete({'status': 'ok'});
      expect(await action, false);
      expect(container.read(socialControllerProvider).rows, isEmpty);
    },
  );
  test('double tap does not dispatch duplicate mutation', () async {
    final gate = Completer<SocialJson>();
    repo.handler = (m, a) async =>
        m == 'social_relationship_action' ? await gate.future : {};
    final c = container.read(socialControllerProvider.notifier);
    final first = c.action('social_relationship_action', {
      'p_action': 'request',
      'p_code': 'ABCD1234',
    });
    expect(await c.action('social_relationship_action', {}), false);
    gate.complete({'status': 'ok'});
    expect(await first, true);
    expect(
      repo.calls.where((r) => r.method == 'social_relationship_action').length,
      1,
    );
  });
  test(
    'realtime signal debounces and refetches authoritative unread state',
    () async {
      repo.handler = (m, a) async => {'unread': 5};
      final before = repo.calls.length;
      repo.events.add(null);
      repo.events.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(container.read(socialControllerProvider).summary['unread'], 5);
      expect(repo.calls.length, before + 1);
    },
  );
  test(
    'leaderboard passes filters and uses own rank and offset from server',
    () async {
      repo.handler = (m, a) async => {
        'items': [],
        'own_rank': 8,
        'next_offset': 40,
      };
      final c = container.read(socialControllerProvider.notifier);
      await c.selectPage('leaderboard', scope: 'friends', metric: 'rate');
      expect(container.read(socialControllerProvider).ownRank, 8);
      await c.load(more: true);
      expect(repo.calls.last.args, {
        'p_scope': 'friends',
        'p_metric': 'rate',
        'p_offset': 40,
      });
    },
  );
}
