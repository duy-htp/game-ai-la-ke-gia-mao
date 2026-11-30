import 'dart:async';

import 'package:ai_la_ke_gia_mao/features/auth/application/app_session_controller.dart';
import 'package:ai_la_ke_gia_mao/features/live_ops/presentation/announcement_panel.dart';
import 'package:ai_la_ke_gia_mao/features/live_ops/presentation/report_dialog.dart';
import 'package:ai_la_ke_gia_mao/features/social/domain/social_repository.dart';
import 'package:ai_la_ke_gia_mao/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../social/social_controller_test.dart' show FakeSocial, socialContainer;

void main() {
  for (final language in ['vi', 'en']) {
    testWidgets('announcement plaintext, expiry and retry in $language', (
      tester,
    ) async {
      final repo = FakeSocial();
      var fail = true;
      repo.handler = (m, a) async {
        if (fail) throw const SocialFailure('social_failed');
        return {
          'items': [
            {
              'id': 1,
              'title_vi': 'Tiêu đề',
              'title_en': 'Notice',
              'body_vi': '<script>plain</script>',
              'body_en': '<script>plain</script>',
              'expires_at': DateTime.now()
                  .add(const Duration(hours: 1))
                  .toUtc()
                  .toIso8601String(),
            },
            {
              'id': 2,
              'title_vi': 'expired',
              'title_en': 'expired',
              'body_vi': 'hidden',
              'body_en': 'hidden',
              'expires_at': '2020-01-01T00:00:00Z',
            },
          ],
        };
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
            home: const Scaffold(body: AnnouncementPanel()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TextButton), findsOneWidget);
      fail = false;
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      expect(find.text('expired'), findsNothing);
      await tester.tap(find.byType(ExpansionTile));
      await tester.pumpAndSettle();
      expect(find.text('<script>plain</script>'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets(
      'report uses server context, safe error and explicit retry in $language',
      (tester) async {
        final repo = FakeSocial();
        var fail = true;
        repo.handler = (m, a) async {
          if (fail) throw const SocialFailure('report_unavailable');
          return {'id': 42};
        };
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
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const ReportDialog(code: 'ABCD1234'),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField),
          '  bounded description  ',
        );
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(find.textContaining('report_unavailable'), findsNothing);
        expect(find.byType(ReportDialog), findsOneWidget);
        fail = false;
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(find.byType(ReportDialog), findsNothing);
        expect(repo.calls.last.method, 'report_player');
        expect(repo.calls.last.args, {
          'p_code': 'ABCD1234',
          'p_category': 'name',
          'p_description': 'bounded description',
        });
      },
    );
  }
  test(
    'old announcement response discarded when session is reinitialized',
    () async {
      final repo = FakeSocial();
      final gate = Completer<SocialJson>();
      var calls = 0;
      repo.handler = (m, a) async {
        calls++;
        if (calls == 1) return gate.future;
        return {'items': []};
      };
      final container = socialContainer(repo);
      addTearDown(container.dispose);
      addTearDown(repo.events.close);
      final session = container.read(appSessionControllerProvider.notifier);
      await session.initialize();
      final sub = container.listen(announcementsProvider, (_, _) {});
      addTearDown(sub.close);
      await Future<void>.delayed(Duration.zero);
      await session.initialize();
      await Future<void>.delayed(Duration.zero);
      gate.complete({
        'items': [
          {'id': 'old'},
        ],
      });
      await Future<void>.delayed(Duration.zero);
      expect(container.read(announcementsProvider).asData?.value, isEmpty);
    },
  );
}
