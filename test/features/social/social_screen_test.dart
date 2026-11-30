import 'dart:async';

import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_controller.dart';
import 'package:ai_la_ke_gia_mao/features/social/domain/social_repository.dart';
import 'package:ai_la_ke_gia_mao/features/social/presentation/social_screen.dart';
import 'package:ai_la_ke_gia_mao/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'social_controller_test.dart' show FakeSocial, socialContainer;

void main() {
  for (final language in ['vi', 'en']) {
    testWidgets('social loading, safe error, retry and empty in $language', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(900, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = FakeSocial();
      final gate = Completer<SocialJson>();
      bool fail = true;
      repo.handler = (m, a) async {
        if (m == 'get_social_state')
          return {
            'self': {'code': 'ABCD1234'},
            'unread': 2,
          };
        if (fail) return gate.future;
        return {'items': []};
      };
      final container = socialContainer(repo);
      addTearDown(container.dispose);
      addTearDown(repo.events.close);
      await container.read(appSessionControllerProvider.notifier).initialize();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SocialScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      gate.completeError(const SocialFailure('social_rate_limit'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('social-error')), findsOneWidget);
      expect(find.textContaining('social_rate_limit'), findsNothing);
      fail = false;
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('social-empty')), findsOneWidget);
      expect(find.byKey(const Key('social-own-code')), findsOneWidget);
    });
    testWidgets(
      'achievement localized progress and permanent unlock in $language',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repo = FakeSocial();
        repo.handler = (m, a) async => m == 'get_my_achievements'
            ? {
                'items': [
                  {
                    'name_vi': 'Người chơi thân thiện',
                    'name_en': 'Social Player',
                    'description_vi': 'Có 10 người bạn',
                    'description_en': 'Have 10 friends',
                    'threshold': 10,
                    'progress': 2,
                    'unlocked_at': '2026-01-01T00:00:00Z',
                  },
                ],
              }
            : {};
        final container = socialContainer(repo);
        addTearDown(container.dispose);
        addTearDown(repo.events.close);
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
              home: const SocialScreen(initialPage: 'achievements'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            language == 'vi' ? 'Người chơi thân thiện' : 'Social Player',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('2 / 10'), findsOneWidget);
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .value,
          1,
        );
      },
    );
  }
}
