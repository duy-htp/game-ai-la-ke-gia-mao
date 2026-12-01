import 'dart:collection';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation_preferences.dart';

enum PresentationCue {
  selection,
  confirmation,
  memberJoined,
  gameStart,
  roleReveal,
  turn,
  countdown,
  vote,
  victory,
  defeat,
  reward,
  achievement,
  purchase,
  error,
}

abstract interface class SoundEffects {
  Future<void> play(PresentationCue cue);
  Future<void> stop();
  Future<void> dispose();
}

/// Deliberately silent until approved original/licensed effects are supplied.
class NoopSoundEffects implements SoundEffects {
  @override
  Future<void> play(PresentationCue cue) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

abstract interface class HapticEffects {
  Future<void> play(PresentationCue cue);
}

class PlatformHapticEffects implements HapticEffects {
  @override
  Future<void> play(PresentationCue cue) async {
    if (cue == PresentationCue.selection)
      await HapticFeedback.selectionClick();
    else
      await HapticFeedback.lightImpact();
  }
}

class PresentationFeedback {
  PresentationFeedback(
    this.sound,
    this.haptic,
    this.preferences, {
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final SoundEffects sound;
  final HapticEffects haptic;
  final PresentationPreferences Function() preferences;
  final DateTime Function() now;
  final _seen = LinkedHashSet<String>();
  bool active = true, providerBusy = false, _disposed = false;
  DateTime? _last;
  int _muted = 0;
  bool get blocked => providerBusy || _muted > 0;
  Future<T> silenceDuring<T>(Future<T> Function() action) async {
    _muted++;
    try {
      try {
        await sound.stop();
      } catch (_) {}
      return await action();
    } finally {
      _muted--;
    }
  }

  final _celebrations = <String>{};
  void allowCelebration(String key) {
    if (active && !blocked && _celebrations.length < 32) _celebrations.add(key);
  }

  bool takeCelebration(String key) => _celebrations.remove(key);
  bool claim(String key) {
    if (!_seen.add(key)) return false;
    if (_seen.length > 512) _seen.remove(_seen.first);
    return true;
  }

  Future<void> emit(PresentationCue cue, {String? event}) async {
    if (event != null && !claim(event)) return;
    if (_disposed || !active || blocked) return;
    final time = now();
    if (_last != null &&
        time.difference(_last!) < const Duration(milliseconds: 300))
      return;
    _last = time;
    final settings = preferences();
    try {
      if (settings.sound) await sound.play(cue);
    } catch (_) {
      /* Decoration cannot fail a game action. */
    }
    if (_disposed || !active || blocked) return;
    try {
      if (preferences().haptics) await haptic.play(cue);
    } catch (_) {
      /* Unsupported platform is silent. */
    }
  }

  Future<void> suspend() async {
    active = false;
    try {
      await sound.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    _disposed = true;
    active = false;
    try {
      await sound.dispose();
    } catch (_) {}
  }
}

final soundEffectsProvider = Provider<SoundEffects>(
  (ref) => NoopSoundEffects(),
);
final hapticEffectsProvider = Provider<HapticEffects>(
  (ref) => PlatformHapticEffects(),
);
final presentationFeedbackProvider = Provider<PresentationFeedback>((ref) {
  final value = PresentationFeedback(
    ref.read(soundEffectsProvider),
    ref.read(hapticEffectsProvider),
    () => ref.read(presentationPreferencesProvider),
  );
  ref.onDispose(value.dispose);
  return value;
});
