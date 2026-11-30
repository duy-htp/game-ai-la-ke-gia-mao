import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_controller.dart';
import 'package:ai_la_ke_gia_mao/features/economy/domain/economy.dart';
import 'package:ai_la_ke_gia_mao/features/economy/presentation/economy_screen.dart';
import 'package:ai_la_ke_gia_mao/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'economy_controller_test.dart' show FakeEconomy, economyContainer;

void main() {
  for (final language in ['vi', 'en']) {
    testWidgets(
      'shop renders server price, confirmation and retry in $language',
      (tester) async {
        final repo = FakeEconomy();
        repo.value = EconomySnapshot(
          profile: repo.value.profile,
          items: [
            CosmeticItem.fromJson({
              'id': 'test_robot',
              'kind': 'avatar',
              'name_vi': 'Robot thử',
              'name_en': 'Test robot',
              'description_vi': 'Trang trí',
              'description_en': 'Cosmetic',
              'asset_ref': '🤖',
              'rarity': 'rare',
              'price': 731,
              'is_active': true,
              'owned': false,
              'equipped': false,
            }),
          ],
        );
        final container = economyContainer(repo);
        addTearDown(container.dispose);
        await container
            .read(appSessionControllerProvider.notifier)
            .initialize();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const EconomyScreen(page: EconomyPage.shop),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('731'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('buy-test_robot')));
        await tester.pumpAndSettle();
        expect(repo.requests, isEmpty);
        repo.error = EconomyFailure.insufficientCoins;
        await tester.tap(find.byKey(const Key('confirm-cosmetic-purchase')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('economy-error')), findsOneWidget);
        expect(repo.requests.length, 1);
        expect(find.byType(SnackBar), findsNothing);
      },
    );
  }
}
