import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/recovery/session_operation_scope.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../domain/economy.dart';
import '../domain/economy_repository.dart';

class EconomyState {
  const EconomyState({
    this.data,
    this.loading = false,
    this.busy = false,
    this.error,
    this.history = const [],
    this.historyLoading = false,
    this.historyError = false,
    this.nextId,
  });
  final EconomySnapshot? data;
  final bool loading, busy, historyLoading, historyError;
  final EconomyFailure? error;
  final List<CoinTransaction> history;
  final int? nextId;
  EconomyState copy({
    EconomySnapshot? data,
    bool? loading,
    bool? busy,
    EconomyFailure? error,
    bool clearError = false,
    List<CoinTransaction>? history,
    bool? historyLoading,
    bool? historyError,
    int? nextId,
    bool clearCursor = false,
  }) => EconomyState(
    data: data ?? this.data,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    error: clearError ? null : error ?? this.error,
    history: history ?? this.history,
    historyLoading: historyLoading ?? this.historyLoading,
    historyError: historyError ?? this.historyError,
    nextId: clearCursor ? null : nextId ?? this.nextId,
  );
}

class EconomyController extends Notifier<EconomyState> {
  final _requests = <String, String>{};
  int _generation = 0;
  int _historyRequest = 0;
  @override
  EconomyState build() {
    ref.watch(
      appSessionControllerProvider.select(
        (s) => s is AppSessionReady ? s.profile.id : null,
      ),
    );
    _generation++;
    _requests.clear();
    return const EconomyState();
  }

  bool Function() _valid() {
    final generation = _generation;
    final valid = captureSessionScope(ref);
    return () {
      if (valid() && generation == _generation) return true;
      if (ref.mounted && generation == _generation) {
        _generation++;
        _requests.clear();
        state = const EconomyState();
      }
      return false;
    };
  }

  Future<void> refresh() async {
    if (state.loading || state.busy) return;
    final valid = _valid();
    state = state.copy(loading: true, clearError: true);
    try {
      final repo = ref.read(economyRepositoryProvider);
      if (repo == null)
        throw const EconomyException(EconomyFailure.unavailable);
      final data = await repo.load();
      if (!valid()) return;
      _apply(data);
      state = state.copy(loading: false);
    } catch (e) {
      if (valid()) state = state.copy(loading: false, error: _failure(e));
    }
  }

  void _apply(EconomySnapshot data) {
    final session = ref.read(appSessionControllerProvider);
    if (session is! AppSessionReady || data.profile.id != session.profile.id) {
      throw const EconomyException(EconomyFailure.unknown);
    }
    ref.read(appSessionControllerProvider.notifier).setProfile(data.profile);
    state = state.copy(data: data, clearError: true);
  }

  Future<bool> purchase(String itemId, int expectedPrice) => _mutate(
    (repo) => repo.purchase(
      itemId,
      _requests.putIfAbsent(itemId, () => const Uuid().v4()),
      expectedPrice,
    ),
    purchasedItem: itemId,
  );
  Future<bool> equip(CosmeticKind slot, String? itemId) =>
      _mutate((repo) => repo.equip(slot, itemId));
  Future<bool> _mutate(
    Future<EconomySnapshot> Function(EconomyRepository) operation, {
    String? purchasedItem,
  }) async {
    if (state.busy || state.loading) return false;
    final valid = _valid();
    state = state.copy(busy: true, clearError: true);
    try {
      final repo = ref.read(economyRepositoryProvider);
      if (repo == null)
        throw const EconomyException(EconomyFailure.unavailable);
      final data = await operation(repo);
      if (!valid()) return false;
      _apply(data);
      if (purchasedItem != null) _requests.remove(purchasedItem);
      state = state.copy(busy: false);
      // History must be fetched again after a debit; never append a guessed row.
      await loadHistory(reset: true);
      return valid();
    } catch (e) {
      if (valid() && _failure(e) == EconomyFailure.priceChanged) {
        if (purchasedItem != null) _requests.remove(purchasedItem);
        try {
          final data = await ref.read(economyRepositoryProvider)!.load();
          if (!valid()) return false;
          _apply(data);
        } catch (_) {
          /* Keep old catalog with explicit price-change error; no retry purchase. */
        }
      }
      if (valid()) state = state.copy(busy: false, error: _failure(e));
      return false;
    }
  }

  Future<void> loadHistory({bool reset = false}) async {
    if (state.historyLoading && !reset) return;
    if (!reset && state.history.isNotEmpty && state.nextId == null) return;
    final valid = _valid();
    final request = ++_historyRequest;
    state = state.copy(historyLoading: true, historyError: false);
    try {
      final repo = ref.read(economyRepositoryProvider);
      if (repo == null)
        throw const EconomyException(EconomyFailure.unavailable);
      final page = await repo.history(beforeId: reset ? null : state.nextId);
      if (!valid() || request != _historyRequest) return;
      state = state.copy(
        history: reset ? page.items : [...state.history, ...page.items],
        nextId: page.nextId,
        clearCursor: page.nextId == null,
        historyLoading: false,
      );
    } catch (_) {
      if (valid() && request == _historyRequest)
        state = state.copy(historyLoading: false, historyError: true);
    }
  }

  EconomyFailure _failure(Object error) =>
      error is EconomyException ? error.failure : EconomyFailure.unknown;
}

final economyControllerProvider =
    NotifierProvider.autoDispose<EconomyController, EconomyState>(
      EconomyController.new,
    );
