import 'dart:ui';

import 'package:ai_la_ke_gia_mao/core/errors/app_error.dart';
import 'package:ai_la_ke_gia_mao/core/errors/error_message_mapper.dart';
import 'package:ai_la_ke_gia_mao/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final language in ['vi', 'en']) {
    test(
      'M14 action errors have safe localized messages in $language',
      () async {
        final l10n = await AppLocalizations.delegate.load(Locale(language));
        for (final error in [
          const StaleRoomSettingsAppError(),
          const HostRequiredAppError(),
          const GameStartBlockedAppError(GameStartBlockedReason.players),
          const GameStartBlockedAppError(GameStartBlockedReason.readiness),
          const GameStartBlockedAppError(GameStartBlockedReason.settings),
        ]) {
          final message = ErrorMessageMapper.localize(error, l10n);
          expect(message, isNotEmpty);
          expect(message, isNot(contains(error.code)));
        }
      },
    );
  }

  test('maps typed errors to localized safe messages', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('vi'));

    expect(
      ErrorMessageMapper.localize(const NetworkAppError(), l10n),
      'Không có kết nối mạng. Vui lòng thử lại.',
    );
    expect(
      ErrorMessageMapper.localize(const SessionExpiredAppError(), l10n),
      isNot(contains('session_expired')),
    );
    expect(
      ErrorMessageMapper.localize(const UnexpectedAppError(), l10n),
      isNotEmpty,
    );
  });
}
