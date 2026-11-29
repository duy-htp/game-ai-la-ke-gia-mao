import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../domain/auth_identity.dart';
import '../domain/auth_repository.dart';

class AuthRemoteIdentity {
  const AuthRemoteIdentity(this.id, this.isAnonymous, this.googleConnected);
  final String id;
  final bool isAnonymous;
  final bool googleConnected;
}

abstract interface class GoogleIdentityProvider {
  Future<String> authenticate();
}

class NativeGoogleIdentityProvider implements GoogleIdentityProvider {
  NativeGoogleIdentityProvider(this.webClientId, this.iosClientId);
  final String webClientId;
  final String iosClientId;
  Future<void>? _initialization;

  @override
  Future<String> authenticate() async {
    if (webClientId.isEmpty || (Platform.isIOS && iosClientId.isEmpty)) {
      throw const GoogleAuthConfigurationAppError();
    }
    try {
      await (_initialization ??= GoogleSignIn.instance.initialize(
        clientId: Platform.isIOS ? iosClientId : null,
        serverClientId: webClientId,
      ));
      final token =
          (await GoogleSignIn.instance.authenticate()).authentication.idToken;
      if (token == null || token.isEmpty) throw const GoogleAuthAppError();
      return token;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const GoogleAuthCancelledAppError();
      }
      throw const GoogleAuthAppError();
    }
  }
}

abstract interface class AuthRemoteDataSource {
  AuthRemoteIdentity? get currentIdentity;

  Future<AuthRemoteIdentity?> fetchIdentity();
  Future<AuthRemoteIdentity?> signInAnonymously();
  Future<AuthRemoteIdentity?> linkGoogleIdToken(String token);
  Future<AuthRemoteIdentity?> signInWithGoogleIdToken(String token);
}

class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  SupabaseAuthRemoteDataSource(this._client);

  final SupabaseClient _client;

  AuthRemoteIdentity? _identity(User? user) => user == null
      ? null
      : AuthRemoteIdentity(
          user.id,
          user.isAnonymous,
          user.identities?.any((value) => value.provider == 'google') ?? false,
        );

  @override
  AuthRemoteIdentity? get currentIdentity =>
      _identity(_client.auth.currentSession?.user);

  @override
  Future<AuthRemoteIdentity?> fetchIdentity() async =>
      _identity((await _client.auth.getUser()).user);

  @override
  Future<AuthRemoteIdentity?> signInAnonymously() async =>
      _identity((await _client.auth.signInAnonymously()).user);

  @override
  Future<AuthRemoteIdentity?> linkGoogleIdToken(String token) async =>
      _identity(
        (await _client.auth.linkIdentityWithIdToken(
          provider: OAuthProvider.google,
          idToken: token,
        )).user,
      );

  @override
  Future<AuthRemoteIdentity?> signInWithGoogleIdToken(String token) async =>
      _identity(
        (await _client.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: token,
        )).user,
      );
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._dataSource, [this._google]);

  final AuthRemoteDataSource _dataSource;
  final GoogleIdentityProvider? _google;
  Future<AuthIdentity>? _pendingAuthentication;
  Future<AuthIdentity>? _pendingGoogleOperation;
  AuthIdentity? _authenticatedIdentity;

  AuthIdentity _domain(AuthRemoteIdentity value) => AuthIdentity(
    id: value.id,
    isAnonymous: value.isAnonymous,
    googleConnected: value.googleConnected,
  );

  @override
  Future<AuthIdentity?> restoreIdentity() async {
    final restored = _dataSource.currentIdentity;
    if (restored == null) {
      _authenticatedIdentity = null;
      return null;
    }
    if (_authenticatedIdentity?.id == restored.id) {
      return _authenticatedIdentity;
    }
    return _authenticatedIdentity = _domain(restored);
  }

  @override
  Future<AuthIdentity> ensureAuthenticated() async =>
      await restoreIdentity() ?? (throw const SessionExpiredAppError());

  @override
  Future<AuthIdentity> startGuestSession() => _pendingAuthentication ??=
      _startGuestSession().whenComplete(() => _pendingAuthentication = null);

  Future<AuthIdentity> _startGuestSession() async =>
      await restoreIdentity() ?? await _signInAnonymously();

  Future<AuthIdentity> _signInAnonymously() async {
    try {
      final remote = await _dataSource.signInAnonymously();
      if (remote == null) throw const AnonymousSignInAppError();
      final identity = _domain(remote);
      _authenticatedIdentity = identity;
      return identity;
    } on AppError {
      rethrow;
    } catch (error) {
      throw const AnonymousSignInAppError();
    }
  }

  @override
  Future<AuthIdentity> refreshIdentity() async {
    final before = _dataSource.currentIdentity;
    if (before == null) throw const SessionExpiredAppError();
    try {
      return await _fetchIdentity(before.id);
    } on AppError {
      rethrow;
    } catch (_) {
      throw const GoogleAuthAppError();
    }
  }

  Future<AuthIdentity> _fetchIdentity(
    String expectedUid, {
    bool requireGoogle = false,
  }) async {
    final remote = await _dataSource.fetchIdentity();
    if (remote == null) throw const SessionExpiredAppError();
    if (remote.id != expectedUid ||
        _dataSource.currentIdentity?.id != expectedUid) {
      throw const AuthIdentityChangedAppError();
    }
    if (requireGoogle && !remote.googleConnected) {
      throw const GoogleAuthAppError();
    }
    return _authenticatedIdentity = _domain(remote);
  }

  @override
  Future<AuthIdentity> connectGoogle() => _deduplicateGoogle(() async {
    final before = _dataSource.currentIdentity;
    if (before == null) throw const SessionExpiredAppError();
    if (!before.isAnonymous && before.googleConnected) {
      return refreshIdentity();
    }
    try {
      final result = await _dataSource.linkGoogleIdToken(
        await _requireGoogle().authenticate(),
      );
      if (result == null) throw const GoogleAuthAppError();
      if (result.id != before.id) throw const AuthIdentityChangedAppError();
      return await _fetchIdentity(before.id, requireGoogle: true);
    } on AppError {
      rethrow;
    } on AuthException catch (error) {
      if (error.code == 'identity_already_exists' || error.code == 'conflict') {
        throw const GoogleAccountConflictAppError();
      }
      throw const GoogleAuthAppError();
    } catch (_) {
      throw const GoogleAuthAppError();
    }
  });

  @override
  Future<AuthIdentity> signInWithGoogle() => _deduplicateGoogle(() async {
    try {
      final result = await _dataSource.signInWithGoogleIdToken(
        await _requireGoogle().authenticate(),
      );
      if (result == null) throw const GoogleAuthAppError();
      return await _fetchIdentity(result.id, requireGoogle: true);
    } on AppError {
      rethrow;
    } catch (_) {
      throw const GoogleAuthAppError();
    }
  });

  GoogleIdentityProvider _requireGoogle() =>
      _google ?? (throw const GoogleAuthConfigurationAppError());

  Future<AuthIdentity> _deduplicateGoogle(
    Future<AuthIdentity> Function() operation,
  ) => _pendingGoogleOperation ??= operation().whenComplete(
    () => _pendingGoogleOperation = null,
  );
}
