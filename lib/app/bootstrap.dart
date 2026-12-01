import '../features/release/release_service.dart';
import '../features/social/data/supabase_social_repository.dart';
import '../features/social/domain/social_repository.dart';
import '../features/economy/data/supabase_economy_repository.dart';
import '../features/economy/domain/economy_repository.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';
import '../core/errors/app_error.dart';
import '../core/logging/app_logger.dart';
import '../features/auth/data/supabase_auth_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/profile/data/supabase_profile_repository.dart';
import '../features/profile/domain/profile_repository.dart';
import '../features/room/data/supabase_room_repository.dart';
import '../features/room/domain/room_repository.dart';
import '../features/game/data/supabase_game_repository.dart';
import '../features/game/domain/game_repository.dart';
import '../features/monetization/data/supabase_monetization_repository.dart';
import '../features/monetization/domain/monetization_repository.dart';
import '../features/monetization/domain/ads_service.dart';
import '../features/monetization/domain/purchase_service.dart';
import '../features/monetization/data/google_mobile_ads_service.dart';
import '../features/monetization/data/revenuecat_purchase_service.dart';
import '../features/monetization/data/monetization_native_config.dart';
import 'app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  final logger = ConsoleAppLogger(environment: config.environment);
  SupabaseClient? releaseClient;
  AuthRepository? authRepository;
  ProfileRepository? profileRepository;
  EconomyRepository? economyRepository;
  SocialRepository? socialRepository;
  RoomRepository? roomRepository;
  GameRepository? gameRepository;
  MonetizationRepository? monetizationRepository;
  AdsService? adsService;
  PurchaseService? purchaseService;

  try {
    final supabaseConfig = config.requireSupabaseConfiguration();
    await Supabase.initialize(
      url: supabaseConfig.url,
      publishableKey: supabaseConfig.anonKey,
    );
    final client = Supabase.instance.client;
    releaseClient = client;
    authRepository = SupabaseAuthRepository(
      SupabaseAuthRemoteDataSource(client),
      config.hasGoogleAuthConfiguration
          ? NativeGoogleIdentityProvider(
              config.googleWebClientId,
              config.googleIosClientId,
            )
          : null,
    );
    profileRepository = SupabaseProfileRepository(client);
    economyRepository = SupabaseEconomyRepository(client);
    socialRepository = SupabaseSocialRepository(client);
    roomRepository = SupabaseRoomRepository(client);
    gameRepository = SupabaseGameRepository(client);
    monetizationRepository = SupabaseMonetizationRepository(client);
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      try {
        final nativeMonetization = MonetizationNativeConfig.forCurrentPlatform(
          config,
        );
        adsService = GoogleMobileAdsService(nativeMonetization);
      } catch (_) {
        logger.error('Native Ads configuration is unavailable');
      }
      purchaseService = RevenueCatPurchaseService(
        config.revenueCatPublicSdkKey,
      );
    }
    logger.info('Application services initialized');
  } on AppError catch (error) {
    logger.error(
      'Application configuration is invalid',
      fields: {'error_code': error.code},
    );
  } catch (_) {
    logger.error('Supabase initialization failed');
  }

  runApp(
    ProviderScope(
      overrides: [
        releaseClientProvider.overrideWithValue(releaseClient),
        appConfigProvider.overrideWithValue(config),
        appLoggerProvider.overrideWithValue(logger),
        if (authRepository != null)
          authRepositoryProvider.overrideWithValue(authRepository),
        if (socialRepository != null)
          socialRepositoryProvider.overrideWithValue(socialRepository),
        if (economyRepository != null)
          economyRepositoryProvider.overrideWithValue(economyRepository),
        if (profileRepository != null)
          profileRepositoryProvider.overrideWithValue(profileRepository),
        if (roomRepository != null)
          roomRepositoryProvider.overrideWithValue(roomRepository),
        if (gameRepository != null)
          gameRepositoryProvider.overrideWithValue(gameRepository),
        if (monetizationRepository != null)
          monetizationRepositoryProvider.overrideWithValue(
            monetizationRepository,
          ),
        if (adsService != null)
          adsServiceProvider.overrideWithValue(adsService),
        if (purchaseService != null)
          purchaseServiceProvider.overrideWithValue(purchaseService),
      ],
      child: const App(),
    ),
  );
}
