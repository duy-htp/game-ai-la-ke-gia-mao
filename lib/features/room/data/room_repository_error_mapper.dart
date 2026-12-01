import '../../../core/logging/local_diagnostics.dart';

import 'dart:io';
import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';

abstract final class RoomRepositoryErrorMapper {
  static AppError map(Object error) {
    LocalDiagnostics.shared.record(
      DiagnosticEvent.rpc,
      DiagnosticCategory.unavailable,
    );
    if (error is AppError) return error;
    if (error is SocketException || error is TimeoutException)
      return const NetworkAppError();
    if (error is PostgrestException) {
      return switch (error.message) {
        'host_required' || 'not_host' => const HostRequiredAppError(),
        'stale_room_settings' => const StaleRoomSettingsAppError(),
        'game_already_started' => const RoomInGameAppError(),
        'invalid_room_code' => const InvalidRoomCodeAppError(),
        'room_not_found' => const RoomNotFoundAppError(),
        'room_closed' => const RoomClosedAppError(),
        'room_full' => const RoomFullAppError(),
        'already_in_another_room' => const AlreadyInAnotherRoomAppError(),
        'unsupported_game_type' => const UnsupportedGameTypeAppError(),
        'invalid_max_players' => const InvalidMaxPlayersAppError(),
        'profile_required' => const ProfileRequiredAppError(),
        'not_room_member' => const NotRoomMemberAppError(),
        'room_in_game' => const RoomInGameAppError(),
        _ => const RoomOperationAppError(),
      };
    }
    return const RoomOperationAppError();
  }
}
