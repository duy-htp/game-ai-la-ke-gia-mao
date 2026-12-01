import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PresentationPreferences {
  const PresentationPreferences({
    this.language = 'vi',
    this.sound = false,
    this.haptics = false,
    this.reducedMotion = false,
    this.introComplete = false,
    this.loaded = false,
    this.saveFailed = false,
  });
  final String language;
  final bool sound, haptics, reducedMotion, introComplete, loaded, saveFailed;
  PresentationPreferences copy({
    String? language,
    bool? sound,
    bool? haptics,
    bool? reducedMotion,
    bool? introComplete,
    bool? loaded,
    bool? saveFailed,
  }) => PresentationPreferences(
    language: language ?? this.language,
    sound: sound ?? this.sound,
    haptics: haptics ?? this.haptics,
    reducedMotion: reducedMotion ?? this.reducedMotion,
    introComplete: introComplete ?? this.introComplete,
    loaded: loaded ?? this.loaded,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

abstract interface class PresentationStore {
  Future<PresentationPreferences> read();
  Future<void> write(PresentationPreferences value);
}

class LocalPresentationStore implements PresentationStore {
  static const prefix = 'presentation.v1.';
  @override
  Future<PresentationPreferences> read() async {
    final p = await SharedPreferences.getInstance();
    final language = p.getString('${prefix}language');
    return PresentationPreferences(
      language: language == 'en' ? 'en' : 'vi',
      sound: p.getBool('${prefix}sound') ?? false,
      haptics: p.getBool('${prefix}haptics') ?? false,
      reducedMotion: p.getBool('${prefix}motion') ?? false,
      introComplete: p.getBool('${prefix}intro') ?? false,
      loaded: true,
    );
  }

  @override
  Future<void> write(PresentationPreferences v) async {
    final p = await SharedPreferences.getInstance();
    final results = await Future.wait([
      p.setString('${prefix}language', v.language),
      p.setBool('${prefix}sound', v.sound),
      p.setBool('${prefix}haptics', v.haptics),
      p.setBool('${prefix}motion', v.reducedMotion),
      p.setBool('${prefix}intro', v.introComplete),
    ]);
    if (results.any((v) => !v)) throw StateError('preference_write_failed');
  }
}

final presentationStoreProvider = Provider<PresentationStore>(
  (ref) => LocalPresentationStore(),
);
final presentationPreferencesProvider =
    NotifierProvider<
      PresentationPreferencesController,
      PresentationPreferences
    >(PresentationPreferencesController.new);

class PresentationPreferencesController
    extends Notifier<PresentationPreferences> {
  Future<void> _writes = Future.value();
  bool _changed = false;
  @override
  PresentationPreferences build() {
    Future.microtask(_load);
    return const PresentationPreferences();
  }

  Future<void> _load() async {
    try {
      final value = await ref.read(presentationStoreProvider).read();
      if (ref.mounted && !_changed) state = value;
    } catch (_) {
      if (ref.mounted) state = state.copy(loaded: true, saveFailed: true);
    }
  }

  Future<void> update({
    String? language,
    bool? sound,
    bool? haptics,
    bool? reducedMotion,
    bool? introComplete,
  }) async {
    if (language != null && !['vi', 'en'].contains(language)) return;
    _changed = true;
    state = state.copy(
      language: language,
      sound: sound,
      haptics: haptics,
      reducedMotion: reducedMotion,
      introComplete: introComplete,
      loaded: true,
      saveFailed: false,
    );
    final value = state;
    final store = ref.read(presentationStoreProvider);
    // Serialize writes so an older slow write cannot overwrite a newer preference.
    _writes = _writes.then((_) async {
      try {
        await store.write(value);
      } catch (_) {
        if (ref.mounted) state = state.copy(saveFailed: true);
      }
    });
    await _writes;
  }
}
