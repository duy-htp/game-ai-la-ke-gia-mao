import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/recovery/session_operation_scope.dart';
import '../../../core/recovery/recovery_controller.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../profile/application/profile_controller.dart';
import '../domain/game_snapshot.dart';
import '../domain/game_repository.dart';
import '../domain/game_status.dart';

sealed class GamePhaseActionState {
  const GamePhaseActionState();
}

final class GamePhaseIdle extends GamePhaseActionState {
  const GamePhaseIdle();
}

final class GamePhaseSubmitting extends GamePhaseActionState {
  const GamePhaseSubmitting();
}

final class GamePhaseFailure extends GamePhaseActionState {
  const GamePhaseFailure(this.error);
  final AppError error;
}

class GamePhaseController extends Notifier<GamePhaseActionState> {
  bool _advancing = false;
  bool _performing = false;

  @override
  GamePhaseActionState build() => const GamePhaseIdle();

  Future<void> acknowledgeRole() =>
      _perform((repository) => repository.acknowledgeRole());

  Future<void> submitClue(String text) =>
      _perform((repository) => repository.submitClue(text.trim()));

  Future<void> setDiscussionReady(bool ready) =>
      _perform((repository) => repository.setDiscussionReady(ready));

  Future<void> submitVote(String targetPlayerId) =>
      _perform((repository) => repository.submitVote(targetPlayerId));

  Future<void> submitFinalGuess(String choiceId) =>
      _perform((repository) => repository.submitFinalGuess(choiceId));

  Future<void> playAgain() async {
    if (_performing || state is GamePhaseSubmitting) return;
    final valid = captureSessionScope(ref);
    final repository = ref.read(gameRepositoryProvider);
    if (repository == null) return;
    state = const GamePhaseSubmitting();
    try {
      final room = await repository.playAgain();
      if (!valid()) {
        if (ref.mounted) state = const GamePhaseIdle();
        return;
      }
      ref
          .read(appSessionControllerProvider.notifier)
          .applyRecovered(room: room, game: null);
      state = const GamePhaseIdle();
    } on AppError catch (error) {
      if (!valid()) {
        if (ref.mounted) state = const GamePhaseIdle();
        return;
      }
      if (error is NetworkAppError) {
        await ref
            .read(recoveryControllerProvider.notifier)
            .recover(RecoveryReason.uncertainMutation);
        if (ref.mounted) state = const GamePhaseFailure(NetworkAppError());
      } else {
        state = GamePhaseFailure(error);
      }
    } catch (_) {
      if (ref.mounted) state = const GamePhaseFailure(GameOperationAppError());
    }
  }

  Future<void> advanceIfDue() async {
    if (_advancing) return;
    _advancing = true;
    try {
      await _perform(
        (repository) => repository.advanceIfDue(),
        showBusy: false,
      );
    } finally {
      _advancing = false;
    }
  }

  Future<void> refresh() async {
    final valid = captureSessionScope(ref);
    final repository = ref.read(gameRepositoryProvider);
    if (repository == null) return;
    try {
      final game = await repository.loadCurrentGame();
      if (valid() && game != null) _apply(game);
    } catch (_) {}
  }

  Future<void> _perform(
    Future<GameSnapshot> Function(GameRepository repository) operation, {
    bool showBusy = true,
  }) async {
    if (_performing || state is GamePhaseSubmitting) return;
    final valid = captureSessionScope(ref);
    final repository = ref.read(gameRepositoryProvider);
    if (repository == null) {
      state = const GamePhaseFailure(GameOperationAppError());
      return;
    }
    _performing = true;
    if (showBusy) state = const GamePhaseSubmitting();
    try {
      final game = await operation(repository);
      if (!valid()) {
        if (showBusy && ref.mounted) state = const GamePhaseIdle();
        return;
      }
      _apply(game);
      if (showBusy) state = const GamePhaseIdle();
    } on AppError catch (error) {
      if (!valid()) {
        if (ref.mounted) state = const GamePhaseIdle();
        return;
      }
      if (error is NetworkAppError) {
        await ref
            .read(recoveryControllerProvider.notifier)
            .recover(RecoveryReason.uncertainMutation);
        if (ref.mounted) state = const GamePhaseFailure(NetworkAppError());
      } else {
        state = GamePhaseFailure(error);
      }
    } catch (_) {
      if (ref.mounted) state = const GamePhaseFailure(GameOperationAppError());
    } finally {
      _performing = false;
    }
  }

  void _apply(GameSnapshot game) {
    final current = ref.read(appSessionControllerProvider);
    final previous = current is AppSessionReady ? current.game : null;
    if (previous?.gameId == game.gameId &&
        previous?.revision == game.revision &&
        previous?.status == game.status) {
      return;
    }
    ref.read(appSessionControllerProvider.notifier).setGame(game);
    if (game.status == GameStatus.result) {
      unawaited(ref.read(profileControllerProvider.notifier).refresh());
    }
  }
}

final gamePhaseControllerProvider =
    NotifierProvider<GamePhaseController, GamePhaseActionState>(
      GamePhaseController.new,
    );
