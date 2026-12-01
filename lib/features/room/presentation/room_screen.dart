import '../../../core/presentation/party_components.dart';
import '../../social/presentation/social_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_message_mapper.dart';
import '../../../core/recovery/recovery_controller.dart';
import '../domain/room_invitation.dart';
import 'leave_room_confirmation.dart';
import '../../../core/localization/localization_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../profile/domain/avatar_catalog.dart';
import '../../profile/presentation/avatar_badge.dart';
import '../application/room_action_state.dart';
import '../application/room_controller.dart';
import '../application/room_realtime_controller.dart';
import '../domain/lobby_settings.dart';
import '../domain/room_repository.dart';
import '../domain/room_realtime.dart';
import '../domain/room_snapshot.dart';
import '../../game/application/game_controller.dart';

class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key});
  static const screenKey = Key('room-screen');
  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> {
  LobbySettings? _draft;
  LobbySettings? _draftBase;
  String? _draftRoom;
  bool _inviting = false;

  Future<void> _invite(bool share) async {
    if (_inviting) return;
    final session = ref.read(appSessionControllerProvider);
    if (session is! AppSessionReady || session.room == null) return;
    setState(() => _inviting = true);
    try {
      final service = ref.read(roomInvitationProvider);
      if (share) {
        await service.share(session.room!.code, context.l10n);
      } else {
        await service.copy(session.room!.code);
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.roomCodeCopied)));
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.roomInvitationFailed)),
        );
    } finally {
      if (mounted) setState(() => _inviting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(appSessionControllerProvider);
    if (session is! AppSessionReady || session.room == null) {
      return const SizedBox.shrink();
    }
    final room = session.room!;
    final isHost = room.hostId == session.profile.id;
    final realtime = ref.watch(roomRealtimeControllerProvider);
    final action = ref.watch(roomControllerProvider);
    final gameAction = ref.watch(gameControllerProvider);
    final busy =
        action is RoomActionSubmitting || gameAction is GameActionSubmitting;
    // Preserve an unsaved host draft across membership/ready revisions. Only an
    // authoritative settings change replaces it.
    if (!isHost ||
        _draftRoom != room.roomId ||
        _draft == null ||
        (_draftBase != room.settings && _draft == _draftBase)) {
      _draftRoom = room.roomId;
      _draft = room.settings;
      _draftBase = room.settings;
    }
    final conflict = _draftBase != room.settings;
    final unready = room.members.where((m) => !m.isHost && !m.isReady).length;
    final reason = room.members.length < 3
        ? context.l10n.minimumPlayersRequired
        : unready > 0
        ? context.l10n.waitingReadyPlayers(unready)
        : context.l10n.invalidLobbySettings;

    return Scaffold(
      key: RoomScreen.screenKey,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.waitingRoom,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const SocialEntry(compact: true, embedded: true),
                      _ConnectionChip(state: realtime.connection),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    room.code.value,
                    key: const Key('room-code'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displaySmall
                        ?.copyWith(color: AppColors.gold, letterSpacing: 7),
                  ),
                  Text(context.l10n.gameTitle, textAlign: TextAlign.center),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    children: [
                      TextButton.icon(
                        key: const Key('copy-room-code'),
                        onPressed: _inviting ? null : () => _invite(false),
                        icon: const Icon(Icons.copy),
                        label: Text(context.l10n.copyRoomCode),
                      ),
                      TextButton.icon(
                        key: const Key('share-room-code'),
                        onPressed: _inviting ? null : () => _invite(true),
                        icon: const Icon(Icons.share),
                        label: Text(context.l10n.shareRoomCode),
                      ),
                    ],
                  ),
                  if (isHost && session.game == null)
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => openSocialDialog(
                              context,
                              invitingRoomId: room.roomId,
                            ),
                      icon: const Icon(Icons.person_add),
                      label: Text(context.l10n.socialInviteFriend),
                    ),
                  if (action is RoomActionError ||
                      gameAction is GameActionError) ...[
                    Text(
                      ErrorMessageMapper.localize(
                        action is RoomActionError
                            ? action.error
                            : (gameAction as GameActionError).error,
                        context.l10n,
                      ),
                      key: const Key('lobby-error'),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => ref
                                .read(recoveryControllerProvider.notifier)
                                .recover(RecoveryReason.manual),
                      child: Text(context.l10n.retry),
                    ),
                  ],
                  PhaseHint(text: context.l10n.lobbyReadyHint),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n.players,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        context.l10n.capacity(
                          room.members.length,
                          room.maxPlayers,
                        ),
                      ),
                    ],
                  ),
                  _MemberList(room: room, online: realtime.onlinePlayerIds),
                  const SizedBox(height: 18),
                  if (conflict) ...[
                    Text(context.l10n.staleRoomSettings),
                    TextButton(
                      key: const Key('reload-room-settings'),
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              _draft = room.settings;
                              _draftBase = room.settings;
                            }),
                      child: Text(context.l10n.reloadRoomSettings),
                    ),
                  ],
                  _SettingsCard(
                    room: room,
                    draft: _draft!,
                    isHost: isHost,
                    busy: busy || conflict,
                    onChanged: (value) => setState(() => _draft = value),
                    onSave: () async {
                      await ref
                          .read(roomControllerProvider.notifier)
                          .updateSettings(
                            _draft!,
                            expectedRevision: room.revision,
                            expectedRoomId: room.roomId,
                          );
                      if (!mounted) return;
                      final updated = ref.read(appSessionControllerProvider);
                      if (updated is AppSessionReady &&
                          updated.room?.settings == _draft) {
                        setState(() => _draftBase = _draft);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  if (isHost)
                    FilledButton.icon(
                      key: const Key('start-game-button'),
                      onPressed:
                          room.canStart && !busy && _draft == room.settings
                          ? ref.read(gameControllerProvider.notifier).startGame
                          : null,
                      icon: gameAction is GameActionSubmitting
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        _draft != room.settings
                            ? context.l10n.saveSettings
                            : room.canStart
                            ? context.l10n.startGame
                            : reason,
                      ),
                    )
                  else
                    FilledButton.icon(
                      key: const Key('ready-button'),
                      onPressed: busy
                          ? null
                          : () {
                              final self = room.members.firstWhere(
                                (m) => m.playerId == session.profile.id,
                              );
                              ref
                                  .read(roomControllerProvider.notifier)
                                  .setReady(!self.isReady);
                            },
                      icon: Icon(
                        room.members
                                .firstWhere(
                                  (m) => m.playerId == session.profile.id,
                                )
                                .isReady
                            ? Icons.close_rounded
                            : Icons.check_rounded,
                      ),
                      label: Text(
                        room.members
                                .firstWhere(
                                  (m) => m.playerId == session.profile.id,
                                )
                                .isReady
                            ? context.l10n.cancelReady
                            : context.l10n.ready,
                      ),
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const Key('leave-room-button'),
                    onPressed: busy
                        ? null
                        : () async {
                            if (await confirmLeaveRoom(context) && mounted) {
                              final current = ref.read(
                                appSessionControllerProvider,
                              );
                              if (current is AppSessionReady &&
                                  current.room?.roomId == room.roomId) {
                                await ref
                                    .read(roomControllerProvider.notifier)
                                    .leaveRoom();
                              }
                            }
                          },
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(context.l10n.leaveRoom),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConnectionChip extends StatelessWidget {
  const _ConnectionChip({required this.state});
  final RoomConnectionState state;
  @override
  Widget build(BuildContext context) => Chip(
    key: const Key('connection-indicator'),
    avatar: Icon(
      state == RoomConnectionState.connected ? Icons.wifi : Icons.sync,
      size: 16,
    ),
    label: Text(
      state == RoomConnectionState.connected
          ? context.l10n.online
          : context.l10n.reconnecting,
    ),
  );
}

class _MemberList extends StatefulWidget {
  const _MemberList({required this.room, required this.online});
  final RoomSnapshot room;
  final Set<String> online;
  @override
  State<_MemberList> createState() => _MemberListState();
}

class _MemberListState extends State<_MemberList> {
  Set<String> arrived = {};
  @override
  void didUpdateWidget(covariant _MemberList old) {
    super.didUpdateWidget(old);
    if (old.room.roomId != widget.room.roomId) {
      arrived = {};
    } else if (widget.room.revision > old.room.revision) {
      final ids = old.room.members.map((m) => m.playerId).toSet();
      arrived = widget.room.members
          .map((m) => m.playerId)
          .where((id) => !ids.contains(id))
          .toSet();
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : PartyTokens.motion,
    alignment: Alignment.topCenter,
    child: Column(
      children: [
        for (final member in widget.room.members)
          PartyEntrance(
            key: ValueKey(
              '${widget.room.roomId}:${member.playerId}:${member.joinedAt}',
            ),
            animate: arrived.contains(member.playerId),
            child: _MemberCard(
              member: member,
              online: widget.online.contains(member.playerId),
            ),
          ),
      ],
    ),
  );
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({super.key, required this.member, required this.online});
  final RoomMember member;
  final bool online;
  @override
  Widget build(BuildContext context) => Card(
    key: Key('room-member-${member.playerId}'),
    child: Column(
      children: [
        ListTile(
          leading: AvatarBadge(
            emoji:
                member.cosmetics.avatar ??
                AvatarCatalog.byId(member.avatarId).emoji,
            frame: member.cosmetics.frame,
            size: 44,
          ),
          title: Text(
            member.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            [
              if (member.cosmetics.title(
                    Localizations.localeOf(context).languageCode,
                  )
                  case final title?)
                title,
              online ? context.l10n.onlineLower : context.l10n.disconnected,
            ].join(' • '),
          ),
          trailing: null,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : PartyTokens.motion,
              child: member.isHost
                  ? Chip(
                      avatar: const Icon(Icons.star_rounded, size: 17),
                      label: Text(context.l10n.host),
                    )
                  : Chip(
                      avatar: Icon(
                        member.isReady ? Icons.check_circle : Icons.schedule,
                        size: 17,
                      ),
                      label: Text(
                        member.isReady
                            ? context.l10n.ready
                            : context.l10n.notReady,
                      ),
                    ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _SettingsCard extends ConsumerWidget {
  const _SettingsCard({
    required this.room,
    required this.draft,
    required this.isHost,
    required this.busy,
    required this.onChanged,
    required this.onSave,
  });
  final RoomSnapshot room;
  final LobbySettings draft;
  final bool isHost, busy;
  final ValueChanged<LobbySettings> onChanged;
  final VoidCallback onSave;

  LobbySettings _copy({
    int? impostors,
    String? category,
    bool categorySet = false,
    int? clue,
    int? discussion,
    int? difficulty,
    bool difficultySet = false,
  }) => LobbySettings(
    impostorCount: impostors ?? draft.impostorCount,
    categoryKey: categorySet ? category : draft.categoryKey,
    wordDifficulty: difficultySet ? difficulty : draft.wordDifficulty,
    clueSeconds: clue ?? draft.clueSeconds,
    discussionSeconds: discussion ?? draft.discussionSeconds,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(roomCategoriesProvider);
    final values = categories.asData?.value ?? const <GameCategory>[];
    final byKey = {for (final category in values) category.key: category};
    final keys = <String>{
      'random',
      ...byKey.keys,
      if (draft.categoryKey != null) draft.categoryKey!,
    };
    String categoryLabel(String key) {
      if (key == 'random') return context.l10n.randomCategory;
      final category = byKey[key];
      if (category == null) return key;
      return Localizations.localeOf(context).languageCode == 'vi'
          ? category.nameVi
          : category.nameEn;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.lobbySettings,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Text(context.l10n.impostorCount),
            Wrap(
              spacing: 8,
              children: [1, if (room.maxPlayers >= 7) 2]
                  .map(
                    (v) => ChoiceChip(
                      label: Text('$v'),
                      selected: draft.impostorCount == v,
                      onSelected: isHost && !busy
                          ? (_) => onChanged(_copy(impostors: v))
                          : null,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            Text(context.l10n.category),
            if (categories.isLoading) const LinearProgressIndicator(),
            if (categories.hasError) ...[
              Text(context.l10n.contentLoadFailed),
              TextButton(
                onPressed: () => ref.invalidate(roomCategoriesProvider),
                child: Text(context.l10n.retryContent),
              ),
            ],
            SizedBox(
              key: const Key('category-selector'),
              child: DropdownButtonFormField<String>(
                key: ValueKey('category-${draft.categoryKey}'),
                initialValue: draft.categoryKey ?? 'random',
                isExpanded: true,
                items: keys
                    .map(
                      (key) => DropdownMenuItem(
                        value: key,
                        child: Text(categoryLabel(key)),
                      ),
                    )
                    .toList(),
                onChanged:
                    isHost &&
                        !busy &&
                        !categories.isLoading &&
                        !categories.hasError
                    ? (value) => onChanged(
                        _copy(
                          category: value == 'random' ? null : value,
                          categorySet: true,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(context.l10n.wordDifficulty),
            SizedBox(
              key: const Key('difficulty-selector'),
              child: DropdownButtonFormField<int>(
                key: ValueKey('difficulty-${draft.wordDifficulty}'),
                initialValue: draft.wordDifficulty ?? 0,
                items: [
                  DropdownMenuItem(
                    value: 0,
                    child: Text(context.l10n.randomDifficulty),
                  ),
                  DropdownMenuItem(
                    value: 1,
                    child: Text(context.l10n.difficultyEasy),
                  ),
                  DropdownMenuItem(
                    value: 2,
                    child: Text(context.l10n.difficultyMedium),
                  ),
                  DropdownMenuItem(
                    value: 3,
                    child: Text(context.l10n.difficultyHard),
                  ),
                ],
                onChanged: isHost && !busy
                    ? (value) => onChanged(
                        _copy(
                          difficulty: value == 0 ? null : value,
                          difficultySet: true,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(context.l10n.clueTime),
            Wrap(
              spacing: 6,
              children: [15, 30, 45, 60]
                  .map(
                    (v) => ChoiceChip(
                      label: Text('${v}s'),
                      selected: draft.clueSeconds == v,
                      onSelected: isHost && !busy
                          ? (_) => onChanged(_copy(clue: v))
                          : null,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            Text(context.l10n.discussionTime),
            Wrap(
              spacing: 6,
              children: [60, 90, 120]
                  .map(
                    (v) => ChoiceChip(
                      label: Text('${v}s'),
                      selected: draft.discussionSeconds == v,
                      onSelected: isHost && !busy
                          ? (_) => onChanged(_copy(discussion: v))
                          : null,
                    ),
                  )
                  .toList(),
            ),
            if (isHost) ...[
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('save-settings-button'),
                onPressed: !busy && draft != room.settings ? onSave : null,
                child: Text(context.l10n.saveSettings),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
