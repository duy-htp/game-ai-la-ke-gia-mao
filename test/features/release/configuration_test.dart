import 'package:flutter_test/flutter_test.dart';
import 'package:ai_la_ke_gia_mao/core/config/app_config.dart';
import 'package:ai_la_ke_gia_mao/core/config/app_environment.dart';

void main() {
  test('production rejects HTTP and server-key-shaped inputs', () {
    for (final config in [
      const AppConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'http://localhost:54321',
        supabaseAnonKey: 'sb_publishable_fixture',
      ),
      const AppConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://fixture.supabase.co',
        supabaseAnonKey: 'sb_secret_fixture',
      ),
      const AppConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://fixture.supabase.co',
        supabaseAnonKey: 'not-a-public-key',
      ),
    ]) {
      expect(config.requireSupabaseConfiguration, throwsA(anything));
    }
  });
}
