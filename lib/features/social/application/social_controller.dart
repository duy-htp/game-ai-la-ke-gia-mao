import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/recovery/session_operation_scope.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../room/domain/room_snapshot.dart';
import '../domain/social_repository.dart';

class SocialState {
  const SocialState({
    this.summary = const {},
    this.rows = const [],
    this.page = 'friends',
    this.scope = 'global',
    this.metric = 'xp',
    this.loading = false,
    this.busy = false,
    this.error,
    this.next,
    this.ownRank,
  });
  final SocialJson summary;
  final List<SocialJson> rows;
  final String page, scope, metric;
  final bool loading, busy;
  final String? error;
  final int? next, ownRank;
  SocialState copy({
    SocialJson? summary,
    List<SocialJson>? rows,
    String? page,
    String? scope,
    String? metric,
    bool? loading,
    bool? busy,
    String? error,
    bool clearError = false,
    int? next,
    bool clearNext = false,
    int? ownRank,
    bool clearRank = false,
  }) => SocialState(
    summary: summary ?? this.summary,
    rows: rows ?? this.rows,
    page: page ?? this.page,
    scope: scope ?? this.scope,
    metric: metric ?? this.metric,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    error: clearError ? null : error ?? this.error,
    next: clearNext ? null : next ?? this.next,
    ownRank: clearRank ? null : ownRank ?? this.ownRank,
  );
}

class SocialController extends Notifier<SocialState> {
  int _epoch = 0, _pageRequest = 0;
  bool _refreshing = false, _again = false, _pageOpened = false;
  @override
  SocialState build() {
    final uid = ref.watch(
      appSessionControllerProvider.select(
        (s) => s is AppSessionReady ? s.profile.id : null,
      ),
    );
    final epoch = ++_epoch;
    _pageRequest++;
    _refreshing = false;
    _again = false;
    _pageOpened = false;
    Timer? timer;
    StreamSubscription<void>? subscription;
    ref.onDispose(() {
      timer?.cancel();
      unawaited(subscription?.cancel());
    });
    void invalidate() {
      timer?.cancel();
      timer = Timer(const Duration(milliseconds: 300), () {
        if (ref.mounted && epoch == _epoch) unawaited(refresh());
      });
    }

    ref.listen(
      appSessionControllerProvider.select(
        (s) => s is AppSessionReady
            ? (
                s.profile.xp,
                s.profile.gamesPlayed,
                s.profile.gamesWon,
                s.profile.coins,
                s.profile.updatedAt,
              )
            : null,
      ),
      (_, next) {
        if (next != null) invalidate();
      },
    );
    if (uid != null)
      Future.microtask(() {
        if (!ref.mounted || epoch != _epoch) return;
        subscription = ref
            .read(socialRepositoryProvider)
            ?.changes()
            .listen((_) => invalidate(), onError: (_) {});
        unawaited(refreshSummary());
      });
    return const SocialState();
  }

  bool Function() _scope() {
    final epoch = _epoch;
    final valid = captureSessionScope(ref);
    return () => ref.mounted && epoch == _epoch && valid();
  }

  Future<SocialJson> _call(String method, [Map<String, Object?>? args]) async {
    final repo = ref.read(socialRepositoryProvider);
    if (repo == null) throw const SocialFailure('social_failed');
    return repo.call(method, args);
  }

  Future<void> refreshSummary() async {
    if (ref.read(socialRepositoryProvider) == null ||
        ref.read(appSessionControllerProvider) is! AppSessionReady)
      return;
    if (_refreshing) {
      _again = true;
      return;
    }
    _refreshing = true;
    final epoch = _epoch;
    try {
      do {
        _again = false;
        final valid = _scope();
        try {
          final result = await _call('get_social_state');
          if (!valid()) return;
          state = state.copy(summary: result, clearError: true);
        } catch (e) {
          if (valid()) state = state.copy(error: _error(e));
        }
      } while (_again && ref.mounted && epoch == _epoch);
    } finally {
      if (epoch == _epoch) _refreshing = false;
    }
  }

  Future<void> refresh() async {
    final valid = _scope();
    await refreshSummary();
    if (valid() && _pageOpened && !state.busy) await load();
  }

  Future<void> selectPage(String page, {String? scope, String? metric}) async {
    _pageOpened = true;
    _pageRequest++;
    state = state.copy(
      page: page,
      scope: scope,
      metric: metric,
      rows: [],
      clearNext: true,
      clearRank: true,
      clearError: true,
      loading: false,
    );
    await load();
  }

  Future<void> load({bool more = false}) async {
    if (more && (state.loading || state.next == null)) return;
    final valid = _scope();
    final request = ++_pageRequest;
    final page = state.page;
    if (page == 'privacy' || page == 'discover') {
      state = state.copy(rows: [], loading: false);
      return;
    }
    state = state.copy(loading: true, clearError: true);
    try {
      final result = await switch (page) {
        'reports' => _call('get_report_targets'),
        'my_reports' => _call('get_my_reports', {
          'p_before': more ? state.next : null,
        }),
        'achievements' => _call('get_my_achievements'),
        'leaderboard' => _call('get_social_leaderboard', {
          'p_scope': state.scope,
          'p_metric': state.metric,
          'p_offset': more ? state.next : 0,
        }),
        _ => _call('get_social_list', {
          'p_kind': page,
          'p_before': more ? state.next : null,
        }),
      };
      if (!valid() || request != _pageRequest) return;
      final rows = (result['items'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final next = (result['next_id'] ?? result['next_offset']) as int?;
      state = state.copy(
        rows: more ? [...state.rows, ...rows] : rows,
        loading: false,
        next: next,
        clearNext: next == null,
        ownRank: result['own_rank'] as int?,
        clearRank: result['own_rank'] == null,
      );
    } catch (e) {
      if (valid() && request == _pageRequest)
        state = state.copy(loading: false, error: _error(e));
    } finally {
      if (ref.mounted && request == _pageRequest && !valid())
        state = state.copy(loading: false);
    }
  }

  Future<void> find(String code) async {
    if (state.busy) return;
    final valid = _scope();
    final epoch = _epoch;
    final request = ++_pageRequest;
    state = state.copy(busy: true, rows: [], clearError: true);
    try {
      final data = await _call('find_player', {
        'p_code': code.trim().toUpperCase(),
      });
      if (valid() && request == _pageRequest)
        state = state.copy(
          rows: [
            {'player': data['player']},
          ],
        );
    } catch (e) {
      if (valid()) state = state.copy(error: _error(e));
    } finally {
      if (ref.mounted && epoch == _epoch) state = state.copy(busy: false);
    }
  }

  Future<bool> action(String method, Map<String, Object?> args) async {
    if (state.busy) return false;
    final valid = _scope();
    final epoch = _epoch;
    state = state.copy(busy: true, clearError: true);
    try {
      final result = await _call(method, args);
      if (!valid()) return false;
      if (result['room'] case final Map room) {
        ref
            .read(appSessionControllerProvider.notifier)
            .setRoom(RoomSnapshot.fromJson(Map<String, Object?>.from(room)));
      } else {
        await refreshSummary();
        if (!valid()) return false;
        if (_pageOpened) await load();
        if (!valid()) return false;
      }
      return true;
    } catch (e) {
      if (valid()) state = state.copy(error: _error(e));
      return false;
    } finally {
      if (ref.mounted && epoch == _epoch) state = state.copy(busy: false);
    }
  }

  String _error(Object error) =>
      error is SocialFailure ? error.code : 'social_failed';
}

final socialControllerProvider =
    NotifierProvider<SocialController, SocialState>(SocialController.new);
