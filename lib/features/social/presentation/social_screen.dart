import '../../../core/presentation/party_components.dart';
import '../../live_ops/presentation/report_dialog.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/localization_extension.dart';
import '../../../core/router/route_names.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../economy/domain/equipped_cosmetics.dart';
import '../../profile/domain/avatar_catalog.dart';
import '../../profile/presentation/avatar_badge.dart';
import '../../room/domain/room_invitation.dart';
import '../application/social_controller.dart';
import '../domain/social_repository.dart';

Future<void> openSocialDialog(BuildContext context, {String? invitingRoomId}) =>
    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (_) => Dialog.fullscreen(
        child: SocialScreen(embedded: true, invitingRoomId: invitingRoomId),
      ),
    );

class SocialEntry extends ConsumerWidget {
  const SocialEntry({super.key, this.compact = false, this.embedded = false});
  final bool compact, embedded;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(
      socialControllerProvider.select((s) => s.summary['unread'] as int? ?? 0),
    );
    void open() {
      if (embedded) {
        openSocialDialog(context);
      } else {
        context.go(RoutePaths.social);
      }
    }

    final icon = Badge(
      label: Text('$unread'),
      isLabelVisible: unread > 0,
      child: const Icon(Icons.people_outline),
    );
    return compact
        ? IconButton(
            onPressed: open,
            tooltip: context.l10n.socialTitle,
            icon: icon,
          )
        : TextButton.icon(
            onPressed: open,
            icon: icon,
            label: Text(context.l10n.socialTitle),
          );
  }
}

