import '../../l10n/app_localizations.dart';
import 'app_error.dart';

abstract final class ErrorMessageMapper {
  static String localize(AppError error, AppLocalizations localizations) {
    return switch (error) {
      NetworkAppError() => localizations.errorNetworkUnavailable,
      SessionExpiredAppError() => localizations.errorSessionExpired,
      UnexpectedAppError() => localizations.errorUnexpected,
      MissingConfigurationAppError() ||
      InvalidConfigurationAppError() => localizations.errorConfiguration,
      AuthInitializationAppError() => localizations.errorAuthInitialization,
      AnonymousSignInAppError() => localizations.errorAnonymousSignIn,
      GoogleAuthCancelledAppError() => localizations.googleAuthCancelled,
      GoogleAuthAppError() => localizations.googleAuthFailed,
      GoogleAccountConflictAppError() => localizations.googleAccountConflict,
      GoogleAuthConfigurationAppError() => localizations.errorConfiguration,
      AuthIdentityChangedAppError() => localizations.googleIdentityChanged,
      ProfileLoadAppError() => localizations.errorProfileLoad,
      InvalidUsernameAppError(reason: final reason) => switch (reason) {
        UsernameErrorReason.blank => localizations.errorUsernameBlank,
        UsernameErrorReason.tooShort => localizations.errorUsernameTooShort,
        UsernameErrorReason.tooLong => localizations.errorUsernameTooLong,
        UsernameErrorReason.controlCharacter =>
          localizations.errorUsernameInvalidCharacters,
      },
      InvalidAvatarAppError() => localizations.errorInvalidAvatar,
      ProfileCreationAppError() => localizations.errorProfileCreation,
      InvalidRoomCodeAppError() => localizations.errorInvalidRoomCode,
      RoomNotFoundAppError() => localizations.errorRoomNotFound,
      RoomClosedAppError() => localizations.errorRoomClosed,
      RoomFullAppError() => localizations.errorRoomFull,
      AlreadyInAnotherRoomAppError() => localizations.errorAlreadyInRoom,
      UnsupportedGameTypeAppError() => localizations.errorUnsupportedGameType,
      InvalidMaxPlayersAppError() => localizations.errorInvalidMaxPlayers,
      ProfileRequiredAppError() => localizations.errorProfileRequired,
      NotRoomMemberAppError() => localizations.errorNotRoomMember,
      StaleRoomSettingsAppError() => localizations.staleRoomSettings,
      HostRequiredAppError() => localizations.hostActionRequired,
      GameStartBlockedAppError(reason: final reason) => switch (reason) {
        GameStartBlockedReason.players => localizations.minimumPlayersRequired,
        GameStartBlockedReason.readiness => localizations.playersNotReady,
        GameStartBlockedReason.settings => localizations.invalidLobbySettings,
      },
      RoomOperationAppError() => localizations.errorRoomOperation,
      RoomInGameAppError() => localizations.errorRoomInGame,
      WordContentUnavailableAppError() =>
        localizations.errorWordContentUnavailable,
      GameOperationAppError() => localizations.errorGameOperation,
      SecretUnavailableAppError() => localizations.errorSecretUnavailable,
      InvalidClueAppError() => localizations.errorInvalidClue,
      NotCurrentTurnAppError() => localizations.errorNotCurrentTurn,
      TurnExpiredAppError() => localizations.errorTurnExpired,
      ClueAlreadySubmittedAppError() => localizations.errorClueAlreadySubmitted,
      InvalidVoteTargetAppError() => localizations.errorInvalidVoteTarget,
      SelfVoteAppError() => localizations.errorSelfVote,
      VoteAlreadySubmittedAppError() => localizations.errorVoteAlreadySubmitted,
      VoteExpiredAppError() => localizations.errorVoteExpired,
      NotGuessingPlayerAppError() => localizations.errorNotGuessingPlayer,
      InvalidGuessChoiceAppError() => localizations.errorInvalidGuessChoice,
      FinalGuessSubmittedAppError() => localizations.errorFinalGuessSubmitted,
      FinalGuessExpiredAppError() => localizations.errorFinalGuessExpired,
    };
  }
}
