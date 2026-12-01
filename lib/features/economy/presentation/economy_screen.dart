import '../../../core/presentation/presentation_feedback.dart';
import '../../../core/presentation/party_components.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/localization_extension.dart';
import '../../../core/router/route_names.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../profile/presentation/avatar_badge.dart';
import '../application/economy_controller.dart';
import '../domain/economy.dart';

enum EconomyPage { shop, inventory, history }

class EconomyScreen extends ConsumerStatefulWidget {
  const EconomyScreen({super.key, required this.page});
  final EconomyPage page;
  @override
  ConsumerState<EconomyScreen> createState() => _EconomyScreenState();
}

class _EconomyScreenState extends ConsumerState<EconomyScreen> {
  CosmeticKind _kind = CosmeticKind.avatar;
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) _reload();
    });
  }

  @override
  void didUpdateWidget(covariant EconomyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page)
      Future.microtask(() {
        if (mounted) _reload();
      });
  }

  Future<void> _reload() async {
    final controller = ref.read(economyControllerProvider.notifier);
    await controller.refresh();
    if (mounted && widget.page == EconomyPage.history)
      await controller.loadHistory(reset: true);
  }

  String _kindName(CosmeticKind kind) => switch (kind) {
    CosmeticKind.avatar => context.l10n.cosmeticAvatar,
    CosmeticKind.frame => context.l10n.cosmeticFrame,
    CosmeticKind.title => context.l10n.cosmeticTitle,
  };
  String _error(EconomyFailure error) => switch (error) {
    EconomyFailure.insufficientCoins => context.l10n.economyInsufficient,
    EconomyFailure.notOwned => context.l10n.economyNotOwned,
    EconomyFailure.unavailable ||
    EconomyFailure.invalidItem => context.l10n.economyUnavailable,
    EconomyFailure.priceChanged => context.l10n.economyPriceChanged,
    EconomyFailure.requestConflict => context.l10n.economyConflict,
    EconomyFailure.network => context.l10n.errorNetworkUnavailable,
    EconomyFailure.unknown => context.l10n.economyFailed,
  };
  String _reason(String reason) => switch (reason) {
    'opening' => context.l10n.coinOpening,
    'match' => context.l10n.coinMatch,
    'rewarded_ad' => context.l10n.coinAd,
    'purchase' => context.l10n.coinPurchase,
    _ => context.l10n.coinAdjustment,
  };
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(economyControllerProvider);
    final session = ref.watch(appSessionControllerProvider);
    if (session is! AppSessionReady) return const SizedBox.shrink();
    final language = Localizations.localeOf(context).languageCode;
    final controller = ref.read(economyControllerProvider.notifier);
    final title = switch (widget.page) {
      EconomyPage.shop => context.l10n.shop,
      EconomyPage.inventory => context.l10n.inventory,
      EconomyPage.history => context.l10n.coinHistory,
    };
    final locked = state.loading || state.busy;
    final items =
        state.data?.items
            .where(
              (i) =>
                  i.kind == _kind &&
                  (widget.page == EconomyPage.inventory ? i.owned : i.active),
            )
            .toList() ??
        [];
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          tooltip: context.l10n.profile,
          onPressed: () => context.go(RoutePaths.profile),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: PartyTokens.pagePadding(context),
          children: [
            Text(
              context.l10n.coinBalance(session.profile.coins),
              key: const Key('economy-balance'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => context.go(RoutePaths.shop),
                  child: Text(context.l10n.shop),
                ),
                TextButton(
                  onPressed: () => context.go(RoutePaths.inventory),
                  child: Text(context.l10n.inventory),
                ),
                TextButton(
                  onPressed: () => context.go(RoutePaths.coinHistory),
                  child: Text(context.l10n.coinHistory),
                ),
              ],
            ),
            if (locked) const LinearProgressIndicator(),
            if (state.error case final error?) ...[
              Text(_error(error), key: const Key('economy-error')),
              TextButton(
                onPressed: locked ? null : _reload,
                child: Text(context.l10n.retry),
              ),
              if (error == EconomyFailure.insufficientCoins)
                TextButton(
                  onPressed: () => context.go(RoutePaths.profile),
                  child: Text(context.l10n.economyEarnCoins),
                ),
            ],
            if (widget.page == EconomyPage.history) ...[
              if (state.historyLoading) const LinearProgressIndicator(),
              if (state.historyError)
                TextButton(
                  onPressed: () =>
                      controller.loadHistory(reset: state.history.isEmpty),
                  child: Text(context.l10n.retry),
                ),
              if (!state.historyLoading &&
                  !state.historyError &&
                  state.history.isEmpty)
                Text(context.l10n.coinHistoryEmpty),
              for (final entry in state.history)
                ListTile(
                  key: ValueKey('coin-${entry.id}'),
                  title: Text(_reason(entry.reason)),
                  subtitle: Text(
                    '${MaterialLocalizations.of(context).formatCompactDate(entry.createdAt.toLocal())} • ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(entry.createdAt.toLocal()))}\n${context.l10n.coinBalance(entry.balanceAfter)}',
                  ),
                  trailing: Text(
                    '${entry.amount >= 0 ? '+' : ''}${entry.amount} 🪙',
                  ),
                ),
              if (state.nextId != null)
                TextButton(
                  onPressed: state.historyLoading
                      ? null
                      : () => controller.loadHistory(),
                  child: Text(context.l10n.loadMore),
                ),
            ] else ...[
              Wrap(
                spacing: 8,
                children: [
                  for (final kind in CosmeticKind.values)
                    ChoiceChip(
                      label: Text(_kindName(kind)),
                      selected: _kind == kind,
                      onSelected: locked
                          ? null
                          : (_) => setState(() => _kind = kind),
                    ),
                ],
              ),
              if (widget.page == EconomyPage.inventory)
                TextButton(
                  key: const Key('restore-cosmetic-default'),
                  onPressed: locked
                      ? null
                      : () => controller.equip(_kind, null),
                  child: Text(context.l10n.cosmeticDefault),
                ),
              if (!state.loading && state.data != null && items.isEmpty)
                Text(context.l10n.inventoryEmpty),
              for (final item in items)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            CosmeticPreview(item: item),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name(language),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  Text(item.description(language)),
                                  Text(
                                    item.price == 0
                                        ? context.l10n.cosmeticFree
                                        : context.l10n.coinBalance(item.price),
                                  ),
                                  if (widget.page == EconomyPage.shop &&
                                      items.indexOf(item) <
                                          (state.data?.featuredCount ?? 0))
                                    Text(context.l10n.economyFeatured),
                                  if (item.equipped)
                                    Text(context.l10n.cosmeticEquipped)
                                  else if (item.owned)
                                    Text(context.l10n.alreadyOwned),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (item.owned)
                          TextButton(
                            key: ValueKey('equip-${item.id}'),
                            onPressed: locked || item.equipped
                                ? null
                                : () => controller.equip(item.kind, item.id),
                            child: Text(context.l10n.cosmeticEquip),
                          )
                        else
                          FilledButton(
                            key: ValueKey('buy-${item.id}'),
                            onPressed: locked || !item.active
                                ? null
                                : () => _buy(item),
                            child: Text(context.l10n.buy),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _buy(CosmeticItem item) async {
    final before = ref.read(appSessionControllerProvider);
    final generation = ref
        .read(appSessionControllerProvider.notifier)
        .contextGeneration;
    if (before is! AppSessionReady) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.cosmeticPurchaseTitle),
        content: Text(
          context.l10n.cosmeticPurchaseConfirm(
            item.name(Localizations.localeOf(context).languageCode),
            item.price,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm-cosmetic-purchase'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.buy),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final current = ref.read(appSessionControllerProvider);
    if (current is! AppSessionReady ||
        current.profile.id != before.profile.id ||
        generation !=
            ref.read(appSessionControllerProvider.notifier).contextGeneration)
      return;
    final success = await ref
        .read(economyControllerProvider.notifier)
        .purchase(item.id, item.price);
    if (success && mounted) {
      ref
          .read(presentationFeedbackProvider)
          .emit(
            PresentationCue.purchase,
            event: 'purchase:${before.profile.id}:${item.id}',
          );
    }
    if (success && mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.cosmeticPurchased)));
  }
}

class CosmeticPreview extends StatelessWidget {
  const CosmeticPreview({super.key, required this.item});
  final CosmeticItem item;
  @override
  Widget build(BuildContext context) => switch (item.kind) {
    CosmeticKind.avatar => AvatarBadge(emoji: item.asset),
    CosmeticKind.frame => AvatarBadge(emoji: '🙂', frame: item.asset),
    CosmeticKind.title => const SizedBox(
      width: 56,
      height: 56,
      child: Icon(Icons.badge_outlined, size: 36),
    ),
  };
}
