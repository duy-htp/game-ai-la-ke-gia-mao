// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get gameTitle => 'WHO IS THE IMPOSTOR?';

  @override
  String get gameTagline => 'Read your friends. Keep your secret.';

  @override
  String get createRoom => 'CREATE ROOM';

  @override
  String get joinRoom => 'JOIN ROOM';

  @override
  String get profile => 'Profile';

  @override
  String get shop => 'Shop';

  @override
  String get settings => 'Settings';

  @override
  String get comingSoon => 'This feature is coming in a future milestone.';

  @override
  String get developmentEnvironment => 'DEVELOPMENT BUILD';

  @override
  String get stagingEnvironment => 'STAGING BUILD';

  @override
  String get identityMarkLabel => 'Mysterious mask symbol';

  @override
  String get authInitializing => 'Restoring your player…';

  @override
  String get retry => 'RETRY';

  @override
  String get chooseYourName => 'CHOOSE YOUR NAME';

  @override
  String get displayName => 'Display name';

  @override
  String get usernameHint => 'Example: Alex';

  @override
  String get chooseAvatar => 'CHOOSE YOUR CHARACTER';

  @override
  String get startPlaying => 'START PLAYING';

  @override
  String avatarOption(int number) {
    return 'Character $number';
  }

  @override
  String playerLevel(int level) {
    return 'Lv. $level';
  }

  @override
  String coinBalance(int coins) {
    return 'Balance: $coins coins';
  }

  @override
  String get errorNetworkUnavailable =>
      'No network connection. Please try again.';

  @override
  String get errorSessionExpired => 'Your session expired. Please start again.';

  @override
  String get errorUnexpected => 'Something went wrong. Please try again.';

  @override
  String get errorConfiguration => 'The server connection is not configured.';

  @override
  String get errorAuthInitialization =>
      'The player session could not be initialized.';

  @override
  String get errorAnonymousSignIn =>
      'A guest session could not be created. Please retry.';

  @override
  String get errorProfileLoad =>
      'Your profile could not be loaded. Please retry.';

  @override
  String get errorUsernameBlank => 'Enter a display name.';

  @override
  String get errorUsernameTooShort =>
      'The name must contain at least 2 characters.';

  @override
  String get errorUsernameTooLong => 'The name cannot exceed 20 characters.';

  @override
  String get errorUsernameInvalidCharacters =>
      'The name contains unsupported characters.';

  @override
  String get errorInvalidAvatar => 'Choose a valid character.';

  @override
  String get errorProfileCreation =>
      'Your profile could not be created. Please retry.';

  @override
  String get gameType => 'Game';

  @override
  String get maximumPlayers => 'Maximum players';

  @override
  String get create => 'CREATE ROOM';

  @override
  String get join => 'JOIN ROOM';

  @override
  String get cancel => 'CANCEL';

  @override
  String get enterRoomCode => 'ENTER ROOM CODE';

  @override
  String get roomCode => 'Room code';

  @override
  String get roomCodeHint => 'Enter the 6-character code shared by the host.';

  @override
  String get waitingRoom => 'WAITING ROOM';

  @override
  String get players => 'Players';

  @override
  String get host => 'Host';

  @override
  String get leaveRoom => 'LEAVE ROOM';

  @override
  String get errorRoomInGame => 'You can\'t leave while a game is in progress.';

  @override
  String get profileTitle => 'PROFILE';

  @override
  String get editProfile => 'EDIT PROFILE';

  @override
  String get save => 'SAVE';

  @override
  String get statistics => 'STATISTICS';

  @override
  String get gamesPlayed => 'Games';

  @override
  String get gamesWon => 'Wins';

  @override
  String get normalWins => 'Normal wins';

  @override
  String get impostorWins => 'Impostor wins';

  @override
  String get correctVotes => 'Correct votes';

  @override
  String get winRateLabel => 'Win rate';

  @override
  String winRate(int percent) {
    return 'Win rate: $percent%';
  }

  @override
  String xpProgress(int current, int required) {
    return '$current / $required XP';
  }

  @override
  String get recentGames => 'RECENT GAMES';

  @override
  String get noGameHistory => 'No completed games yet.';

  @override
  String get historyWin => 'WIN';

  @override
  String get historyLoss => 'LOSS';

  @override
  String get loadMore => 'LOAD MORE';

  @override
  String get levelUp => 'LEVEL UP!';

  @override
  String roomCodeValue(String code) {
    return 'Room code $code';
  }

  @override
  String capacity(int current, int maximum) {
    return '$current/$maximum';
  }

  @override
  String get errorInvalidRoomCode =>
      'The room code must contain exactly 6 valid characters.';

  @override
  String get errorRoomNotFound => 'Room not found.';

  @override
  String get errorRoomClosed => 'This room is closed.';

  @override
  String get errorRoomFull => 'The room is full.';

  @override
  String get errorAlreadyInRoom => 'You are already in another room.';

  @override
  String get errorUnsupportedGameType => 'This game is not supported.';

  @override
  String get errorInvalidMaxPlayers =>
      'Player capacity must be between 3 and 10.';

  @override
  String get errorProfileRequired =>
      'Complete your profile before joining a room.';

  @override
  String get errorNotRoomMember => 'You are no longer a member of this room.';

  @override
  String get errorRoomOperation =>
      'The room request could not be completed. Please retry.';

  @override
  String get online => 'ONLINE';

  @override
  String get reconnecting => 'RECONNECTING...';

  @override
  String get onlineLower => 'Online';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get ready => 'READY';

  @override
  String get notReady => 'NOT READY';

  @override
  String get cancelReady => 'NOT READY';

  @override
  String get lobbySettings => 'LOBBY SETTINGS';

  @override
  String get impostorCount => 'Impostors';

  @override
  String get category => 'Category';

  @override
  String get randomCategory => 'Random';

  @override
  String get clueTime => 'Clue time';

  @override
  String get discussionTime => 'Discussion time';

  @override
  String get saveSettings => 'SAVE SETTINGS';

  @override
  String get minimumPlayersRequired => 'At least 3 players required';

  @override
  String waitingReadyPlayers(int count) {
    return 'Waiting for $count ready player(s)';
  }

  @override
  String get invalidLobbySettings => 'Lobby settings are invalid';

  @override
  String get startGame => 'START';

  @override
  String get startAvailableMilestoneFive => 'START · MILESTONE 5';

  @override
  String get categoryFood => 'Food';

  @override
  String get categoryAnimals => 'Animals';

  @override
  String get categoryPlaces => 'Places';

  @override
  String get categoryObjects => 'Objects';

  @override
  String get categoryJobs => 'Jobs';

  @override
  String get categorySports => 'Sports';

  @override
  String get categoryEntertainment => 'Entertainment';

  @override
  String get categoryVietnam => 'Vietnam';

  @override
  String get categoryFriends => 'Friends';

  @override
  String get categoryRelationships => 'Relationships';

  @override
  String get holdToReveal => 'PRESS AND HOLD TO REVEAL ROLE';

  @override
  String get youAreNormal => 'YOU ARE A NORMAL PLAYER';

  @override
  String get youAreImpostor => 'YOU ARE THE IMPOSTOR';

  @override
  String get secretKeyword => 'KEYWORD';

  @override
  String get impostorHint => 'Watch the clues and discover the keyword.';

  @override
  String get remembered => 'GOT IT';

  @override
  String get secretHidden => 'Your role is hidden';

  @override
  String get errorGameOperation => 'The game could not be started or loaded.';

  @override
  String get errorSecretUnavailable =>
      'Your secret role could not be loaded. Please retry.';

  @override
  String get clueRound => 'CLUE ROUND';

  @override
  String get yourClueTurn => 'IT\'S YOUR TURN';

  @override
  String waitingForClue(String username) {
    return 'Waiting for $username to give a clue...';
  }

  @override
  String get clueHint => 'Enter a clue (up to 80 characters)';

  @override
  String get submitClue => 'SUBMIT CLUE';

  @override
  String get submittedClues => 'Clues';

  @override
  String get noClueSubmitted => 'No clue given';

  @override
  String get discussion => 'DISCUSSION';

  @override
  String get votingWillFollow => 'Voting will follow in the next milestone.';

  @override
  String get errorInvalidClue => 'That clue is not valid. Choose another clue.';

  @override
  String get errorNotCurrentTurn => 'It is not your turn.';

  @override
  String get errorTurnExpired => 'Your clue time has expired.';

  @override
  String get errorClueAlreadySubmitted =>
      'A clue has already been submitted for this turn.';

  @override
  String get readyToVote => 'READY TO VOTE';

  @override
  String get cancelVoteReady => 'CANCEL READY';

  @override
  String get readyToVoteStatus => 'Ready to vote';

  @override
  String get discussingStatus => 'Discussing';

  @override
  String get votingTitle => 'VOTING';

  @override
  String get revoteTitle => 'REVOTE · ROUND 2';

  @override
  String votesSubmitted(int submitted, int total) {
    return '$submitted/$total votes submitted';
  }

  @override
  String get confirmVoteTitle => 'Confirm vote';

  @override
  String confirmVoteFor(String username) {
    return 'Vote for $username?';
  }

  @override
  String get confirmVote => 'CONFIRM';

  @override
  String get voteSubmitted => 'Vote submitted';

  @override
  String get waitingForVotes => 'Waiting for the other players...';

  @override
  String get voteResultTitle => 'VOTE RESULT';

  @override
  String get voteTie => 'TIE VOTE';

  @override
  String get randomTieBreak =>
      'Tie vote — the system selected a player at random.';

  @override
  String eliminatedPlayer(String username) {
    return 'Eliminated: $username';
  }

  @override
  String get errorInvalidVoteTarget => 'That player cannot receive your vote.';

  @override
  String get errorSelfVote => 'You cannot vote for yourself.';

  @override
  String get errorVoteAlreadySubmitted => 'Your vote for this round is final.';

  @override
  String get errorVoteExpired => 'Voting time has expired.';

  @override
  String get finalGuessTitle => 'FINAL GUESS';

  @override
  String get chooseKeyword => 'Choose the secret keyword';

  @override
  String waitingForFinalGuess(String username) {
    return '$username is guessing the keyword...';
  }

  @override
  String get finalGuessConfirmTitle => 'Final answer';

  @override
  String finalGuessConfirm(String choice) {
    return 'Are you sure you choose $choice?';
  }

  @override
  String get gameResultTitle => 'GAME RESULT';

  @override
  String get normalTeamWins => 'NORMAL TEAM WINS!';

  @override
  String get impostorTeamWins => 'IMPOSTOR TEAM WINS!';

  @override
  String resultKeyword(String keyword) {
    return 'Keyword: $keyword';
  }

  @override
  String get resultReasonNormalEliminated => 'A normal player was eliminated.';

  @override
  String get resultReasonGuessCorrect =>
      'The Impostor guessed the keyword correctly.';

  @override
  String get resultReasonGuessWrong =>
      'The Impostor\'s final guess was incorrect.';

  @override
  String get resultReasonGuessTimeout => 'The Impostor ran out of time.';

  @override
  String xpGained(int xp) {
    return '+$xp XP';
  }

  @override
  String coinsGained(int coins) {
    return '+$coins coins';
  }

  @override
  String newTotals(int level, int xp, int coins) {
    return 'Level $level · $xp XP · $coins coins';
  }

  @override
  String get playAgain => 'PLAY AGAIN';

  @override
  String get connectionLost =>
      'CONNECTION LOST — TAP RETRY IF IT DOESN\'T RECOVER';

  @override
  String get waitingForHost => 'Waiting for the host...';

  @override
  String get errorNotGuessingPlayer =>
      'Only the eliminated impostor may make the final guess.';

  @override
  String get errorInvalidGuessChoice => 'That choice is not valid.';

  @override
  String get errorFinalGuessSubmitted => 'The final guess is already locked.';

  @override
  String get errorFinalGuessExpired => 'Final Guess time has expired.';

  @override
  String get watchAdCoins => 'WATCH AD +50 COINS';

  @override
  String rewardedRemaining(int remaining, int maximum) {
    return '$remaining/$maximum opportunities left today';
  }

  @override
  String get removeAds => 'REMOVE ADS';

  @override
  String get alreadyOwned => 'OWNED';

  @override
  String get storeUnavailable => 'Store currently unavailable';

  @override
  String get buy => 'BUY';

  @override
  String get restorePurchases => 'Restore Purchases';

  @override
  String get rewardVerificationPending =>
      'Reward verification is pending. Coins update only after server confirmation.';

  @override
  String get adClosedEarly => 'The ad was closed before completion.';

  @override
  String get adUnavailable => 'No rewarded ad is currently available.';

  @override
  String get adFailed => 'The ad could not be shown.';

  @override
  String get purchaseVerificationPending => 'Purchase verification is pending.';

  @override
  String get purchaseCancelled => 'Purchase cancelled.';

  @override
  String get purchaseFailed => 'Purchase failed.';

  @override
  String get restoreVerificationPending =>
      'Restored purchases are being verified.';

  @override
  String get nothingToRestore => 'No purchases were found to restore.';

  @override
  String get restoreFailed => 'Purchases could not be restored.';

  @override
  String get continueAsGuest => 'CONTINUE AS GUEST';

  @override
  String get googleAccount => 'Google account';

  @override
  String get guestAccount =>
      'Guest account — connect Google to protect your progress.';

  @override
  String get googleConnected => 'Google connected';

  @override
  String get connectGoogle => 'CONNECT GOOGLE ACCOUNT';

  @override
  String get signInExistingGoogle => 'SIGN IN TO AN EXISTING GOOGLE ACCOUNT';

  @override
  String get returningGoogleWarning =>
      'This switches to the selected existing Google account. Your current guest data will remain with the guest account and will not be merged or transferred.';

  @override
  String get continueAction => 'CONTINUE';

  @override
  String get googleAuthCancelled =>
      'Google sign-in was cancelled. Your current account is unchanged.';

  @override
  String get googleAuthFailed =>
      'Google authentication could not be completed. Your current account is unchanged.';

  @override
  String get googleAccountConflict =>
      'This Google account already belongs to another player. No accounts or progress were changed.';

  @override
  String get googleIdentityChanged =>
      'Account linking was stopped because the player identity changed unexpectedly.';

  @override
  String get adsPrivacyOptions => 'Ad privacy choices';

  @override
  String get wordDifficulty => 'Word difficulty';

  @override
  String get randomDifficulty => 'Random';

  @override
  String get difficultyEasy => 'Easy';

  @override
  String get difficultyMedium => 'Medium';

  @override
  String get difficultyHard => 'Hard';

  @override
  String get contentLoadFailed => 'Could not load categories. Please retry.';

  @override
  String get retryContent => 'Reload categories';

  @override
  String get errorWordContentUnavailable =>
      'Not enough words for these settings. Ask the host to change category or difficulty.';

  @override
  String roomInvitation(String code) {
    return 'Join me in AI LÀ KẺ GIẢ MẠO?! Room code: $code. Open the app and enter the code to join.';
  }

  @override
  String get copyRoomCode => 'Copy room code';

  @override
  String get shareRoomCode => 'Share room code';

  @override
  String get roomCodeCopied => 'Room code copied';

  @override
  String get roomInvitationFailed =>
      'Could not copy or share. Please try again.';

  @override
  String get staleRoomSettings =>
      'Room settings changed. Reload settings before saving.';

  @override
  String get reloadRoomSettings => 'Reload settings';

  @override
  String get hostActionRequired => 'Only the host can perform this action.';

  @override
  String get playersNotReady => 'Wait for all members to be ready, then retry.';

  @override
  String get leaveRoomConfirmation => 'Leave this room?';

  @override
  String get leaveRoomExplanation =>
      'You will return home when the server accepts your request to leave.';

  @override
  String get playerWon => 'You won this game!';

  @override
  String get playerLost => 'You lost this game.';

  @override
  String get resultNormalRole => 'Normal player';

  @override
  String get resultImpostorRole => 'Impostor';

  @override
  String resultVoteCount(int count) {
    return '$count votes';
  }

  @override
  String get inventory => 'Inventory';

  @override
  String get coinHistory => 'Coin history';

  @override
  String get cosmeticAvatar => 'Avatar';

  @override
  String get cosmeticFrame => 'Avatar frame';

  @override
  String get cosmeticTitle => 'Player title';

  @override
  String get economyInsufficient =>
      'Not enough coins. Visit your profile for optional rewarded ads.';

  @override
  String get economyNotOwned => 'You do not own this item.';

  @override
  String get economyUnavailable =>
      'This item or the shop is unavailable. Please refresh.';

  @override
  String get economyConflict =>
      'Purchase request conflict. Reopen the shop and check your inventory.';

  @override
  String get economyFailed =>
      'The action is not confirmed. Refresh to check; retrying the purchase will not charge twice.';

  @override
  String get economyEarnCoins => 'Go to profile rewards';

  @override
  String get coinOpening => 'Opening balance';

  @override
  String get coinMatch => 'Match reward';

  @override
  String get coinAd => 'Verified ad reward';

  @override
  String get coinPurchase => 'Cosmetic purchase';

  @override
  String get coinAdjustment => 'Balance adjustment';

  @override
  String get coinHistoryEmpty => 'No transactions yet.';

  @override
  String get cosmeticDefault => 'Restore default for this slot';

  @override
  String get inventoryEmpty => 'No items in this category.';

  @override
  String get cosmeticFree => 'Free';

  @override
  String get cosmeticEquipped => 'Equipped';

  @override
  String get cosmeticEquip => 'Equip';

  @override
  String get cosmeticPurchaseTitle => 'Confirm purchase';

  @override
  String cosmeticPurchaseConfirm(String name, int price) {
    return 'Buy $name for the listed $price coins? The server checks the price when processing. This item is cosmetic only.';
  }

  @override
  String get cosmeticPurchased =>
      'The server confirmed the item in your inventory.';

  @override
  String totalXp(int amount) {
    return 'Total XP: $amount';
  }

  @override
  String remainingXp(int amount) {
    return '$amount XP to next level';
  }

  @override
  String get gamesLost => 'Matches lost';

  @override
  String socialSection(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'friends': 'Friends',
      'incoming': 'Incoming requests',
      'outgoing': 'Outgoing requests',
      'discover': 'Find a player',
      'blocked': 'Blocked players',
      'invitations': 'Room invitations',
      'notifications': 'Notifications',
      'achievements': 'Achievements',
      'leaderboard': 'Leaderboards',
      'privacy': 'Privacy',
      'global': 'Global',
      'xp': 'Total XP',
      'wins': 'Matches won',
      'rate': 'Win rate',
      'other': 'Social',
    });
    return '$_temp0';
  }

  @override
  String socialAction(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'request': 'Add friend',
      'accept': 'Accept',
      'decline': 'Decline',
      'cancel': 'Cancel',
      'remove': 'Remove friend',
      'block': 'Block',
      'unblock': 'Unblock',
      'invite': 'Invite to room',
      'pending': 'Pending',
      'accepted': 'Accepted',
      'declined': 'Declined',
      'cancelled': 'Cancelled',
      'expired': 'Expired',
      'friend_request': 'New friend request',
      'friend_accepted': 'Friend request accepted',
      'room_invite': 'New room invitation',
      'achievement': 'Achievement unlocked',
      'allow_requests': 'Allow friend requests',
      'allow_invites': 'Allow invitations from friends',
      'global_board': 'Appear on global leaderboards',
      'friends_board': 'Appear on friends leaderboards',
      'other': 'Social',
    });
    return '$_temp0';
  }

  @override
  String socialError(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'social_rate_limit':
          'Daily attempt limit reached. Try again next UTC day.',
      'social_limit': 'Friend or pending request limit reached.',
      'player_unavailable': 'This player is unavailable.',
      'social_not_allowed':
          'This action is no longer available. Refresh to continue.',
      'invitation_unavailable': 'This room invitation is no longer available.',
      'invitation_expired': 'This invitation has expired.',
      'invitation_cooldown': 'Please wait before inviting this friend again.',
      'already_in_another_room': 'You are in another room. Leave it explicitly using the existing room rules before accepting.',
      'room_full': 'The room is full. Invitations do not reserve seats.',
      'room_closed': 'The room is no longer waiting.',
      'network': 'Unable to connect. Please retry.',
      'other': 'Unable to complete. Please retry.',
    });
    return '$_temp0';
  }

  @override
  String get socialTitle => 'Social & achievements';

  @override
  String get socialInviteFriend => 'Invite friends';

  @override
  String get socialCode => 'Player code';

  @override
  String get socialCopy => 'Copy code';

  @override
  String get socialShare => 'Share code';

  @override
  String get socialCopied => 'Player code copied';

  @override
  String get socialEmpty =>
      'No visible entries. Check your filters and privacy settings.';

  @override
  String get socialReadAll => 'Mark all as read';

  @override
  String get socialPrivacyHint =>
      'You control each preference. Blocking does not remove anyone from an existing room.';

  @override
  String get socialCodeHint => 'Enter the exact 8-character player code';

  @override
  String get socialSent =>
      'Processed. Check your requests or invitations for the current status.';

  @override
  String get socialUnlocked => 'Unlocked';

  @override
  String get socialLocked => 'Locked';

  @override
  String get socialInviteHint =>
      'Invitations do not reserve seats. Eligibility is checked again when joining.';

  @override
  String socialOwnRank(int rank) {
    return 'Your rank: $rank';
  }

  @override
  String socialConfirm(String action) {
    return 'Confirm $action?';
  }

  @override
  String socialShareText(String code) {
    return 'Add me in AI LÀ KẺ GIẢ MẠO? Player code: $code';
  }

  @override
  String socialMinimumGames(int count) {
    return 'Win-rate ranking requires at least $count matches.';
  }

  @override
  String get economyPriceChanged =>
      'The price changed. Review the refreshed price and confirm again.';

  @override
  String get economyFeatured => 'Featured';

  @override
  String get reportPlayer => 'Report player';

  @override
  String get reportPlayers => 'Current room / recent match players';

  @override
  String get myReports => 'My reports';

  @override
  String get reportDescription => 'Description (optional)';

  @override
  String get reportPrivacy =>
      'Reports are private to moderation. They do not automatically penalize anyone or end a game.';

  @override
  String get reportSent => 'Report recorded.';

  @override
  String get announcementsRetry => 'Reload announcements';

  @override
  String reportCategory(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'name': 'Inappropriate name',
      'harassment': 'Harassment',
      'cheating': 'Suspected cheating',
      'spam': 'Spam',
      'other': 'Other',
      'other': 'Unable to complete. Please retry.',
    });
    return '$_temp0';
  }

  @override
  String reportStatus(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'pending': 'Pending',
      'under_review': 'Under review',
      'resolved': 'Resolved',
      'dismissed': 'Dismissed',
      'other': 'Unable to complete. Please retry.',
    });
    return '$_temp0';
  }

  @override
  String reportError(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'report_rate_limit': 'Daily reporting limit reached.',
      'report_unavailable': 'No authorized context for reporting this player.',
      'invalid_report': 'Please check your report.',
      'other': 'Unable to complete. Please retry.',
    });
    return '$_temp0';
  }

  @override
  String get helpTitle => 'How to play';

  @override
  String get introTitle => 'One secret. Who is pretending?';

  @override
  String get introStart => 'Learn the game';

  @override
  String get skipIntro => 'Skip';

  @override
  String get nextStep => 'Next';

  @override
  String get previousStep => 'Previous';

  @override
  String get finishIntro => 'Ready to play';

  @override
  String get presentationSettings => 'On this device';

  @override
  String get languageSetting => 'Language';

  @override
  String get soundSetting => 'Sound effects';

  @override
  String get soundPlaceholder =>
      'Approved sound assets are not available yet. The app currently stays silent.';

  @override
  String get hapticSetting => 'Light haptic feedback';

  @override
  String get motionSetting => 'Reduce motion';

  @override
  String get motionHint => 'Also respects your device accessibility settings.';

  @override
  String get preferenceSaveError =>
      'Could not save device preferences. Please retry.';

  @override
  String get privacyAndPurchases => 'Privacy and purchases';

  @override
  String get privacyPurchaseHint =>
      'Open Profile for existing ad privacy options, Remove Ads and restore purchases.';

  @override
  String get socialPrivacyShortcut => 'Social privacy';

  @override
  String get appVersionLabel => 'Version';

  @override
  String get revealAccessible => 'Tap to reveal your private role';

  @override
  String get rolePrivateHint =>
      'Reveal only when others cannot see your screen.';

  @override
  String get phaseClueHelp =>
      'On your turn, give a related clue without saying the secret word.';

  @override
  String get phaseDiscussionHelp =>
      'Compare the clues and discuss with your group before voting.';

  @override
  String get phaseVotingHelp =>
      'Choose the player you suspect, then confirm. You cannot vote for yourself.';

  @override
  String get phaseGuessHelp =>
      'Only the designated player can choose one of four answers. Confirm before time runs out.';

  @override
  String get phaseResultHelp =>
      'The server has confirmed these results and rewards. The host can start another game for the group.';

  @override
  String get remainingTimeLabel => 'Time remaining';

  @override
  String get lobbyReadyHint =>
      'The host starts when there are enough players and members are ready. Settings changes require members to ready up again.';

  @override
  String get selectedChoice => 'Selected';

  @override
  String get chooseAction => 'Choose';

  @override
  String get loadingPresentation => 'Loading…';

  @override
  String helpStepTitle(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      '0': 'Bring friends into a room',
      '1': 'Keep your role private',
      '2': 'Clues and discussion',
      '3': 'Voting and the final guess',
      '4': 'Results and replay',
      'other': 'Results and replay',
    });
    return '$_temp0';
  }

  @override
  String helpStepBody(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      '0': 'Create a private room and share its code, or join using a friend’s code. The host chooses settings. Members ready up before starting.',
      '1': 'Normal players know the secret word. The impostor does not and must blend in. View only your own role and keep your screen private.',
      '2': 'Take turns giving short clues without saying the secret word. Then discuss who seems suspicious. The timer follows the server deadline.',
      '3': 'You cannot vote for yourself. A first-round tie leads to another vote between the tied players. A second-round tie is resolved randomly by the server among the tied players. Eliminating a normal player gives the impostor team victory. An eliminated impostor gets a final guess from four choices: correct wins for the impostor team; wrong or timed out wins for the normal team.',
      '4': 'Review revealed roles, results and confirmed coins/XP. The host chooses Play again to return the group to the lobby. You can also leave after confirming.',
      'other': 'Review revealed roles, results and confirmed coins/XP. The host chooses Play again to return the group to the lobby. You can also leave after confirming.',
    });
    return '$_temp0';
  }
}
