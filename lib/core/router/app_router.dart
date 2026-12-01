import 'package:flutter/material.dart';

import '../../features/settings/presentation/settings_screen.dart';
import '../../features/help/presentation/help_screen.dart';
import '../../features/social/presentation/social_screen.dart';
import '../../features/economy/presentation/economy_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/app_session_controller.dart';
import '../../features/auth/application/app_session_state.dart';
import '../../features/auth/presentation/startup_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/profile/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/room/presentation/create_room_screen.dart';
import '../../features/room/presentation/join_room_screen.dart';
import '../../features/room/presentation/room_screen.dart';
import '../../features/game/presentation/role_reveal_screen.dart';
import '../../features/game/presentation/clue_screen.dart';
import '../../features/game/presentation/discussion_screen.dart';
import '../../features/game/presentation/voting_screen.dart';
import '../../features/game/presentation/vote_result_screen.dart';
import '../../features/game/presentation/final_guess_screen.dart';
import '../../features/game/presentation/game_result_screen.dart';
import '../../features/game/domain/game_status.dart';
import 'route_names.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  // Profile/stat refreshes must not recreate GoRouter and throw the user back
  // to its initial location. Only routing-relevant session changes invalidate
  // this provider.
  ref.watch(
    appSessionControllerProvider.select(
      (value) => switch (value) {
        AppSessionReady(:final room, :final game) => (
          value.runtimeType,
          room?.roomId,
          room?.revision,
          game?.gameId,
          game?.revision,
          game?.status,
        ),
        _ => (value.runtimeType, null, null, null, null, null),
      },
    ),
  );
  final sessionState = ref.read(appSessionControllerProvider);
  final router = GoRouter(
    initialLocation: RoutePaths.startup,
    redirect: (context, state) {
      return switch (sessionState) {
        AppSessionReady(:final game) when game != null =>
          state.matchedLocation == RoutePaths.game ? null : RoutePaths.game,
        AppSessionReady(:final room) when room != null =>
          state.matchedLocation == RoutePaths.room ? null : RoutePaths.room,
        AppSessionReady() => switch (state.matchedLocation) {
          RoutePaths.home ||
          RoutePaths.createRoom ||
          RoutePaths.joinRoom => null,
          RoutePaths.settings ||
          RoutePaths.help ||
          RoutePaths.social ||
          RoutePaths.profile ||
          RoutePaths.shop ||
          RoutePaths.inventory ||
          RoutePaths.coinHistory => null,
          _ => RoutePaths.home,
        },
        AppSessionUnauthenticated() || AppSessionNeedsProfile() =>
          state.matchedLocation == RoutePaths.onboarding
              ? null
              : RoutePaths.onboarding,
        _ =>
          state.matchedLocation == RoutePaths.startup
              ? null
              : RoutePaths.startup,
      };
    },
    routes: [
      GoRoute(
        path: RoutePaths.settings,
        name: RouteNames.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: RoutePaths.help,
        name: RouteNames.help,
        builder: (context, state) => const HelpScreen(),
      ),
      GoRoute(
        name: RouteNames.social,
        path: RoutePaths.social,
        builder: (context, state) => SocialScreen(
          initialPage: state.uri.queryParameters['page'] ?? 'friends',
        ),
      ),
      GoRoute(
        name: RouteNames.shop,
        path: RoutePaths.shop,
        builder: (context, state) =>
            const EconomyScreen(page: EconomyPage.shop),
      ),
      GoRoute(
        name: RouteNames.inventory,
        path: RoutePaths.inventory,
        builder: (context, state) =>
            const EconomyScreen(page: EconomyPage.inventory),
      ),
      GoRoute(
        name: RouteNames.coinHistory,
        path: RoutePaths.coinHistory,
        builder: (context, state) =>
            const EconomyScreen(page: EconomyPage.history),
      ),
      GoRoute(
        name: RouteNames.startup,
        path: RoutePaths.startup,
        builder: (context, state) => const StartupScreen(),
      ),
      GoRoute(
        name: RouteNames.onboarding,
        path: RoutePaths.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        name: RouteNames.home,
        path: RoutePaths.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        name: RouteNames.profile,
        path: RoutePaths.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        name: RouteNames.createRoom,
        path: RoutePaths.createRoom,
        builder: (context, state) => const CreateRoomScreen(),
      ),
      GoRoute(
        name: RouteNames.joinRoom,
        path: RoutePaths.joinRoom,
        builder: (context, state) => const JoinRoomScreen(),
      ),
      GoRoute(
        name: RouteNames.room,
        path: RoutePaths.room,
        builder: (context, state) =>
            const PopScope(canPop: false, child: RoomScreen()),
      ),
      GoRoute(
        name: RouteNames.game,
        path: RoutePaths.game,
        builder: (context, state) {
          final current = ref.read(appSessionControllerProvider);
          final game = current is AppSessionReady ? current.game : null;
          return PopScope(
            canPop: false,
            child: switch (game?.status) {
              GameStatus.clue => ClueScreen(
                key: ValueKey(
                  '${current is AppSessionReady ? current.profile.id : ''}:${game?.gameId}:${game?.status.name}',
                ),
              ),
              GameStatus.discussion => DiscussionScreen(
                key: ValueKey(
                  '${current is AppSessionReady ? current.profile.id : ''}:${game?.gameId}:${game?.status.name}',
                ),
              ),
              GameStatus.voting => VotingScreen(
                key: ValueKey(
                  '${current is AppSessionReady ? current.profile.id : ''}:${game?.gameId}:${game?.status.name}',
                ),
              ),
              GameStatus.voteResult => VoteResultScreen(
                key: ValueKey(
                  '${current is AppSessionReady ? current.profile.id : ''}:${game?.gameId}:${game?.status.name}',
                ),
              ),
              GameStatus.finalGuess => FinalGuessScreen(
                key: ValueKey(
                  '${current is AppSessionReady ? current.profile.id : ''}:${game?.gameId}:${game?.status.name}',
                ),
              ),
              GameStatus.result => GameResultScreen(
                key: ValueKey(
                  '${current is AppSessionReady ? current.profile.id : ''}:${game?.gameId}:${game?.status.name}',
                ),
              ),
              _ => RoleRevealScreen(
                key: ValueKey(
                  '${current is AppSessionReady ? current.profile.id : ''}:${game?.gameId}:${game?.status.name}',
                ),
              ),
            },
          );
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
