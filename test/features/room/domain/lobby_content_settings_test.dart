import 'package:ai_la_ke_gia_mao/features/room/domain/lobby_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('random difficulty preserves existing defaults', () {
    const settings = LobbySettings.defaults();
    expect(settings.wordDifficulty, isNull);
    expect(settings.categoryKey, isNull);
    expect(settings.impostorCount, 1);
    expect(settings.clueSeconds, 30);
    expect(settings.discussionSeconds, 90);
  });
  test('difficulty participates in draft equality', () {
    const easy = LobbySettings(
      impostorCount: 1,
      categoryKey: 'food',
      clueSeconds: 30,
      discussionSeconds: 90,
      wordDifficulty: 1,
    );
    const hard = LobbySettings(
      impostorCount: 1,
      categoryKey: 'food',
      clueSeconds: 30,
      discussionSeconds: 90,
      wordDifficulty: 3,
    );
    expect(easy, isNot(hard));
    expect({easy, hard}.length, 2);
  });
}
