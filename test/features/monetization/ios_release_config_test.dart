import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const script = 'ios/Runner/validate_release_config.sh';

  Future<ProcessResult> run({required String configuration, String? appId}) {
    return Process.run(
      'sh',
      [script],
      environment: {
        'CONFIGURATION': configuration,
        'ADMOB_IOS_APP_ID': appId ?? '',
      },
    );
  }

  test('debug does not require a production iOS AdMob App ID', () async {
    expect((await run(configuration: 'Debug')).exitCode, 0);
  });

  test('release rejects a missing iOS AdMob App ID', () async {
    final result = await run(configuration: 'Release');

    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('Release requires ADMOB_IOS_APP_ID'));
  });

  test('release rejects the official Google iOS test App ID', () async {
    final result = await run(
      configuration: 'Release',
      appId: 'ca-app-pub-3940256099942544~1458002511',
    );

    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('must not use the official Google'));
  });

  test('release accepts a production-shaped iOS AdMob App ID', () async {
    final result = await run(
      configuration: 'Release',
      appId: 'ca-app-pub-1234567890123456~1234567890',
    );

    expect(result.exitCode, 0);
  });
}
