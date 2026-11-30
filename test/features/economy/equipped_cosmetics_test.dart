import 'package:ai_la_ke_gia_mao/features/economy/domain/equipped_cosmetics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  test('old snapshots retain free-avatar fallback', () {
    final value = EquippedCosmetics.fromJson(null);
    expect(value.avatar, isNull);
    expect(value.frame, isNull);
    expect(value.title('vi'), isNull);
  });
  test('projection contains cosmetic presentation only', () {
    final value = EquippedCosmetics.fromJson({
      'avatar': {'asset_ref': '🤖'},
      'frame': {'asset_ref': 'frame_gold'},
      'title': {'name_vi': 'Thám tử', 'name_en': 'Detective'},
    });
    expect(value.avatar, '🤖');
    expect(value.frame, 'frame_gold');
    expect(value.title('vi'), 'Thám tử');
    expect(value.title('en'), 'Detective');
  });
  test(
    'progression derives losses and remaining XP from authoritative profile',
    () {
      expect(
        sampleProfile.gamesLost,
        sampleProfile.gamesPlayed - sampleProfile.gamesWon,
      );
      expect(sampleProfile.xpRemaining, 500 - sampleProfile.xp % 500);
    },
  );
}
