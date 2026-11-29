import 'package:ai_la_ke_gia_mao/features/room/domain/room_code.dart';
import 'package:ai_la_ke_gia_mao/features/room/domain/room_invitation.dart';
import 'package:ai_la_ke_gia_mao/l10n/app_localizations_en.dart';
import 'package:ai_la_ke_gia_mao/l10n/app_localizations_vi.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final service = NativeRoomInvitationService();
  final code = RoomCode.parse(' ab2k9p ');
  tearDown(() {
    messenger.setMockMethodCallHandler(
      NativeRoomInvitationService.channel,
      null,
    );
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('clipboard receives only the normalized room code', () async {
    MethodCall? captured;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      captured = call;
      return null;
    });
    await service.copy(code);
    expect(captured?.method, 'Clipboard.setData');
    expect(captured?.arguments, {'text': 'AB2K9P'});
  });

  test(
    'native invitation contains only localized public text and room code',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(NativeRoomInvitationService.channel, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
      final vi = AppLocalizationsVi();
      final en = AppLocalizationsEn();
      await service.share(code, vi);
      await service.share(code, en);
      expect(calls.map((c) => c.method), ['share', 'share']);
      expect(calls[0].arguments, {'text': vi.roomInvitation('AB2K9P')});
      expect(calls[1].arguments, {'text': en.roomInvitation('AB2K9P')});
      expect(calls[0].arguments, isNot(calls[1].arguments));
    },
  );

  test('native errors reach the UI error boundary', () async {
    messenger.setMockMethodCallHandler(NativeRoomInvitationService.channel, (
      _,
    ) async {
      throw PlatformException(code: 'share_unavailable');
    });
    await expectLater(
      service.share(code, AppLocalizationsVi()),
      throwsA(isA<PlatformException>()),
    );
  });
}
