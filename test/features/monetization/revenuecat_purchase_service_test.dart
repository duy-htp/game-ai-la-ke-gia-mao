import 'package:ai_la_ke_gia_mao/features/monetization/data/revenuecat_purchase_service.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/domain/purchase_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing RevenueCat key keeps purchases unavailable', () async {
    final service = RevenueCatPurchaseService('');

    await service.identify('00000000-0000-4000-8000-000000000001');

    expect(await service.loadRemoveAdsProduct(), isNull);
    expect(await service.purchaseRemoveAds(), PurchaseOutcome.unavailable);
    expect(await service.restorePurchases(), RestoreOutcome.unavailable);
  });
}
