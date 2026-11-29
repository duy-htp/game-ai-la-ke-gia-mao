import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_controller.dart';
import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_state.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/domain/monetization_repository.dart';

import '../../monetization/monetization_controller_test.dart'
    show FakeMonetizationRepository;

import 'package:ai_la_ke_gia_mao/app/app.dart';
import 'package:ai_la_ke_gia_mao/core/config/app_config.dart';
import 'package:ai_la_ke_gia_mao/core/config/app_environment.dart';
import 'package:ai_la_ke_gia_mao/core/router/app_router.dart';
import 'package:ai_la_ke_gia_mao/features/auth/application/google_auth_controller.dart';
import 'package:ai_la_ke_gia_mao/features/auth/domain/auth_repository.dart';
import 'package:ai_la_ke_gia_mao/features/profile/domain/profile_repository.dart';
import 'package:ai_la_ke_gia_mao/features/room/domain/room_repository.dart';
import 'package:ai_la_ke_gia_mao/features/game/domain/game_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/fakes.dart';

import 'dart:async';

import 'package:ai_la_ke_gia_mao/features/auth/data/supabase_auth_repository.dart';
import 'package:ai_la_ke_gia_mao/core/errors/app_error.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthDataSource implements AuthRemoteDataSource {
  _FakeAuthDataSource({String? currentUserId})
    : currentIdentity = currentUserId == null
          ? null
          : AuthRemoteIdentity(currentUserId, true, false);

  @override
  AuthRemoteIdentity? currentIdentity;
  int signInCalls = 0;
  int linkCalls = 0;
  int googleSignInCalls = 0;
  int fetchCalls = 0;
  AuthRemoteIdentity? serverIdentity;
  bool staleLinkResponse = false;
  String returningUid = 'returning-user';
  Object? fetchError;

  @override
  Future<AuthRemoteIdentity?> fetchIdentity() async {
    fetchCalls++;
    if (fetchError case final error?) throw error;
    return serverIdentity ?? currentIdentity;
  }

  Object? linkError;
  final signInCompleter = Completer<AuthRemoteIdentity?>();

  @override
  Future<AuthRemoteIdentity?> signInAnonymously() {
    signInCalls += 1;
    return signInCompleter.future.then((value) => currentIdentity = value);
  }

  @override
  Future<AuthRemoteIdentity?> linkGoogleIdToken(String token) async {
    linkCalls++;
    if (linkError case final error?) throw error;
    if (staleLinkResponse) return currentIdentity;
    return currentIdentity = AuthRemoteIdentity(
      currentIdentity!.id,
      false,
      true,
    );
  }

  @override
  Future<AuthRemoteIdentity?> signInWithGoogleIdToken(String token) async {
    googleSignInCalls++;
    return currentIdentity = AuthRemoteIdentity(returningUid, false, true);
  }
}

class _FakeGoogle implements GoogleIdentityProvider {
  int calls = 0;
  Object? error;
  @override
  Future<String> authenticate() async {
    calls++;
    if (error case final value?) throw value;
    return 'opaque-id-token';
  }
}

