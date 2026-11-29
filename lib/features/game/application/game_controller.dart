import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/recovery/session_operation_scope.dart';
import '../../auth/application/app_session_state.dart';
import '../../../core/recovery/recovery_controller.dart';
import '../../auth/application/app_session_controller.dart';
import '../domain/game_repository.dart';

sealed class GameActionState {
  const GameActionState();
}

final class GameActionIdle extends GameActionState {
  const GameActionIdle();
}

final class GameActionSubmitting extends GameActionState {
  const GameActionSubmitting();
}

final class GameActionError extends GameActionState {
  const GameActionError(this.error);
  final AppError error;
}

class GameController extends Notifier<GameActionState> {
  String? _requestId;
  String? _requestRoom;
  @override
  GameActionState build() => const GameActionIdle();
  Future<void> startGame() async {
    if (state is GameActionSubmitting) return;
    final repository = ref.read(gameRepositoryProvider);
    if (repository == null) {
      state = const GameActionError(GameOperationAppError());
      return;
    }
    final valid = captureSessionScope(ref);
    final session = ref.read(appSessionControllerProvider);
    if (session is! AppSessionReady || session.room == null) return;
    final requestRoom =
        '${session.profile.id}:${session.room!.roomId}:${session.game?.gameId}';
    if (_requestRoom != requestRoom) {
      _requestId = null;
      _requestRoom = requestRoom;
    }
    _requestId ??= const Uuid().v4();
    state = const GameActionSubmitting();
    try {
      final game = await repository.startGame(_requestId!);
      if (!valid()) {
        _requestId = null;
        if (ref.mounted) state = const GameActionIdle();
        return;
      }
      _requestId = null;
      ref.read(appSessionControllerProvider.notifier).setGame(game);
      state = const GameActionIdle();
    } on AppError catch (error) {
      if (!valid()) {
        _requestId = null;
        if (ref.mounted) state = const GameActionIdle();
        return;
      }
      if (error is NetworkAppError) {
        await ref
            .read(recoveryControllerProvider.notifier)
            .recover(RecoveryReason.uncertainMutation);
        if (!ref.mounted) return;
        final recovered = ref.read(appSessionControllerProvider);
        if (recovered is AppSessionReady && recovered.game != null)
          _requestId = null;
        state = const GameActionError(NetworkAppError());
      } else {
        state = GameActionError(error);
      }
    } catch (_) {
      if (ref.mounted) state = const GameActionError(GameOperationAppError());
    }
  }
}

final gameControllerProvider =
    NotifierProvider<GameController, GameActionState>(GameController.new);
