import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ai_la_ke_gia_mao/features/release/release_screen.dart';
import 'package:ai_la_ke_gia_mao/features/release/release_service.dart';
import 'package:ai_la_ke_gia_mao/l10n/app_localizations.dart';

void main() {
  for (final language in ['vi', 'en']) {
    testWidgets(
      'support accessible without account, $language, narrow/large text',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              buildMetadataProvider.overrideWith(
                (ref) async => {'version': '1.0.0', 'build': '19'},
              ),
            ],
            child: MaterialApp(
              locale: Locale(language),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(2)),
                child: ReleaseSupportScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('1.0.0'), findsOneWidget);
        expect(
          find.text(language == 'vi' ? 'Xóa tài khoản' : 'Delete account'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