void main() {
  test('cancel returning login from fresh state creates no account', () async {
    final source = _FakeAuthDataSource();
    final google = _FakeGoogle()..error = const GoogleAuthCancelledAppError();
    final repository = SupabaseAuthRepository(source, google);
    await expectLater(
      repository.signInWithGoogle(),
      throwsA(isA<GoogleAuthCancelledAppError>()),
    );
    expect(await repository.restoreIdentity(), isNull);
    expect(source.signInCalls, 0);
    expect(source.googleSignInCalls, 0);
    expect(source.linkCalls, 0);
  });

  test('linked identity survives session initialization and refreshes monetization', () async {
    final source = _FakeAuthDataSource(currentUserId: sampleProfile.id)
      ..staleLinkResponse = true
      ..serverIdentity = AuthRemoteIdentity(sampleProfile.id, false, true);
    final repository = SupabaseAuthRepository(source, _FakeGoogle());
    await repository.ensureAuthenticated();
    final monetization = FakeMonetizationRepository(false);
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            environment: AppEnvironment.development,
            supabaseUrl: 'http://127.0.0.1:54321',
            supabaseAnonKey: 'test-key',
          ),
        ),
        authRepositoryProvider.overrideWithValue(repository),
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(profile: sampleProfile),
        ),
        roomRepositoryProvider.overrideWithValue(FakeRoomRepository()),
        gameRepositoryProvider.overrideWithValue(FakeGameRepository()),
        monetizationRepositoryProvider.overrideWithValue(monetization),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(googleAuthControllerProvider.notifier)
        .connectCurrentGuest();
    final state = container.read(googleAuthControllerProvider);
    expect(state.error, isNull);
    expect(state.identity!.id, sampleProfile.id);
    expect(state.identity!.googleConnected, isTrue);
    expect(
      container.read(appSessionControllerProvider),
      isA<AppSessionReady>(),
    );
    expect(
      (container.read(appSessionControllerProvider) as AppSessionReady).profile,
      sampleProfile,
    );
    expect(monetization.fetchCalls, 1);
    expect((await repository.ensureAuthenticated()).googleConnected, isTrue);
  });

  test('failed authoritative refresh preserves cache', () async {
    final source = _FakeAuthDataSource(currentUserId: 'guest');
    final repository = SupabaseAuthRepository(source);
    final before = await repository.ensureAuthenticated();
    source.fetchError = const AuthException('unavailable');
    await expectLater(
      repository.refreshIdentity(),
      throwsA(isA<GoogleAuthAppError>()),
    );
    expect(await repository.ensureAuthenticated(), same(before));
  });

  test(
    'refresh bypasses guest cache without OAuth and preserves UID',
    () async {
      final source = _FakeAuthDataSource(currentUserId: 'guest');
      final google = _FakeGoogle();
      final repository = SupabaseAuthRepository(source, google);
      expect((await repository.ensureAuthenticated()).googleConnected, isFalse);
      source.serverIdentity = const AuthRemoteIdentity('guest', false, true);
      final identity = await repository.refreshIdentity();
      expect(identity.id, 'guest');
      expect(identity.googleConnected, isTrue);
      expect(identity.isAnonymous, isFalse);
      expect((await repository.ensureAuthenticated()).googleConnected, isTrue);
      expect(source.fetchCalls, 1);
      expect(source.linkCalls, 0);
      expect(google.calls, 0);
    },
  );

  test(
    'link refreshes incomplete response before publishing identity',
    () async {
      final source = _FakeAuthDataSource(currentUserId: 'guest')
        ..staleLinkResponse = true
        ..serverIdentity = const AuthRemoteIdentity('guest', false, true);
      final repository = SupabaseAuthRepository(source, _FakeGoogle());
      await repository.ensureAuthenticated();
      final identity = await repository.connectGoogle();
      expect(identity.id, 'guest');
      expect(identity.googleConnected, isTrue);
      expect(source.fetchCalls, 1);
      expect((await repository.ensureAuthenticated()).googleConnected, isTrue);
    },
  );

  test('link cannot succeed without authoritative Google identity', () async {
    final source = _FakeAuthDataSource(currentUserId: 'guest')
      ..serverIdentity = const AuthRemoteIdentity('guest', true, false);
    final repository = SupabaseAuthRepository(source, _FakeGoogle());
    await repository.ensureAuthenticated();
    await expectLater(
      repository.connectGoogle(),
      throwsA(isA<GoogleAuthAppError>()),
    );
    expect((await repository.ensureAuthenticated()).googleConnected, isFalse);
  });

  for (final linking in [false, true]) {
    test(
      'UID mismatch rejected during ${linking ? "link" : "refresh"}',
      () async {
        final source = _FakeAuthDataSource(currentUserId: 'guest')
          ..serverIdentity = const AuthRemoteIdentity('other', false, true);
        final repository = SupabaseAuthRepository(source, _FakeGoogle());
        await repository.ensureAuthenticated();
        await expectLater(
          linking ? repository.connectGoogle() : repository.refreshIdentity(),
          throwsA(isA<AuthIdentityChangedAppError>()),
        );
        expect((await repository.ensureAuthenticated()).id, 'guest');
        expect(
          (await repository.ensureAuthenticated()).googleConnected,
          isFalse,
        );
      },
    );
  }

  for (final scenario in ['guest', 'returning', 'missing-profile']) {
    final guest = scenario == 'guest';
    final missingProfile = scenario == 'missing-profile';
    testWidgets('fresh entry $scenario without implicit guest', (tester) async {
      final source = _FakeAuthDataSource()..returningUid = sampleProfile.id;
      source.signInCompleter.complete(
        AuthRemoteIdentity(sampleProfile.id, true, false),
      );
      final google = _FakeGoogle();
      final repository = SupabaseAuthRepository(source, google);
      final profiles = FakeProfileRepository(
        profile: guest || missingProfile ? null : sampleProfile,
      );
      final monetization = FakeMonetizationRepository(false);
      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              environment: AppEnvironment.development,
              supabaseUrl: 'http://127.0.0.1:54321',
              supabaseAnonKey: 'test-key',
            ),
          ),
          authRepositoryProvider.overrideWithValue(repository),
          profileRepositoryProvider.overrideWithValue(profiles),
          roomRepositoryProvider.overrideWithValue(FakeRoomRepository()),
          gameRepositoryProvider.overrideWithValue(FakeGameRepository()),
          monetizationRepositoryProvider.overrideWithValue(monetization),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const App(locale: Locale('en')),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(appSessionControllerProvider),
        isA<AppSessionUnauthenticated>(),
      );
      expect(source.signInCalls, 0);
      expect(profiles.fetchCalls, 0);
      expect(find.byKey(const Key('continue-as-guest')), findsOneWidget);
      expect(
        find.byKey(const Key('onboarding-returning-google')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('username-field')), findsNothing);
      await tester.tap(
        find.byKey(
          Key(guest ? 'continue-as-guest' : 'onboarding-returning-google'),
        ),
      );
      await tester.pumpAndSettle();
      expect(source.linkCalls, 0);
      expect(profiles.completeCalls, 0);
      if (guest) {
        expect(source.signInCalls, 1);
        expect(source.googleSignInCalls, 0);
        expect(
          container.read(appSessionControllerProvider),
          isA<AppSessionNeedsProfile>(),
        );
        expect(find.byKey(const Key('username-field')), findsOneWidget);
      } else if (missingProfile) {
        expect(source.signInCalls, 0);
        expect(source.googleSignInCalls, 1);
        expect(
          container.read(appSessionControllerProvider),
          isA<AppSessionNeedsProfile>(),
        );
        expect(find.byKey(const Key('username-field')), findsOneWidget);
      } else {
        expect(source.signInCalls, 0);
        expect(source.googleSignInCalls, 1);
        expect(source.fetchCalls, 1);
        final state =
            container.read(appSessionControllerProvider) as AppSessionReady;
        expect(state.profile, same(sampleProfile));
        expect(state.profile.username, sampleProfile.username);
        expect(state.profile.avatarId, sampleProfile.avatarId);
        expect(state.profile.id, sampleProfile.id);
        expect(monetization.fetchCalls, 1);
      }
    });
  }

  test(
    'restore and ensure never create a guest without explicit action',
    () async {
      final source = _FakeAuthDataSource();
      final repository = SupabaseAuthRepository(source);
      expect(await repository.restoreIdentity(), isNull);
      await expectLater(
        repository.ensureAuthenticated(),
        throwsA(isA<SessionExpiredAppError>()),
      );
      expect(source.signInCalls, 0);
    },
  );

  for (final mismatch in [false, true]) {
    test(
      'returning login rejects ${mismatch ? "UID mismatch" : "missing Google identity"}',
      () async {
        final source = _FakeAuthDataSource()
          ..serverIdentity = AuthRemoteIdentity(
            mismatch ? 'other' : 'returning-user',
            false,
            mismatch,
          );
        final repository = SupabaseAuthRepository(source, _FakeGoogle());
        await expectLater(
          repository.signInWithGoogle(),
          throwsA(
            mismatch
                ? isA<AuthIdentityChangedAppError>()
                : isA<GoogleAuthAppError>(),
          ),
        );
        expect(source.signInCalls, 0);
        expect(source.linkCalls, 0);
        expect(source.fetchCalls, 1);
      },
    );
  }

  testWidgets('Profile recovers cached guest from server without relinking', (
    tester,
  ) async {
    final source = _FakeAuthDataSource(currentUserId: sampleProfile.id);
    final google = _FakeGoogle();
    final repository = SupabaseAuthRepository(source, google);
    expect((await repository.ensureAuthenticated()).googleConnected, isFalse);
    source.serverIdentity = AuthRemoteIdentity(sampleProfile.id, false, true);
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            environment: AppEnvironment.development,
            supabaseUrl: 'http://127.0.0.1:54321',
            supabaseAnonKey: 'test-key',
          ),
        ),
        authRepositoryProvider.overrideWithValue(repository),
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(profile: sampleProfile),
        ),
        roomRepositoryProvider.overrideWithValue(FakeRoomRepository()),
        gameRepositoryProvider.overrideWithValue(FakeGameRepository()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const App(locale: Locale('en')),
      ),
    );
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/profile');
    await tester.pumpAndSettle();
    final identity = container.read(googleAuthControllerProvider).identity!;
    expect(identity.id, sampleProfile.id);
    expect(identity.googleConnected, isTrue);
    expect(find.byKey(const Key('connect-google-account')), findsNothing);
    expect(find.text(sampleProfile.username), findsOneWidget);
    expect(source.fetchCalls, 1);
    expect(source.linkCalls, 0);
    expect(google.calls, 0);
    expect(source.signInCalls, 0);
  });

  test('restores an existing session without anonymous sign-in', () async {
    final dataSource = _FakeAuthDataSource(currentUserId: 'restored-user');
    final repository = SupabaseAuthRepository(dataSource);

    final identity = await repository.ensureAuthenticated();

    expect(identity.id, 'restored-user');
    expect(dataSource.signInCalls, 0);
  });

  test('signs in anonymously when no session exists', () async {
    final dataSource = _FakeAuthDataSource();
    final repository = SupabaseAuthRepository(dataSource);
    dataSource.signInCompleter.complete(
      const AuthRemoteIdentity('anonymous-user', true, false),
    );

    final identity = await repository.startGuestSession();

    expect(identity.id, 'anonymous-user');
    expect(dataSource.signInCalls, 1);
  });

  test('deduplicates concurrent anonymous sign-in attempts', () async {
    final dataSource = _FakeAuthDataSource();
    final repository = SupabaseAuthRepository(dataSource);

    final first = repository.startGuestSession();
    final second = repository.startGuestSession();
    dataSource.signInCompleter.complete(
      const AuthRemoteIdentity('one-user', true, false),
    );

    expect((await first).id, 'one-user');
    expect((await second).id, 'one-user');
    expect(dataSource.signInCalls, 1);
  });

  test('does not sign in again after a successful anonymous session', () async {
    final dataSource = _FakeAuthDataSource();
    final repository = SupabaseAuthRepository(dataSource);
    dataSource.signInCompleter.complete(
      const AuthRemoteIdentity('stable-user', true, false),
    );

    await repository.startGuestSession();
    final restored = await repository.startGuestSession();

    expect(restored.id, 'stable-user');
    expect(dataSource.signInCalls, 1);
  });

  test(
    'guest Google link preserves auth uid and marks Google connected',
    () async {
      final source = _FakeAuthDataSource(currentUserId: 'guest-user');
      final google = _FakeGoogle();
      final repository = SupabaseAuthRepository(source, google);

      final identity = await repository.connectGoogle();

      expect(identity.id, 'guest-user');
      expect(identity.isAnonymous, isFalse);
      expect(identity.googleConnected, isTrue);
      expect(source.linkCalls, 1);
    },
  );

  test('Google cancellation preserves the guest remote identity', () async {
    final source = _FakeAuthDataSource(currentUserId: 'guest-user');
    final google = _FakeGoogle()..error = const GoogleAuthCancelledAppError();
    final repository = SupabaseAuthRepository(source, google);

    await expectLater(
      repository.connectGoogle(),
      throwsA(isA<GoogleAuthCancelledAppError>()),
    );
    expect(source.currentIdentity!.id, 'guest-user');
    expect(source.linkCalls, 0);
  });

  test('repeated Google link taps share one provider operation', () async {
    final source = _FakeAuthDataSource(currentUserId: 'guest-user');
    final google = _FakeGoogle();
    final repository = SupabaseAuthRepository(source, google);

    await Future.wait([repository.connectGoogle(), repository.connectGoogle()]);

    expect(google.calls, 1);
    expect(source.linkCalls, 1);
  });

  test('identity conflict is typed and preserves guest ownership', () async {
    final source = _FakeAuthDataSource(currentUserId: 'valuable-guest')
      ..linkError = const AuthException(
        'Identity already belongs to another user',
        code: 'identity_already_exists',
      );
    final repository = SupabaseAuthRepository(source, _FakeGoogle());

    await expectLater(
      repository.connectGoogle(),
      throwsA(isA<GoogleAccountConflictAppError>()),
    );

    expect(source.currentIdentity!.id, 'valuable-guest');
    expect(source.currentIdentity!.isAnonymous, isTrue);
  });

  test(
    'returning Google login installs the returning Supabase identity',
    () async {
      final source = _FakeAuthDataSource(currentUserId: 'throwaway-guest');
      final repository = SupabaseAuthRepository(source, _FakeGoogle());

      final identity = await repository.signInWithGoogle();

      expect(identity.id, 'returning-user');
      expect(identity.googleConnected, isTrue);
      expect(source.googleSignInCalls, 1);
    },
  );
}
