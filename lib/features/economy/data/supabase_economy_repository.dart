import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/economy.dart';
import '../domain/economy_repository.dart';

class SupabaseEconomyRepository implements EconomyRepository {
  SupabaseEconomyRepository(this.client);
  final SupabaseClient client;
  Future<Map<String, Object?>> _rpc(
    String name, [
    Map<String, Object?>? params,
  ]) async {
    try {
      final data = jsonMap(await client.rpc<Object?>(name, params: params));
      if (data['error'] == 'price_changed')
        throw const EconomyException(EconomyFailure.priceChanged);
      return data;
    } on EconomyException {
      rethrow;
    } on PostgrestException catch (e) {
      throw EconomyException(switch (e.message) {
        'insufficient_coins' => EconomyFailure.insufficientCoins,
        'cosmetic_not_owned' => EconomyFailure.notOwned,
        'cosmetic_unavailable' => EconomyFailure.unavailable,
        'cosmetic_not_found' ||
        'invalid_cosmetic_slot' => EconomyFailure.invalidItem,
        'purchase_request_conflict' => EconomyFailure.requestConflict,
        _ => EconomyFailure.unknown,
      });
    } on SocketException {
      throw const EconomyException(EconomyFailure.network);
    } on TimeoutException {
      throw const EconomyException(EconomyFailure.network);
    } catch (_) {
      throw const EconomyException(EconomyFailure.unknown);
    }
  }

  @override
  Future<EconomySnapshot> load() async =>
      EconomySnapshot.fromJson(await _rpc('get_my_economy'));
  @override
  Future<EconomySnapshot> purchase(
    String itemId,
    String requestId,
    int expectedPrice,
  ) async => EconomySnapshot.fromJson(
    jsonMap(
      (await _rpc('purchase_cosmetic', {
        'p_item_id': itemId,
        'p_request_id': requestId,
        'p_expected_price': expectedPrice,
      }))['economy'],
    ),
  );
  @override
  Future<EconomySnapshot> equip(CosmeticKind slot, String? itemId) async =>
      EconomySnapshot.fromJson(
        await _rpc('equip_cosmetic', {
          'p_slot': slot.name,
          'p_item_id': itemId,
        }),
      );
  @override
  Future<CoinHistoryPage> history({int? beforeId}) async =>
      CoinHistoryPage.fromJson(
        await _rpc('get_my_coin_history', {
          'p_limit': 20,
          'p_before_id': beforeId,
        }),
      );
}
