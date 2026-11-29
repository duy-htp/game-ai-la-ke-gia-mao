import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import 'room_code.dart';

abstract interface class RoomInvitationService {
  Future<void> copy(RoomCode code);
  Future<void> share(RoomCode code, AppLocalizations l10n);
}

class NativeRoomInvitationService implements RoomInvitationService {
  static const channel = MethodChannel('ai_la_ke_gia_mao/room_invitation');
  @override
  Future<void> copy(RoomCode code) =>
      Clipboard.setData(ClipboardData(text: code.value));
  @override
  Future<void> share(RoomCode code, AppLocalizations l10n) => channel
      .invokeMethod<void>('share', {'text': l10n.roomInvitation(code.value)});
}

final roomInvitationProvider = Provider<RoomInvitationService>(
  (ref) => NativeRoomInvitationService(),
);
