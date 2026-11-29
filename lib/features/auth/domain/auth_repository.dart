import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_identity.dart';

abstract interface class AuthRepository {
  /// Restores an existing identity; never creates an account.
  Future<AuthIdentity?> restoreIdentity();

  /// Creates a guest only after an explicit user choice.
  Future<AuthIdentity> startGuestSession();
  Future<AuthIdentity> ensureAuthenticated();

  /// Retrieves the current user from the auth server, bypassing cached identity.
  Future<AuthIdentity> refreshIdentity();
  Future<AuthIdentity> connectGoogle();
  Future<AuthIdentity> signInWithGoogle();
}

final authRepositoryProvider = Provider<AuthRepository?>((ref) => null);
