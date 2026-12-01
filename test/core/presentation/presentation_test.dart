import 'dart:async';

import 'package:ai_la_ke_gia_mao/core/presentation/presentation_preferences.dart';
import 'package:ai_la_ke_gia_mao/core/presentation/presentation_feedback.dart';
import 'package:ai_la_ke_gia_mao/core/presentation/party_components.dart';
import 'package:ai_la_ke_gia_mao/core/theme/app_theme.dart';
import 'package:ai_la_ke_gia_mao/features/help/presentation/help_screen.dart';
import 'package:ai_la_ke_gia_mao/features/game/presentation/game_countdown.dart';
import 'package:ai_la_ke_gia_mao/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryPresentationStore implements PresentationStore {
  PresentationPreferences value = const PresentationPreferences(loaded: true);
  bool fail = false;
  Completer<void>? gate;
  final writes = <PresentationPreferences>[];
  @override
  Future<PresentationPreferences> read() async => value;
  @override
  Future<void> write(PresentationPreferences next) async {
    if (fail) throw StateError('offline');
    if (gate != null) await gate!.future;
    value = next;
    writes.add(next);
  }
}

class FakeSound implements SoundEffects {
  int plays = 0, stops = 0;
  bool disposed = false;
  @override
  Future<void> play(PresentationCue cue) async {
    plays++;
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class FakeHaptic implements HapticEffects {
  int plays = 0;
  @override
  Future<void> play(PresentationCue cue) async {
    plays++;
  }
}

Widget shell(Widget child, {String language = 'vi', bool reduced = false}) =>
    ProviderScope(
      overrides: [
        presentationStoreProvider.overrideWithValue(MemoryPresentationStore()),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(body: child),
        ),
      ),
    );
void main() {
  test('preferences persist without auth, onboarding is device-local, writes serialize', () async {
    final store = MemoryPresentationStore();
    final container = ProviderContainer(
      overrides: [presentationStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final controller = container.read(presentationPreferencesProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    store.gate = Completer<void>();
    final a = controller.update(language: 'en', introComplete: true);
    final b = controller.update(reducedMotion: true);
    store.gate!.complete();
    await Future.wait([a, b]);
    expect(store.value.language, 'en');
    expect(store.value.introComplete, true);
    expect(store.value.reducedMotion, true);
    expect(store.writes.length, 2);
    final reopened = ProviderContainer(
      overrides: [presentationStoreProvider.overrideWithValue(store)],
    );
    addTearDown(reopened.dispose);
    reopened.read(presentationPreferencesProvider);
    await Future<void>.delayed(Duration.zero);
    expect(reopened.read(presentationPreferencesProvider).introComplete, true);
  });
  test('failed preference write is visible and can be retried', () async {
    final store = MemoryPresentationStore()..fail = true;
    final c = ProviderContainer(
      overrides: [presentationStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    final controller = c.read(presentationPreferencesProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    await controller.update(haptics: true);
    expect(c.read(presentationPreferencesProvider).saveFailed, true);
    store.fail = false;
    await controller.update();
    expect(c.read(presentationPreferencesProvider).saveFailed, false);
    expect(store.value.haptics, true);
  });
  test(
    'disabled effects, duplicates, lifecycle and provider mute do not play',
    () async {
      var settings = const PresentationPreferences();
      var now = DateTime.utc(2026);
      final audio = FakeSound(), haptic = FakeHaptic();
      final feedback = PresentationFeedback(
        audio,
        haptic,
        () => settings,
        now: () => now,
      );
      await feedback.emit(PresentationCue.selection);
      expect(audio.plays, 0);
      expect(haptic.plays, 0);
      settings = settings.copy(sound: true, haptics: true);
      now = now.add(const Duration(seconds: 1));
      await feedback.emit(PresentationCue.reward, event: 'uid:game:confirmed');
      now = now.add(const Duration(seconds: 1));
      await feedback.emit(PresentationCue.reward, event: 'uid:game:confirmed');
      expect(audio.plays, 1);
      expect(haptic.plays, 1);
      await feedback.suspend();
      await feedback.emit(PresentationCue.turn, event: 'inactive');
      expect(audio.plays, 1);
      expect(audio.stops, 1);
      feedback.active = true;
      feedback.providerBusy = true;
      await feedback.emit(PresentationCue.victory, event: 'provider');
      expect(audio.plays, 1);
      await feedback.dispose();
      expect(audio.disposed, true);
    },
  );
  test('result decoration is consumed once and is not enabled by a restored snapshot', () {
    final f = PresentationFeedback(
      FakeSound(),
      FakeHaptic(),
      () => const PresentationPreferences(),
    );
    expect(f.takeCelebration('uid:game'), false);
    f.allowCelebration('uid:game');
    expect(f.takeCelebration('uid:game'), true);
    expect(f.takeCelebration('uid:game'), false);
    expect(f.takeCelebration('other:game'), false);
  });
  testWidgets(
    'reduced motion creates no entrance animation; disposal cancels decoration',
    (tester) async {
      await tester.pumpWidget(
        shell(const PartyEntrance(child: Text('content')), reduced: true),
      );
      expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
      await tester.pumpWidget(
        shell(const PartyEntrance(child: Text('content'))),
      );
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    },
  );
  for (final language in ['vi', 'en']) {
    testWidgets(
      'help remains scrollable at small width and large text in $language',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          shell(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2),
              ),
              child: const HelpScreen(),
            ),
            language: language,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ListView), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'countdown uses server offset and does not fire twice for same expired deadline',
    (tester) async {
      var elapsed = 0;
      final start = DateTime.utc(2026);
      Widget timer(DateTime server) => shell(
        GameCountdown(
          endsAt: start.add(const Duration(seconds: 2)),
          serverNow: server,
          onElapsed: () => elapsed++,
        ),
      );
      await tester.pumpWidget(timer(start.add(const Duration(seconds: 3))));
      await tester.pump();
      expect(elapsed, 1);
      await tester.pumpWidget(timer(start.add(const Duration(seconds: 4))));
      await tester.pump(const Duration(seconds: 1));
      expect(elapsed, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
