import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/recovery/session_operation_scope.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../../core/errors/app_error.dart';
import '../domain/game_repository.dart';
import '../domain/player_game_secret.dart';

sealed class RoleSecretState {
  const RoleSecretState();
}

final class RoleSecretLoading extends RoleSecretState {
  const RoleSecretLoading();
}

final class RoleSecretReady extends RoleSecretState {
  const RoleSecretReady(this.secret);
  final PlayerGameSecret secret;
}

final class RoleSecretError extends RoleSecretState {
  const RoleSecretError(this.error);
  final AppError error;
}

class RoleSecretController extends Notifier<RoleSecretState> {
  int _request = 0;

  @override
  RoleSecretState build() {
    ref.watch(
      appSessionControllerProvider.select(
        (state) => state is AppSessionReady
            ? (state.profile.id, state.game?.gameId)
            : null,
      ),
    );
    Future.microtask(() {
      if (ref.mounted) load();
    });
    return const RoleSecretLoading();
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final request = ++_request;
    final valid = captureSessionScope(ref);
    final repository = ref.read(gameRepositoryProvider);
    if (repository == null) {
      state = const RoleSecretError(SecretUnavailableAppError());
      return;
    }
    state = const RoleSecretLoading();
    try {
      final secret = await repository.loadMySecret();
      if (valid() && request == _request) state = RoleSecretReady(secret);
    } on AppError catch (error) {
      if (valid() && request == _request) state = RoleSecretError(error);
    } catch (_) {
      if (valid() && request == _request)
        state = const RoleSecretError(SecretUnavailableAppError());
    }
  }
}

final roleSecretControllerProvider =
    NotifierProvider.autoDispose<RoleSecretController, RoleSecretState>(
      RoleSecretController.new,
    );
