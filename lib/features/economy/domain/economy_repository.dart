import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'economy.dart';

abstract interface class EconomyRepository {
  Future<EconomySnapshot> load();
  Future<EconomySnapshot> purchase(
    String itemId,
    String requestId,
    int expectedPrice,
  );
  Future<EconomySnapshot> equip(CosmeticKind slot, String? itemId);
  Future<CoinHistoryPage> history({int? beforeId});
}

final economyRepositoryProvider = Provider<EconomyRepository?>((ref) => null);
