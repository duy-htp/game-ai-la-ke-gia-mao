import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/application/app_session_controller.dart';
import '../../features/auth/application/app_session_state.dart';

/// Ignore delayed responses after account/room/game boundaries, including replay.
bool Function() captureSessionScope(Ref ref) {
  final session = ref.read(appSessionControllerProvider);
  final uid = session is AppSessionReady ? session.profile.id : null;
  final generation = ref
      .read(appSessionControllerProvider.notifier)
      .contextGeneration;
  return () {
    if (!ref.mounted) return false;
    final current = ref.read(appSessionControllerProvider);
    return current is AppSessionReady &&
        current.profile.id == uid &&
        generation ==
            ref.read(appSessionControllerProvider.notifier).contextGeneration;
  };
}
