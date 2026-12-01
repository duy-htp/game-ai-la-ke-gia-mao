import '../../../core/presentation/presentation_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/presentation/party_components.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_message_mapper.dart';
import '../../room/application/room_action_state.dart';
import '../../room/presentation/leave_room_confirmation.dart';
import '../../../core/localization/localization_extension.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../room/application/room_controller.dart';
import '../../monetization/application/monetization_controller.dart';
import '../application/game_phase_controller.dart';
import '../domain/game_snapshot.dart';

class GameResultScreen extends ConsumerWidget {
  const GameResultScreen({super.key});
  static const screenKey = Key('game-result-screen');
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(appSessionControllerProvider) as AppSessionReady;
    final game = session.game!;
    final result = game.result!;
    final keyword = result.localizedKeyword(
      Localizations.localeOf(context).languageCode,
    );
    final host = session.room?.hostId == session.profile.id;
    final oldLevel =
        ((result.reward.newXp - result.reward.xpGained) ~/ 500) + 1;
    final phaseAction = ref.watch(gamePhaseControllerProvider);
    final roomAction = ref.watch(roomControllerProvider);
    final busy =
        phaseAction is GamePhaseSubmitting ||
        roomAction is RoomActionSubmitting;
    final ownRole = game.participants
        .where((p) => p.playerId == session.profile.id)
        .firstOrNull
        ?.role;
    final won =
        (ownRole == 'impostor') == (result.winnerTeam == WinnerTeam.impostor);
    return Scaffold(
      key: screenKey,
      appBar: AppBar(title: Text(context.l10n.gameResultTitle)),
      body: ListView(
        padding: PartyTokens.pagePadding(context),
        children: [
          PhaseHint(text: context.l10n.phaseResultHelp),
          const _ResultAdGate(),
          _ResultEmblem(
            event: '${session.profile.id}:${game.gameId}',
            won: ownRole != null && won,
          ),
          Text(
            result.winnerTeam == WinnerTeam.normal
                ? context.l10n.normalTeamWins
                : context.l10n.impostorTeamWins,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (ownRole != null)
            Text(won ? context.l10n.playerWon : context.l10n.playerLost),
          Text(context.l10n.resultKeyword(keyword)),
          if (phaseAction is GamePhaseFailure)
            Text(ErrorMessageMapper.localize(phaseAction.error, context.l10n)),
          if (roomAction is RoomActionError)
            Text(ErrorMessageMapper.localize(roomAction.error, context.l10n)),
          Text(switch (result.reason) {
            GameResultReason.normalEliminated =>
              context.l10n.resultReasonNormalEliminated,
            GameResultReason.impostorFinalGuessCorrect =>
              context.l10n.resultReasonGuessCorrect,
            GameResultReason.impostorFinalGuessWrong =>
              context.l10n.resultReasonGuessWrong,
            GameResultReason.impostorFinalGuessTimeout =>
              context.l10n.resultReasonGuessTimeout,
          }),
          for (final p in game.participants)
            ListTile(
              title: Text(p.username),
              subtitle: Text(
                p.role == 'impostor'
                    ? context.l10n.resultImpostorRole
                    : context.l10n.resultNormalRole,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (game.voting != null)
                    Text(
                      context.l10n.resultVoteCount(
                        game.voting!.results
                                .where((v) => v.playerId == p.playerId)
                                .firstOrNull
                                ?.voteCount ??
                            0,
                      ),
                    ),
                  if (p.playerId == result.eliminatedPlayerId)
                    const Icon(Icons.close),
                ],
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(context.l10n.xpGained(result.reward.xpGained)),
                  Text(context.l10n.coinsGained(result.reward.coinsGained)),
                  Text(
                    context.l10n.newTotals(
                      result.reward.newXp,
                      result.reward.newCoins,
                      result.reward.newLevel,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (result.reward.newLevel > oldLevel)
            Text(
              context.l10n.levelUp,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          if (host)
            FilledButton(
              key: const Key('play-again'),
              onPressed: busy
                  ? null
                  : () => ref
                        .read(gamePhaseControllerProvider.notifier)
                        .playAgain(),
              child: Text(context.l10n.playAgain),
            )
          else
            Text(context.l10n.waitingForHost),
          OutlinedButton(
            key: const Key('leave-result-room'),
            onPressed: busy
                ? null
                : () async {
                    if (await confirmLeaveRoom(context) && context.mounted) {
                      final current = ref.read(appSessionControllerProvider);
                      if (current is AppSessionReady &&
                          current.game?.gameId == game.gameId) {
                        await ref
                            .read(roomControllerProvider.notifier)
                            .leaveRoom();
                      }
                    }
                  },
            child: Text(context.l10n.leaveRoom),
          ),
        ],
      ),
    );
  }
}

class _ResultAdGate extends ConsumerStatefulWidget {
  const _ResultAdGate();
  @override
  ConsumerState<_ResultAdGate> createState() => _ResultAdGateState();
}

class _ResultAdGateState extends ConsumerState<_ResultAdGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted)
        ref
            .read(presentationFeedbackProvider)
            .silenceDuring(
              () => ref
                  .read(monetizationControllerProvider.notifier)
                  .onResultVisible(),
            );
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _ResultEmblem extends ConsumerStatefulWidget {
  const _ResultEmblem({required this.event, required this.won});
  final String event;
  final bool won;
  @override
  ConsumerState<_ResultEmblem> createState() => _ResultEmblemState();
}

class _ResultEmblemState extends ConsumerState<_ResultEmblem> {
  late final bool animate;
  @override
  void initState() {
    super.initState();
    animate = ref
        .read(presentationFeedbackProvider)
        .takeCelebration(widget.event);
  }

  @override
  Widget build(BuildContext context) => PartyEntrance(
    animate: animate,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: ExcludeSemantics(
        child: Icon(
          widget.won ? Icons.emoji_events_rounded : Icons.flag_outlined,
          color: AppColors.gold,
          size: 72,
        ),
      ),
    ),
  );
}
