import '../../profile/domain/player_profile.dart';

Map<String, Object?> jsonMap(Object? value) =>
    Map<String, Object?>.from(value! as Map);

enum CosmeticKind { avatar, frame, title }

class CosmeticItem {
  CosmeticItem.fromJson(Map<String, Object?> json)
    : id = json['id']! as String,
      kind = CosmeticKind.values.byName(json['kind']! as String),
      nameVi = json['name_vi']! as String,
      nameEn = json['name_en']! as String,
      descriptionVi = json['description_vi']! as String,
      descriptionEn = json['description_en']! as String,
      asset = json['asset_ref']! as String,
      rarity = json['rarity']! as String,
      price = json['price']! as int,
      active = json['is_active']! as bool,
      owned = json['owned']! as bool,
      equipped = json['equipped']! as bool;
  final String id, nameVi, nameEn, descriptionVi, descriptionEn, asset, rarity;
  final CosmeticKind kind;
  final int price;
  final bool active, owned, equipped;
  String name(String language) => language == 'vi' ? nameVi : nameEn;
  String description(String language) =>
      language == 'vi' ? descriptionVi : descriptionEn;
}

class EconomySnapshot {
  EconomySnapshot({
    required this.profile,
    required this.items,
    this.featuredCount = 0,
  });
  factory EconomySnapshot.fromJson(Map<String, Object?> json) =>
      EconomySnapshot(
        profile: PlayerProfile.fromJson(jsonMap(json['profile'])),
        featuredCount: json['featured_count'] as int? ?? 0,
        items: (json['items']! as List)
            .map((e) => CosmeticItem.fromJson(jsonMap(e)))
            .toList(growable: false),
      );
  final PlayerProfile profile;
  final int featuredCount;
  final List<CosmeticItem> items;
}

class CoinTransaction {
  CoinTransaction.fromJson(Map<String, Object?> json)
    : id = json['id']! as int,
      amount = json['amount']! as int,
      balanceAfter = json['balance_after']! as int,
      reason = json['reason']! as String,
      createdAt = DateTime.parse(json['created_at']! as String);
  final int id, amount, balanceAfter;
  final String reason;
  final DateTime createdAt;
}

class CoinHistoryPage {
  const CoinHistoryPage(this.items, this.nextId);
  factory CoinHistoryPage.fromJson(Map<String, Object?> json) =>
      CoinHistoryPage(
        (json['items']! as List)
            .map((e) => CoinTransaction.fromJson(jsonMap(e)))
            .toList(growable: false),
        json['next_id'] as int?,
      );
  final List<CoinTransaction> items;
  final int? nextId;
}

enum EconomyFailure {
  unavailable,
  insufficientCoins,
  notOwned,
  invalidItem,
  requestConflict,
  priceChanged,
  network,
  unknown,
}

class EconomyException implements Exception {
  const EconomyException(this.failure);
  final EconomyFailure failure;
}