class SocialScreen extends ConsumerStatefulWidget {
  const SocialScreen({
    super.key,
    this.initialPage = 'friends',
    this.embedded = false,
    this.invitingRoomId,
  });
  final String initialPage;
  final bool embedded;
  final String? invitingRoomId;
  @override
  ConsumerState<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends ConsumerState<SocialScreen> {
  final _code = TextEditingController();
  bool _closing = false;
  Timer? _expiryTimer;
  static const _pages = [
    'friends',
    'discover',
    'incoming',
    'outgoing',
    'invitations',
    'notifications',
    'leaderboard',
    'achievements',
    'privacy',
    'blocked',
    'reports',
    'my_reports',
  ];
  SocialController get _controller =>
      ref.read(socialControllerProvider.notifier);
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        _controller.selectPage(
          widget.invitingRoomId != null
              ? 'invite_friends'
              : _pages.contains(widget.initialPage)
              ? widget.initialPage
              : 'friends',
        );
      }
    });
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _code.dispose();
    super.dispose();
  }

  String _label(String key) => key == 'report'
      ? context.l10n.reportPlayer
      : context.l10n.socialAction(key);
  String _section(String key) => key == 'reports'
      ? context.l10n.reportPlayers
      : key == 'my_reports'
      ? context.l10n.myReports
      : context.l10n.socialSection(key);
  String _date(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    return date == null
        ? ''
        : '${MaterialLocalizations.of(context).formatCompactDate(date)} ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  void _close() {
    if (widget.embedded) {
      final route = ModalRoute.of(context);
      if (route != null && route.isActive)
        Navigator.of(context).removeRoute(route);
    } else {
      context.go(RoutePaths.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appSessionControllerProvider, (before, after) {
      if (!widget.embedded) return;
      final changed =
          after is! AppSessionReady ||
          after.game != null ||
          (before is AppSessionReady &&
              (before.profile.id != after.profile.id ||
                  before.room?.roomId != after.room?.roomId));
      if (changed && !_closing) {
        _closing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _close();
        });
      }
    });
    final session = ref.watch(appSessionControllerProvider);
    if (session is! AppSessionReady) return const SizedBox.shrink();
    final state = ref.watch(socialControllerProvider);
    _expiryTimer?.cancel();
    if (state.page == 'invitations') {
      final now = DateTime.now().toUtc();
      final dates =
          state.rows
              .where((r) => r['status'] == 'pending')
              .map((r) => DateTime.tryParse(r['expires_at']?.toString() ?? ''))
              .whereType<DateTime>()
              .where((d) => d.isAfter(now))
              .toList()
            ..sort();
      if (dates.isNotEmpty) {
        _expiryTimer = Timer(
          dates.first.difference(now) + const Duration(milliseconds: 1),
          () {
            if (mounted) setState(() {});
          },
        );
      }
    }
    final l = context.l10n;
    final locked = state.busy;
    final self = state.summary['self'] as Map?;
    final code = self?['code'] as String?;
    final limits = state.summary['limits'] as Map? ?? {};
    final privacy = state.summary['privacy'] as Map? ?? {};
    final inviteMode = widget.invitingRoomId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(inviteMode ? l.socialInviteFriend : l.socialTitle),
        leading: IconButton(
          onPressed: _close,
          tooltip: l.cancel,
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          IconButton(
            onPressed: locked ? null : _controller.refresh,
            tooltip: l.retry,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _controller.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: PartyTokens.pagePadding(context),
          children: [
            if (code != null && !inviteMode) ...[
              SelectableText(
                '${l.socialCode}: $code',
                key: const Key('social-own-code'),
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => _share(code, false),
                    icon: const Icon(Icons.copy),
                    label: Text(l.socialCopy),
                  ),
                  TextButton.icon(
                    onPressed: () => _share(code, true),
                    icon: const Icon(Icons.share),
                    label: Text(l.socialShare),
                  ),
                ],
              ),
            ],
            if (inviteMode)
              Text(l.socialInviteHint)
            else
              Wrap(
                spacing: 8,
                children: [
                  for (final page in _pages)
                    ChoiceChip(
                      label: Text(_section(page)),
                      selected: state.page == page,
                      onSelected: locked
                          ? null
                          : (_) => _controller.selectPage(page),
                    ),
                ],
              ),
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.error != null) ...[
              Text(l.socialError(state.error!), key: const Key('social-error')),
              TextButton(
                onPressed: locked ? null : _controller.refresh,
                child: Text(l.retry),
              ),
            ],
            if (state.page == 'discover') ...[
              TextField(
                controller: _code,
                maxLength: 8,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                ],
                decoration: InputDecoration(
                  labelText: l.socialCode,
                  hintText: l.socialCodeHint,
                ),
                onChanged: (_) => setState(() {}),
              ),
              FilledButton(
                onPressed: locked || _code.text.trim().length != 8
                    ? null
                    : () => _controller.find(_code.text),
                child: Text(l.socialSection('discover')),
              ),
            ],
            if (state.page == 'privacy') ...[
              Text(l.socialPrivacyHint),
              for (final key in [
                'allow_requests',
                'allow_invites',
                'global_board',
                'friends_board',
              ])
                SwitchListTile(
                  title: Text(_label(key)),
                  value: privacy[key] == true,
                  onChanged: locked || state.summary.isEmpty
                      ? null
                      : (v) => _privacy(privacy, key, v),
                ),
              TextButton(
                onPressed: locked
                    ? null
                    : () => _controller.selectPage('blocked'),
                child: Text(l.socialSection('blocked')),
              ),
            ],
            if (state.page == 'leaderboard') ...[
              Wrap(
                spacing: 8,
                children: [
                  for (final scope in ['global', 'friends'])
                    ChoiceChip(
                      label: Text(l.socialSection(scope)),
                      selected: state.scope == scope,
                      onSelected: locked
                          ? null
                          : (_) => _controller.selectPage(
                              'leaderboard',
                              scope: scope,
                            ),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final metric in ['xp', 'wins', 'rate'])
                    ChoiceChip(
                      label: Text(l.socialSection(metric)),
                      selected: state.metric == metric,
                      onSelected: locked
                          ? null
                          : (_) => _controller.selectPage(
                              'leaderboard',
                              metric: metric,
                            ),
                    ),
                ],
              ),
              if (state.metric == 'rate' && limits['win_rate_min_games'] is int)
                Text(l.socialMinimumGames(limits['win_rate_min_games'] as int)),
              if (state.ownRank != null)
                Text(
                  l.socialOwnRank(state.ownRank!),
                  key: const Key('social-own-rank'),
                ),
            ],
            if (state.page == 'notifications')
              TextButton(
                onPressed: locked
                    ? null
                    : () => _controller.action('read_social_notifications', {}),
                child: Text(l.socialReadAll),
              ),
            if (!state.loading &&
                state.error == null &&
                state.rows.isEmpty &&
                state.page != 'privacy')
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(l.socialEmpty, key: const Key('social-empty')),
              ),
            for (final row in state.rows)
              if (state.page == 'achievements')
                _achievement(row)
              else if (state.page == 'my_reports')
                ListTile(
                  title: Text(l.reportCategory(row['category'] as String)),
                  subtitle: Text(
                    '${l.reportStatus(row['status'] as String)} • ${_date(row['created_at'])}',
                  ),
                )
              else if (state.page == 'notifications')
                _notification(row, locked)
              else
                _player(row, state, locked, inviteMode),
            if (state.next != null)
              TextButton(
                onPressed: locked || state.loading
                    ? null
                    : () => _controller.load(more: true),
                child: Text(l.loadMore),
              ),
          ],
        ),
      ),
    );
  }

  Widget _player(
    SocialJson row,
    SocialState state,
    bool locked,
    bool inviteMode,
  ) {
    final player = Map<String, dynamic>.from((row['player'] ?? row) as Map);
    final cosmetics = EquippedCosmetics.fromJson(player['cosmetics']);
    final avatar = player['avatar_id'] as String?;
    final emoji =
        cosmetics.avatar ??
        (AvatarCatalog.ids.contains(avatar)
            ? AvatarCatalog.byId(avatar!).emoji
            : '🙂');
    final title = Localizations.localeOf(context).languageCode == 'vi'
        ? cosmetics.titleVi
        : cosmetics.titleEn;
    final code = player['code'] as String;
    final expires = DateTime.tryParse(row['expires_at']?.toString() ?? '');
    final status =
        row['status'] == 'pending' &&
            expires != null &&
            !expires.isAfter(DateTime.now().toUtc())
        ? 'expired'
        : row['status'];
    final actions = inviteMode
        ? ['invite']
        : switch (state.page) {
            'friends' => ['remove', 'block', 'report'],
            'incoming' => ['accept', 'decline', 'block', 'report'],
            'outgoing' => ['cancel', 'block', 'report'],
            'blocked' => ['unblock', 'report'],
            'reports' => ['report'],
            'discover' => ['request', 'block'],
            'invitations' when status == 'pending' =>
              row['incoming'] == true ? ['accept', 'decline'] : ['cancel'],
            _ => <String>[],
          };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AvatarBadge(emoji: emoji, frame: cosmetics.frame),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(player['username'] as String? ?? ''),
                      Text(
                        '$code • ${context.l10n.playerLevel(player['level'] as int? ?? 1)}',
                      ),
                      if (title != null) Text(title),
                      if (state.page == 'leaderboard')
                        Text(
                          '#${row['rank']} • ${state.metric == 'rate' ? '${((row['value'] as num) * 100).toStringAsFixed(2)}%' : row['value']}',
                        ),
                      if (state.page == 'invitations')
                        Text(
                          '${_label(status as String)} • ${_date(row['expires_at'])}',
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final action in actions)
                  TextButton(
                    onPressed: locked ? null : () => _act(action, code, row),
                    child: Text(_label(action)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _achievement(SocialJson row) {
    final language = Localizations.localeOf(context).languageCode == 'vi'
        ? 'vi'
        : 'en';
    final unlocked = row['unlocked_at'] != null;
    final threshold = (row['threshold'] as num).toDouble();
    final progress = (row['progress'] as num? ?? 0).toDouble();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                unlocked
                    ? switch (row['icon_ref']) {
                        'sports_esports' => Icons.sports_esports,
                        'search' => Icons.search,
                        'masks' => Icons.masks,
                        'visibility' => Icons.visibility,
                        'military_tech' => Icons.military_tech,
                        'star' => Icons.star,
                        'workspace_premium' => Icons.workspace_premium,
                        'collections' => Icons.collections,
                        'group' => Icons.group,
                        _ => Icons.emoji_events,
                      }
                    : Icons.lock_outline,
              ),
              title: Text(row['name_$language'] as String),
              subtitle: Text(row['description_$language'] as String),
            ),
            LinearProgressIndicator(
              value: unlocked ? 1 : (progress / threshold).clamp(0.0, 1.0),
            ),
            Text(
              '${progress.toInt()} / ${threshold.toInt()} • ${unlocked ? context.l10n.socialUnlocked : context.l10n.socialLocked}',
            ),
            if (unlocked) Text(_date(row['unlocked_at'])),
          ],
        ),
      ),
    );
  }

  Widget _notification(SocialJson row, bool locked) {
    final kind = row['kind'] as String;
    return Card(
      child: ListTile(
        leading: Icon(
          row['read'] == true
              ? Icons.notifications_none
              : Icons.notifications_active,
        ),
        title: Text(_label(kind)),
        subtitle: Text(
          '${(row['player'] as Map?)?['username'] ?? ''} ${_date(row['created_at'])}',
        ),
        onTap: locked
            ? null
            : () async {
                final ok = await _controller.action(
                  'read_social_notifications',
                  {'p_id': row['id']},
                );
                if (!mounted || !ok) return;
                await _controller.selectPage(switch (kind) {
                  'friend_request' => 'incoming',
                  'friend_accepted' => 'friends',
                  'room_invite' => 'invitations',
                  _ => 'achievements',
                });
              },
      ),
    );
  }

  Future<void> _privacy(Map privacy, String key, bool value) async {
    final updated = {...privacy, key: value};
    await _controller.action('update_social_privacy', {
      'p_requests': updated['allow_requests'] == true,
      'p_invites': updated['allow_invites'] == true,
      'p_global': updated['global_board'] == true,
      'p_friends': updated['friends_board'] == true,
    });
  }

  Future<void> _act(String action, String code, SocialJson row) async {
    if (action == 'report') {
      await showDialog<void>(
        context: context,
        builder: (_) => ReportDialog(code: code),
      );
      return;
    }
    final before = ref.read(appSessionControllerProvider);
    final generation = ref
        .read(appSessionControllerProvider.notifier)
        .contextGeneration;
    final page = ref.read(socialControllerProvider).page;
    if (action == 'remove' || action == 'block') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(context.l10n.socialConfirm(_label(action))),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(_label(action)),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    final current = ref.read(appSessionControllerProvider);
    if (current is! AppSessionReady ||
        before is! AppSessionReady ||
        current.profile.id != before.profile.id ||
        generation !=
            ref.read(appSessionControllerProvider.notifier).contextGeneration)
      return;
    final method = action == 'invite'
        ? 'send_room_invitation'
        : page == 'invitations'
        ? 'room_invitation_action'
        : 'social_relationship_action';
    final args = action == 'invite'
        ? <String, Object?>{'p_room_id': widget.invitingRoomId, 'p_code': code}
        : page == 'invitations'
        ? <String, Object?>{'p_id': row['id'], 'p_action': action}
        : <String, Object?>{'p_action': action, 'p_code': code};
    final ok = await _controller.action(method, args);
    if (ok && mounted && (action == 'invite' || action == 'request'))
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.socialSent)));
  }

  Future<void> _share(String code, bool share) async {
    try {
      if (share) {
        await NativeRoomInvitationService.channel.invokeMethod<void>('share', {
          'text': context.l10n.socialShareText(code),
        });
      } else {
        await Clipboard.setData(ClipboardData(text: code));
      }
      if (mounted && !share)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.socialCopied)));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.socialError('social_failed'))),
        );
    }
  }
}
