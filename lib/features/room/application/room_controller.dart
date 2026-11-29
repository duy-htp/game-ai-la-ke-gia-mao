import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/recovery/session_operation_scope.dart';
import '../../auth/application/app_session_state.dart';
import '../../../core/recovery/recovery_controller.dart';
import '../../auth/application/app_session_controller.dart';
import '../domain/game_type.dart';
import '../domain/room_code.dart';
import '../domain/room_repository.dart';
import '../domain/lobby_settings.dart';
import 'room_action_state.dart';

final createRequestIdProvider = Provider<String Function()>(
  (ref) => const Uuid().v4,
);

class RoomController extends Notifier<RoomActionState> {
  String? _pendingCreateRequestId;
  int? _createGeneration;

  @override
  RoomActionState build() => const RoomActionIdle();

  Future<void> createRoom({int maxPlayers = 6}) async {
    if (state is RoomActionSubmitting) return;
    final valid = captureSessionScope(ref);
    if (maxPlayers < 3 || maxPlayers > 10) {
      state = const RoomActionError(InvalidMaxPlayersAppError());
      return;
    }
    final repository = ref.read(roomRepositoryProvider);
    if (repository == null) {
      state = const RoomActionError(RoomOperationAppError());
      return;
    }
    final generation = ref
        .read(appSessionControllerProvider.notifier)
        .contextGeneration;
    if (_createGeneration != generation) {
      _pendingCreateRequestId = null;
      _createGeneration = generation;
    }
    _pendingCreateRequestId ??= ref.read(createRequestIdProvider)();
    state = const RoomActionSubmitting(RoomAction.create);
    try {
      final room = await repository.createRoom(
        gameType: GameType.impostor,
        maxPlayers: maxPlayers,
        requestId: _pendingCreateRequestId!,
      );
      _pendingCreateRequestId = null;
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      ref.read(appSessionControllerProvider.notifier).setRoom(room);
      state = const RoomActionIdle();
    } on AppError catch (error) {
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      await _reconcileOrFail(error);
    } catch (_) {
      if (ref.mounted) state = const RoomActionError(RoomOperationAppError());
    }
  }

  Future<void> joinRoom(String input) async {
    if (state is RoomActionSubmitting) return;
    final valid = captureSessionScope(ref);
    final repository = ref.read(roomRepositoryProvider);
    if (repository == null) {
      state = const RoomActionError(RoomOperationAppError());
      return;
    }
    try {
      final code = RoomCode.parse(input);
      state = const RoomActionSubmitting(RoomAction.join);
      final room = await repository.joinRoom(code);
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      ref.read(appSessionControllerProvider.notifier).setRoom(room);
      state = const RoomActionIdle();
    } on AppError catch (error) {
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      await _reconcileOrFail(error);
    } catch (_) {
      if (ref.mounted) state = const RoomActionError(RoomOperationAppError());
    }
  }

  Future<void> leaveRoom() async {
    if (state is RoomActionSubmitting) return;
    final valid = captureSessionScope(ref);
    final repository = ref.read(roomRepositoryProvider);
    if (repository == null) {
      state = const RoomActionError(RoomOperationAppError());
      return;
    }
    state = const RoomActionSubmitting(RoomAction.leave);
    try {
      await repository.leaveRoom();
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      ref.read(appSessionControllerProvider.notifier).clearRoom();
      state = const RoomActionIdle();
    } on AppError catch (error) {
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      await _reconcileOrFail(error);
    } catch (_) {
      if (ref.mounted) state = const RoomActionError(RoomOperationAppError());
    }
  }

  Future<void> setReady(bool value) async {
    if (state is RoomActionSubmitting) return;
    final valid = captureSessionScope(ref);
    final repository = ref.read(roomRepositoryProvider);
    if (repository == null) return;
    state = const RoomActionSubmitting(RoomAction.ready);
    try {
      final room = await repository.setReady(value);
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      ref.read(appSessionControllerProvider.notifier).setRoom(room);
      state = const RoomActionIdle();
    } on AppError catch (error) {
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      await _reconcileOrFail(error);
    } catch (_) {
      if (ref.mounted) state = const RoomActionError(RoomOperationAppError());
    }
  }

  Future<void> updateSettings(
    LobbySettings settings, {
    int? expectedRevision,
    String? expectedRoomId,
  }) async {
    if (state is RoomActionSubmitting) return;
    final valid = captureSessionScope(ref);
    final repository = ref.read(roomRepositoryProvider);
    if (repository == null) return;
    state = const RoomActionSubmitting(RoomAction.settings);
    try {
      final session = ref.read(appSessionControllerProvider);
      final room = await repository.updateSettings(
        settings,
        expectedRoomId:
            expectedRoomId ??
            (session is AppSessionReady ? session.room?.roomId : null),
        expectedRevision:
            expectedRevision ??
            (session is AppSessionReady ? session.room?.revision : null),
      );
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      ref.read(appSessionControllerProvider.notifier).setRoom(room);
      state = const RoomActionIdle();
    } on AppError catch (error) {
      if (!valid()) {
        if (ref.mounted) state = const RoomActionIdle();
        return;
      }
      await _reconcileOrFail(error);
    } catch (_) {
      if (ref.mounted) state = const RoomActionError(RoomOperationAppError());
    }
  }

  void clearError() {
    if (state is! RoomActionSubmitting) state = const RoomActionIdle();
  }

  Future<void> _reconcileOrFail(AppError error) async {
    if (error is NetworkAppError || error is StaleRoomSettingsAppError) {
      await ref
          .read(recoveryControllerProvider.notifier)
          .recover(RecoveryReason.uncertainMutation);
      if (ref.mounted) state = RoomActionError(error);
    } else {
      state = RoomActionError(error);
    }
  }
}

final roomControllerProvider =
    NotifierProvider<RoomController, RoomActionState>(RoomController.new);
