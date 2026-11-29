import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../../monetization/application/monetization_controller.dart';
import '../domain/auth_identity.dart';
import '../domain/auth_repository.dart';
import 'app_session_controller.dart';

class GoogleAuthState {
  const GoogleAuthState({this.identity, this.loading = false, this.error});
  final AuthIdentity? identity;
  final bool loading;
  final AppError? error;
}

class GoogleAuthController extends Notifier<GoogleAuthState> {
  @override
  GoogleAuthState build() => const GoogleAuthState();

  Future<void> refreshIdentity() async {
    if (state.loading) return;
    final repository = ref.read(authRepositoryProvider);
    if (repository == null) return;
    state = GoogleAuthState(identity: state.identity, loading: true);
    try {
      state = GoogleAuthState(identity: await repository.refreshIdentity());
    } on AppError catch (error) {
      state = GoogleAuthState(identity: state.identity, error: error);
    } catch (_) {
      state = GoogleAuthState(
        identity: state.identity,
        error: const GoogleAuthAppError(),
      );
    }
  }

  Future<void> continueAsGuest() => _run(connect: false, guest: true);

  Future<void> connectCurrentGuest() => _run(connect: true);
  Future<void> signInToExistingAccount() => _run(connect: false);

  Future<void> _run({required bool connect, bool guest = false}) async {
    if (state.loading) return;
    state = GoogleAuthState(identity: state.identity, loading: true);
    try {
      final repository = ref.read(authRepositoryProvider);
      if (repository == null) throw const AuthInitializationAppError();
      final identity = guest
          ? await repository.startGuestSession()
          : connect
          ? await repository.connectGoogle()
          : await repository.signInWithGoogle();
      await ref.read(appSessionControllerProvider.notifier).initialize();
      await ref.read(monetizationControllerProvider.notifier).initialize();
      state = GoogleAuthState(identity: identity);
    } on GoogleAuthCancelledAppError catch (error) {
      state = GoogleAuthState(identity: state.identity, error: error);
    } on AppError catch (error) {
      state = GoogleAuthState(identity: state.identity, error: error);
    } catch (_) {
      state = GoogleAuthState(
        identity: state.identity,
        error: const GoogleAuthAppError(),
      );
    }
  }
}

final googleAuthControllerProvider =
    NotifierProvider<GoogleAuthController, GoogleAuthState>(
      GoogleAuthController.new,
    );
