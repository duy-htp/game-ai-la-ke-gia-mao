import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/application/app_session_controller.dart';
import '../../features/auth/application/app_session_state.dart';
import '../../features/auth/application/google_auth_controller.dart';
import '../../features/game/domain/game_status.dart';
import '../../features/monetization/application/monetization_controller.dart';
import 'presentation_feedback.dart';
import 'presentation_preferences.dart';
import 'party_components.dart';

/// Presentation observer only: never advances phases or modifies session data.
class PresentationShell extends ConsumerStatefulWidget {
  const PresentationShell({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<PresentationShell> createState() => _PresentationShellState();
}

class _PresentationShellState extends ConsumerState<PresentationShell>
    with WidgetsBindingObserver {
  bool active = true;
  @override
  void initState() {
    super.initState();
    active =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => active = state == AppLifecycleState.resumed);
    final f = ref.read(presentationFeedbackProvider);
    if (active)
      f.active = true;
    else
      unawaited(f.suspend());
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(presentationPreferencesProvider);
    final feedback = ref.read(presentationFeedbackProvider);
    feedback.active = active;
    feedback.providerBusy =
        ref.watch(googleAuthControllerProvider.select((v) => v.loading)) ||
        ref.watch(monetizationControllerProvider.select((v) => v.loading));
    ref.listen(presentationPreferencesProvider, (before, after) {
      if (before?.sound == true && !after.sound)
        unawaited(feedback.sound.stop().catchError((_) {}));
    });
    ref.listen(monetizationControllerProvider, (before, after) {
      final a = before?.authoritative, b = after.authoritative;
      final session = ref.read(appSessionControllerProvider);
      if (a != null &&
          b != null &&
          session is AppSessionReady &&
          a.dayResetsAt == b.dayResetsAt &&
          b.rewardedUsedToday > a.rewardedUsedToday) {
        unawaited(
          feedback.emit(
            PresentationCue.reward,
            event:
                '${session.profile.id}:reward:${b.dayResetsAt}:${b.rewardedUsedToday}',
          ),
        );
      }
    });
    ref.listen<AppSessionState>(appSessionControllerProvider, (before, after) {
      if (before is! AppSessionReady ||
          after is! AppSessionReady ||
          before.profile.id != after.profile.id)
        return;
      final prefix = after.profile.id;
      final game = after.game;
      if (before.room?.roomId == after.room?.roomId &&
          before.room != null &&
          after.room != null &&
          after.room!.revision > before.room!.revision) {
        final old = before.room!.members.map((m) => m.playerId).toSet();
        for (final member in after.room!.members) {
          if (!old.contains(member.playerId))
            unawaited(
              feedback.emit(
                PresentationCue.memberJoined,
                event:
                    '$prefix:join:${after.room!.roomId}:${member.playerId}:${member.joinedAt}',
              ),
            );
        }
      }
      if (game == null) return;
      if (before.game == null && game.status == GameStatus.roleReveal)
        unawaited(
          feedback.emit(
            PresentationCue.gameStart,
            event: '$prefix:start:${game.gameId}',
          ),
        );
      if (before.game?.gameId != game.gameId) return;
      if (game.activeTurn?.playerId == prefix &&
          game.activeTurn?.turnId != before.game?.activeTurn?.turnId)
        unawaited(
          feedback.emit(
            PresentationCue.turn,
            event: '$prefix:turn:${game.gameId}:${game.activeTurn?.turnId}',
          ),
        );
      if (game.voting?.currentUserHasVoted == true &&
          before.game?.voting?.currentUserHasVoted == false)
        unawaited(
          feedback.emit(
            PresentationCue.vote,
            event: '$prefix:vote:${game.gameId}:${game.voting?.roundNumber}',
          ),
        );
      if (game.status == GameStatus.result &&
          before.game?.status != GameStatus.result) {
        feedback.allowCelebration('$prefix:${game.gameId}');
        final role = game.participant(prefix)?.role;
        final won =
            (role == 'impostor') ==
            (game.result?.winnerTeam.name == 'impostor');
        if (role != null)
          unawaited(
            feedback.emit(
              won ? PresentationCue.victory : PresentationCue.defeat,
              event: '$prefix:result:${game.gameId}',
            ),
          );
      }
    });
    final media = MediaQuery.of(context);
    final reduced =
        prefs.reducedMotion ||
        media.disableAnimations ||
        media.accessibleNavigation;
    return MediaQuery(
      data: media.copyWith(disableAnimations: reduced),
      child: Stack(
        fit: StackFit.expand,
        children: [
          TickerMode(
            enabled: active,
            child: ExcludeSemantics(excluding: !active, child: widget.child),
          ),
          if (!active)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0xFF090B21),
                child: Center(child: PartyBrand()),
              ),
            ),
        ],
      ),
    );
  }
}
