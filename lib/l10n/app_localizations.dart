import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @gameTitle.
  ///
  /// In vi, this message translates to:
  /// **'AI LÀ KẺ GIẢ MẠO?'**
  String get gameTitle;

  /// No description provided for @gameTagline.
  ///
  /// In vi, this message translates to:
  /// **'Đọc vị bạn bè. Giữ kín bí mật.'**
  String get gameTagline;

  /// No description provided for @createRoom.
  ///
  /// In vi, this message translates to:
  /// **'TẠO PHÒNG'**
  String get createRoom;

  /// No description provided for @joinRoom.
  ///
  /// In vi, this message translates to:
  /// **'VÀO PHÒNG'**
  String get joinRoom;

  /// No description provided for @profile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get profile;

  /// No description provided for @shop.
  ///
  /// In vi, this message translates to:
  /// **'Cửa hàng'**
  String get shop;

  /// No description provided for @settings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get settings;

  /// No description provided for @comingSoon.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng sẽ có trong cột mốc tiếp theo.'**
  String get comingSoon;

  /// No description provided for @developmentEnvironment.
  ///
  /// In vi, this message translates to:
  /// **'BẢN PHÁT TRIỂN'**
  String get developmentEnvironment;

  /// No description provided for @stagingEnvironment.
  ///
  /// In vi, this message translates to:
  /// **'BẢN KIỂM THỬ'**
  String get stagingEnvironment;

  /// No description provided for @identityMarkLabel.
  ///
  /// In vi, this message translates to:
  /// **'Biểu tượng chiếc mặt nạ bí ẩn'**
  String get identityMarkLabel;

  /// No description provided for @authInitializing.
  ///
  /// In vi, this message translates to:
  /// **'Đang khôi phục người chơi…'**
  String get authInitializing;

  /// No description provided for @retry.
  ///
  /// In vi, this message translates to:
  /// **'THỬ LẠI'**
  String get retry;

  /// No description provided for @chooseYourName.
  ///
  /// In vi, this message translates to:
  /// **'CHỌN TÊN CỦA BẠN'**
  String get chooseYourName;

  /// No description provided for @displayName.
  ///
  /// In vi, this message translates to:
  /// **'Tên hiển thị'**
  String get displayName;

  /// No description provided for @usernameHint.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: Dũng'**
  String get usernameHint;

  /// No description provided for @chooseAvatar.
  ///
  /// In vi, this message translates to:
  /// **'CHỌN NHÂN VẬT'**
  String get chooseAvatar;

  /// No description provided for @startPlaying.
  ///
  /// In vi, this message translates to:
  /// **'BẮT ĐẦU CHƠI'**
  String get startPlaying;

  /// No description provided for @avatarOption.
  ///
  /// In vi, this message translates to:
  /// **'Nhân vật {number}'**
  String avatarOption(int number);

  /// No description provided for @playerLevel.
  ///
  /// In vi, this message translates to:
  /// **'Cấp {level}'**
  String playerLevel(int level);

  /// No description provided for @coinBalance.
  ///
  /// In vi, this message translates to:
  /// **'Số dư {coins} xu'**
  String coinBalance(int coins);

  /// No description provided for @errorNetworkUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Không có kết nối mạng. Vui lòng thử lại.'**
  String get errorNetworkUnavailable;

  /// No description provided for @errorSessionExpired.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã hết hạn. Vui lòng bắt đầu lại.'**
  String get errorSessionExpired;

  /// No description provided for @errorUnexpected.
  ///
  /// In vi, this message translates to:
  /// **'Đã xảy ra lỗi. Vui lòng thử lại.'**
  String get errorUnexpected;

  /// No description provided for @errorConfiguration.
  ///
  /// In vi, this message translates to:
  /// **'Ứng dụng chưa được cấu hình kết nối máy chủ.'**
  String get errorConfiguration;

  /// No description provided for @errorAuthInitialization.
  ///
  /// In vi, this message translates to:
  /// **'Không thể khởi tạo phiên người chơi.'**
  String get errorAuthInitialization;

  /// No description provided for @errorAnonymousSignIn.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tạo phiên khách. Vui lòng thử lại.'**
  String get errorAnonymousSignIn;

  /// No description provided for @errorProfileLoad.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải hồ sơ. Vui lòng thử lại.'**
  String get errorProfileLoad;

  /// No description provided for @errorUsernameBlank.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập tên hiển thị.'**
  String get errorUsernameBlank;

  /// No description provided for @errorUsernameTooShort.
  ///
  /// In vi, this message translates to:
  /// **'Tên phải có ít nhất 2 ký tự.'**
  String get errorUsernameTooShort;

  /// No description provided for @errorUsernameTooLong.
  ///
  /// In vi, this message translates to:
  /// **'Tên không được dài quá 20 ký tự.'**
  String get errorUsernameTooLong;

  /// No description provided for @errorUsernameInvalidCharacters.
  ///
  /// In vi, this message translates to:
  /// **'Tên chứa ký tự không được hỗ trợ.'**
  String get errorUsernameInvalidCharacters;

  /// No description provided for @errorInvalidAvatar.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng chọn một nhân vật hợp lệ.'**
  String get errorInvalidAvatar;

  /// No description provided for @errorProfileCreation.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tạo hồ sơ. Vui lòng thử lại.'**
  String get errorProfileCreation;

  /// No description provided for @gameType.
  ///
  /// In vi, this message translates to:
  /// **'Trò chơi'**
  String get gameType;

  /// No description provided for @maximumPlayers.
  ///
  /// In vi, this message translates to:
  /// **'Số người tối đa'**
  String get maximumPlayers;

  /// No description provided for @create.
  ///
  /// In vi, this message translates to:
  /// **'TẠO PHÒNG'**
  String get create;

  /// No description provided for @join.
  ///
  /// In vi, this message translates to:
  /// **'VÀO PHÒNG'**
  String get join;

  /// No description provided for @cancel.
  ///
  /// In vi, this message translates to:
  /// **'HỦY'**
  String get cancel;

  /// No description provided for @enterRoomCode.
  ///
  /// In vi, this message translates to:
  /// **'NHẬP MÃ PHÒNG'**
  String get enterRoomCode;

  /// No description provided for @roomCode.
  ///
  /// In vi, this message translates to:
  /// **'Mã phòng'**
  String get roomCode;

  /// No description provided for @roomCodeHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã gồm 6 ký tự do chủ phòng chia sẻ.'**
  String get roomCodeHint;

  /// No description provided for @waitingRoom.
  ///
  /// In vi, this message translates to:
  /// **'PHÒNG CHỜ'**
  String get waitingRoom;

  /// No description provided for @players.
  ///
  /// In vi, this message translates to:
  /// **'Người chơi'**
  String get players;

  /// No description provided for @host.
  ///
  /// In vi, this message translates to:
  /// **'Chủ phòng'**
  String get host;

  /// No description provided for @leaveRoom.
  ///
  /// In vi, this message translates to:
  /// **'RỜI PHÒNG'**
  String get leaveRoom;

  /// No description provided for @errorRoomInGame.
  ///
  /// In vi, this message translates to:
  /// **'Không thể rời phòng khi ván chơi đang diễn ra.'**
  String get errorRoomInGame;

  /// No description provided for @profileTitle.
  ///
  /// In vi, this message translates to:
  /// **'HỒ SƠ'**
  String get profileTitle;

  /// No description provided for @editProfile.
  ///
  /// In vi, this message translates to:
  /// **'CHỈNH SỬA HỒ SƠ'**
  String get editProfile;

  /// No description provided for @save.
  ///
  /// In vi, this message translates to:
  /// **'LƯU'**
  String get save;

  /// No description provided for @statistics.
  ///
  /// In vi, this message translates to:
  /// **'THỐNG KÊ'**
  String get statistics;

  /// No description provided for @gamesPlayed.
  ///
  /// In vi, this message translates to:
  /// **'Số ván'**
  String get gamesPlayed;

  /// No description provided for @gamesWon.
  ///
  /// In vi, this message translates to:
  /// **'Chiến thắng'**
  String get gamesWon;

  /// No description provided for @normalWins.
  ///
  /// In vi, this message translates to:
  /// **'Thắng Người Thường'**
  String get normalWins;

  /// No description provided for @impostorWins.
  ///
  /// In vi, this message translates to:
  /// **'Thắng Kẻ Giả Mạo'**
  String get impostorWins;

  /// No description provided for @correctVotes.
  ///
  /// In vi, this message translates to:
  /// **'Bình chọn đúng'**
  String get correctVotes;

  /// No description provided for @winRateLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tỷ lệ thắng'**
  String get winRateLabel;

  /// No description provided for @winRate.
  ///
  /// In vi, this message translates to:
  /// **'Tỷ lệ thắng: {percent}%'**
  String winRate(int percent);

  /// No description provided for @xpProgress.
  ///
  /// In vi, this message translates to:
  /// **'{current} / {required} XP'**
  String xpProgress(int current, int required);

  /// No description provided for @recentGames.
  ///
  /// In vi, this message translates to:
  /// **'LỊCH SỬ GẦN ĐÂY'**
  String get recentGames;

  /// No description provided for @noGameHistory.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ván hoàn thành.'**
  String get noGameHistory;

  /// No description provided for @historyWin.
  ///
  /// In vi, this message translates to:
  /// **'THẮNG'**
  String get historyWin;

  /// No description provided for @historyLoss.
  ///
  /// In vi, this message translates to:
  /// **'THUA'**
  String get historyLoss;

  /// No description provided for @loadMore.
  ///
  /// In vi, this message translates to:
  /// **'TẢI THÊM'**
  String get loadMore;

  /// No description provided for @levelUp.
  ///
  /// In vi, this message translates to:
  /// **'LÊN CẤP!'**
  String get levelUp;

  /// No description provided for @roomCodeValue.
  ///
  /// In vi, this message translates to:
  /// **'Mã phòng {code}'**
  String roomCodeValue(String code);

  /// No description provided for @capacity.
  ///
  /// In vi, this message translates to:
  /// **'{current}/{maximum}'**
  String capacity(int current, int maximum);

  /// No description provided for @errorInvalidRoomCode.
  ///
  /// In vi, this message translates to:
  /// **'Mã phòng phải gồm đúng 6 ký tự hợp lệ.'**
  String get errorInvalidRoomCode;

  /// No description provided for @errorRoomNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy phòng.'**
  String get errorRoomNotFound;

  /// No description provided for @errorRoomClosed.
  ///
  /// In vi, this message translates to:
  /// **'Phòng này đã đóng.'**
  String get errorRoomClosed;

  /// No description provided for @errorRoomFull.
  ///
  /// In vi, this message translates to:
  /// **'Phòng đã đủ người.'**
  String get errorRoomFull;

  /// No description provided for @errorAlreadyInRoom.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang ở trong một phòng khác.'**
  String get errorAlreadyInRoom;

  /// No description provided for @errorUnsupportedGameType.
  ///
  /// In vi, this message translates to:
  /// **'Trò chơi này chưa được hỗ trợ.'**
  String get errorUnsupportedGameType;

  /// No description provided for @errorInvalidMaxPlayers.
  ///
  /// In vi, this message translates to:
  /// **'Số người chơi phải từ 3 đến 10.'**
  String get errorInvalidMaxPlayers;

  /// No description provided for @errorProfileRequired.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần hoàn tất hồ sơ trước khi vào phòng.'**
  String get errorProfileRequired;

  /// No description provided for @errorNotRoomMember.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không còn ở trong phòng này.'**
  String get errorNotRoomMember;

  /// No description provided for @errorRoomOperation.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xử lý phòng. Vui lòng thử lại.'**
  String get errorRoomOperation;

  /// No description provided for @online.
  ///
  /// In vi, this message translates to:
  /// **'TRỰC TUYẾN'**
  String get online;

  /// No description provided for @reconnecting.
  ///
  /// In vi, this message translates to:
  /// **'ĐANG KẾT NỐI LẠI...'**
  String get reconnecting;

  /// No description provided for @onlineLower.
  ///
  /// In vi, this message translates to:
  /// **'Trực tuyến'**
  String get onlineLower;

  /// No description provided for @disconnected.
  ///
  /// In vi, this message translates to:
  /// **'Mất kết nối'**
  String get disconnected;

  /// No description provided for @ready.
  ///
  /// In vi, this message translates to:
  /// **'SẴN SÀNG'**
  String get ready;

  /// No description provided for @notReady.
  ///
  /// In vi, this message translates to:
  /// **'CHƯA SẴN SÀNG'**
  String get notReady;

  /// No description provided for @cancelReady.
  ///
  /// In vi, this message translates to:
  /// **'HỦY SẴN SÀNG'**
  String get cancelReady;

  /// No description provided for @lobbySettings.
  ///
  /// In vi, this message translates to:
  /// **'CÀI ĐẶT PHÒNG'**
  String get lobbySettings;

  /// No description provided for @impostorCount.
  ///
  /// In vi, this message translates to:
  /// **'Số kẻ giả mạo'**
  String get impostorCount;

  /// No description provided for @category.
  ///
  /// In vi, this message translates to:
  /// **'Chủ đề'**
  String get category;

  /// No description provided for @randomCategory.
  ///
  /// In vi, this message translates to:
  /// **'Ngẫu nhiên'**
  String get randomCategory;

  /// No description provided for @clueTime.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian gợi ý'**
  String get clueTime;

  /// No description provided for @discussionTime.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian thảo luận'**
  String get discussionTime;

  /// No description provided for @saveSettings.
  ///
  /// In vi, this message translates to:
  /// **'LƯU CÀI ĐẶT'**
  String get saveSettings;

  /// No description provided for @minimumPlayersRequired.
  ///
  /// In vi, this message translates to:
  /// **'Cần ít nhất 3 người chơi'**
  String get minimumPlayersRequired;

  /// No description provided for @waitingReadyPlayers.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ {count} người sẵn sàng'**
  String waitingReadyPlayers(int count);

  /// No description provided for @invalidLobbySettings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt phòng chưa hợp lệ'**
  String get invalidLobbySettings;

  /// No description provided for @startGame.
  ///
  /// In vi, this message translates to:
  /// **'BẮT ĐẦU'**
  String get startGame;

  /// No description provided for @startAvailableMilestoneFive.
  ///
  /// In vi, this message translates to:
  /// **'BẮT ĐẦU · MILESTONE 5'**
  String get startAvailableMilestoneFive;

  /// No description provided for @categoryFood.
  ///
  /// In vi, this message translates to:
  /// **'Đồ ăn'**
  String get categoryFood;

  /// No description provided for @categoryAnimals.
  ///
  /// In vi, this message translates to:
  /// **'Động vật'**
  String get categoryAnimals;

  /// No description provided for @categoryPlaces.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm'**
  String get categoryPlaces;

  /// No description provided for @categoryObjects.
  ///
  /// In vi, this message translates to:
  /// **'Đồ vật'**
  String get categoryObjects;

  /// No description provided for @categoryJobs.
  ///
  /// In vi, this message translates to:
  /// **'Nghề nghiệp'**
  String get categoryJobs;

  /// No description provided for @categorySports.
  ///
  /// In vi, this message translates to:
  /// **'Thể thao'**
  String get categorySports;

  /// No description provided for @categoryEntertainment.
  ///
  /// In vi, this message translates to:
  /// **'Giải trí'**
  String get categoryEntertainment;

  /// No description provided for @categoryVietnam.
  ///
  /// In vi, this message translates to:
  /// **'Việt Nam'**
  String get categoryVietnam;

  /// No description provided for @categoryFriends.
  ///
  /// In vi, this message translates to:
  /// **'Bạn bè'**
  String get categoryFriends;

  /// No description provided for @categoryRelationships.
  ///
  /// In vi, this message translates to:
  /// **'Các mối quan hệ'**
  String get categoryRelationships;

  /// No description provided for @holdToReveal.
  ///
  /// In vi, this message translates to:
  /// **'NHẤN GIỮ ĐỂ XEM VAI TRÒ'**
  String get holdToReveal;

  /// No description provided for @youAreNormal.
  ///
  /// In vi, this message translates to:
  /// **'BẠN LÀ NGƯỜI THƯỜNG'**
  String get youAreNormal;

  /// No description provided for @youAreImpostor.
  ///
  /// In vi, this message translates to:
  /// **'BẠN LÀ KẺ GIẢ MẠO'**
  String get youAreImpostor;

  /// No description provided for @secretKeyword.
  ///
  /// In vi, this message translates to:
  /// **'TỪ KHÓA'**
  String get secretKeyword;

  /// No description provided for @impostorHint.
  ///
  /// In vi, this message translates to:
  /// **'Hãy quan sát manh mối và tìm ra từ khóa.'**
  String get impostorHint;

  /// No description provided for @remembered.
  ///
  /// In vi, this message translates to:
  /// **'ĐÃ NHỚ'**
  String get remembered;

  /// No description provided for @secretHidden.
  ///
  /// In vi, this message translates to:
  /// **'Vai trò đang được ẩn'**
  String get secretHidden;

  /// No description provided for @errorGameOperation.
  ///
  /// In vi, this message translates to:
  /// **'Không thể bắt đầu hoặc tải ván chơi.'**
  String get errorGameOperation;

  /// No description provided for @errorSecretUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải vai trò bí mật. Vui lòng thử lại.'**
  String get errorSecretUnavailable;

  /// No description provided for @clueRound.
  ///
  /// In vi, this message translates to:
  /// **'VÒNG MANH MỐI'**
  String get clueRound;

  /// No description provided for @yourClueTurn.
  ///
  /// In vi, this message translates to:
  /// **'ĐẾN LƯỢT BẠN'**
  String get yourClueTurn;

  /// No description provided for @waitingForClue.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ {username} đưa manh mối...'**
  String waitingForClue(String username);

  /// No description provided for @clueHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập manh mối (tối đa 80 ký tự)'**
  String get clueHint;

  /// No description provided for @submitClue.
  ///
  /// In vi, this message translates to:
  /// **'GỬI MANH MỐI'**
  String get submitClue;

  /// No description provided for @submittedClues.
  ///
  /// In vi, this message translates to:
  /// **'Các manh mối'**
  String get submittedClues;

  /// No description provided for @noClueSubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Không đưa ra manh mối'**
  String get noClueSubmitted;

  /// No description provided for @discussion.
  ///
  /// In vi, this message translates to:
  /// **'THẢO LUẬN'**
  String get discussion;

  /// No description provided for @votingWillFollow.
  ///
  /// In vi, this message translates to:
  /// **'Bình chọn sẽ được triển khai ở milestone tiếp theo.'**
  String get votingWillFollow;

  /// No description provided for @errorInvalidClue.
  ///
  /// In vi, this message translates to:
  /// **'Manh mối không hợp lệ. Hãy chọn manh mối khác.'**
  String get errorInvalidClue;

  /// No description provided for @errorNotCurrentTurn.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đến lượt của bạn.'**
  String get errorNotCurrentTurn;

  /// No description provided for @errorTurnExpired.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian đưa manh mối đã hết.'**
  String get errorTurnExpired;

  /// No description provided for @errorClueAlreadySubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Lượt này đã có manh mối.'**
  String get errorClueAlreadySubmitted;

  /// No description provided for @readyToVote.
  ///
  /// In vi, this message translates to:
  /// **'SẴN SÀNG BỎ PHIẾU'**
  String get readyToVote;

  /// No description provided for @cancelVoteReady.
  ///
  /// In vi, this message translates to:
  /// **'HỦY SẴN SÀNG'**
  String get cancelVoteReady;

  /// No description provided for @readyToVoteStatus.
  ///
  /// In vi, this message translates to:
  /// **'Sẵn sàng bỏ phiếu'**
  String get readyToVoteStatus;

  /// No description provided for @discussingStatus.
  ///
  /// In vi, this message translates to:
  /// **'Đang thảo luận'**
  String get discussingStatus;

  /// No description provided for @votingTitle.
  ///
  /// In vi, this message translates to:
  /// **'BỎ PHIẾU'**
  String get votingTitle;

  /// No description provided for @revoteTitle.
  ///
  /// In vi, this message translates to:
  /// **'BỎ PHIẾU LẠI · VÒNG 2'**
  String get revoteTitle;

  /// No description provided for @votesSubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ {submitted}/{total} phiếu'**
  String votesSubmitted(int submitted, int total);

  /// No description provided for @confirmVoteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận bỏ phiếu'**
  String get confirmVoteTitle;

  /// No description provided for @confirmVoteFor.
  ///
  /// In vi, this message translates to:
  /// **'Bạn muốn bỏ phiếu cho {username}?'**
  String confirmVoteFor(String username);

  /// No description provided for @confirmVote.
  ///
  /// In vi, this message translates to:
  /// **'XÁC NHẬN'**
  String get confirmVote;

  /// No description provided for @voteSubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ phiếu'**
  String get voteSubmitted;

  /// No description provided for @waitingForVotes.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ những người chơi còn lại...'**
  String get waitingForVotes;

  /// No description provided for @voteResultTitle.
  ///
  /// In vi, this message translates to:
  /// **'KẾT QUẢ BỎ PHIẾU'**
  String get voteResultTitle;

  /// No description provided for @voteTie.
  ///
  /// In vi, this message translates to:
  /// **'HÒA PHIẾU'**
  String get voteTie;

  /// No description provided for @randomTieBreak.
  ///
  /// In vi, this message translates to:
  /// **'Hòa phiếu — hệ thống đã chọn ngẫu nhiên.'**
  String get randomTieBreak;

  /// No description provided for @eliminatedPlayer.
  ///
  /// In vi, this message translates to:
  /// **'Người bị loại: {username}'**
  String eliminatedPlayer(String username);

  /// No description provided for @errorInvalidVoteTarget.
  ///
  /// In vi, this message translates to:
  /// **'Không thể bỏ phiếu cho người chơi này.'**
  String get errorInvalidVoteTarget;

  /// No description provided for @errorSelfVote.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không thể bỏ phiếu cho chính mình.'**
  String get errorSelfVote;

  /// No description provided for @errorVoteAlreadySubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Phiếu của bạn trong vòng này đã được chốt.'**
  String get errorVoteAlreadySubmitted;

  /// No description provided for @errorVoteExpired.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian bỏ phiếu đã hết.'**
  String get errorVoteExpired;

  /// No description provided for @finalGuessTitle.
  ///
  /// In vi, this message translates to:
  /// **'ĐOÁN TỪ KHÓA'**
  String get finalGuessTitle;

  /// No description provided for @chooseKeyword.
  ///
  /// In vi, this message translates to:
  /// **'Chọn từ khóa bí mật'**
  String get chooseKeyword;

  /// No description provided for @waitingForFinalGuess.
  ///
  /// In vi, this message translates to:
  /// **'{username} đang đoán từ khóa...'**
  String waitingForFinalGuess(String username);

  /// No description provided for @finalGuessConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Câu trả lời cuối'**
  String get finalGuessConfirmTitle;

  /// No description provided for @finalGuessConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chắc chắn chọn {choice}?'**
  String finalGuessConfirm(String choice);

  /// No description provided for @gameResultTitle.
  ///
  /// In vi, this message translates to:
  /// **'KẾT QUẢ VÁN CHƠI'**
  String get gameResultTitle;

  /// No description provided for @normalTeamWins.
  ///
  /// In vi, this message translates to:
  /// **'NGƯỜI THƯỜNG CHIẾN THẮNG!'**
  String get normalTeamWins;

  /// No description provided for @impostorTeamWins.
  ///
  /// In vi, this message translates to:
  /// **'KẺ GIẢ MẠO CHIẾN THẮNG!'**
  String get impostorTeamWins;

  /// No description provided for @resultKeyword.
  ///
  /// In vi, this message translates to:
  /// **'Từ khóa: {keyword}'**
  String resultKeyword(String keyword);

  /// No description provided for @resultReasonNormalEliminated.
  ///
  /// In vi, this message translates to:
  /// **'Một Người Thường đã bị loại.'**
  String get resultReasonNormalEliminated;

  /// No description provided for @resultReasonGuessCorrect.
  ///
  /// In vi, this message translates to:
  /// **'Kẻ Giả Mạo đã đoán đúng từ khóa.'**
  String get resultReasonGuessCorrect;

  /// No description provided for @resultReasonGuessWrong.
  ///
  /// In vi, this message translates to:
  /// **'Kẻ Giả Mạo đã đoán sai từ khóa.'**
  String get resultReasonGuessWrong;

  /// No description provided for @resultReasonGuessTimeout.
  ///
  /// In vi, this message translates to:
  /// **'Kẻ Giả Mạo đã hết thời gian.'**
  String get resultReasonGuessTimeout;

  /// No description provided for @xpGained.
  ///
  /// In vi, this message translates to:
  /// **'+{xp} XP'**
  String xpGained(int xp);

  /// No description provided for @coinsGained.
  ///
  /// In vi, this message translates to:
  /// **'+{coins} xu'**
  String coinsGained(int coins);

  /// No description provided for @newTotals.
  ///
  /// In vi, this message translates to:
  /// **'Cấp {level} · {xp} XP · {coins} xu'**
  String newTotals(int level, int xp, int coins);

  /// No description provided for @playAgain.
  ///
  /// In vi, this message translates to:
  /// **'CHƠI LẠI'**
  String get playAgain;

  /// No description provided for @connectionLost.
  ///
  /// In vi, this message translates to:
  /// **'MẤT KẾT NỐI — HÃY THỬ LẠI NẾU KHÔNG TỰ KHÔI PHỤC'**
  String get connectionLost;

  /// No description provided for @waitingForHost.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ chủ phòng...'**
  String get waitingForHost;

  /// No description provided for @errorNotGuessingPlayer.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ Kẻ Giả Mạo bị loại mới được đoán từ khóa.'**
  String get errorNotGuessingPlayer;

  /// No description provided for @errorInvalidGuessChoice.
  ///
  /// In vi, this message translates to:
  /// **'Lựa chọn này không hợp lệ.'**
  String get errorInvalidGuessChoice;

  /// No description provided for @errorFinalGuessSubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Câu trả lời cuối đã được chốt.'**
  String get errorFinalGuessSubmitted;

  /// No description provided for @errorFinalGuessExpired.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian đoán từ khóa đã hết.'**
  String get errorFinalGuessExpired;

  /// No description provided for @watchAdCoins.
  ///
  /// In vi, this message translates to:
  /// **'XEM QUẢNG CÁO +50 XU'**
  String get watchAdCoins;

  /// No description provided for @rewardedRemaining.
  ///
  /// In vi, this message translates to:
  /// **'Còn {remaining}/{maximum} lượt hôm nay'**
  String rewardedRemaining(int remaining, int maximum);

  /// No description provided for @removeAds.
  ///
  /// In vi, this message translates to:
  /// **'GỠ QUẢNG CÁO'**
  String get removeAds;

  /// No description provided for @alreadyOwned.
  ///
  /// In vi, this message translates to:
  /// **'ĐÃ SỞ HỮU'**
  String get alreadyOwned;

  /// No description provided for @storeUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Cửa hàng hiện không khả dụng'**
  String get storeUnavailable;

  /// No description provided for @buy.
  ///
  /// In vi, this message translates to:
  /// **'MUA'**
  String get buy;

  /// No description provided for @restorePurchases.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục giao dịch'**
  String get restorePurchases;

  /// No description provided for @rewardVerificationPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang xác minh phần thưởng. Số xu sẽ cập nhật sau khi máy chủ xác nhận.'**
  String get rewardVerificationPending;

  /// No description provided for @adClosedEarly.
  ///
  /// In vi, this message translates to:
  /// **'Quảng cáo đã đóng trước khi hoàn tất.'**
  String get adClosedEarly;

  /// No description provided for @adUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Hiện chưa có quảng cáo phù hợp.'**
  String get adUnavailable;

  /// No description provided for @adFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hiển thị quảng cáo.'**
  String get adFailed;

  /// No description provided for @purchaseVerificationPending.
  ///
  /// In vi, this message translates to:
  /// **'Giao dịch đang được xác minh.'**
  String get purchaseVerificationPending;

  /// No description provided for @purchaseCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã hủy giao dịch.'**
  String get purchaseCancelled;

  /// No description provided for @purchaseFailed.
  ///
  /// In vi, this message translates to:
  /// **'Giao dịch không thành công.'**
  String get purchaseFailed;

  /// No description provided for @restoreVerificationPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang xác minh giao dịch đã khôi phục.'**
  String get restoreVerificationPending;

  /// No description provided for @nothingToRestore.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy giao dịch để khôi phục.'**
  String get nothingToRestore;

  /// No description provided for @restoreFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể khôi phục giao dịch.'**
  String get restoreFailed;

  /// No description provided for @continueAsGuest.
  ///
  /// In vi, this message translates to:
  /// **'TIẾP TỤC VỚI TƯ CÁCH KHÁCH'**
  String get continueAsGuest;

  /// No description provided for @googleAccount.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản Google'**
  String get googleAccount;

  /// No description provided for @guestAccount.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản khách — kết nối Google để bảo vệ tiến trình.'**
  String get guestAccount;

  /// No description provided for @googleConnected.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết nối Google'**
  String get googleConnected;

  /// No description provided for @connectGoogle.
  ///
  /// In vi, this message translates to:
  /// **'KẾT NỐI TÀI KHOẢN GOOGLE'**
  String get connectGoogle;

  /// No description provided for @signInExistingGoogle.
  ///
  /// In vi, this message translates to:
  /// **'ĐĂNG NHẬP TÀI KHOẢN GOOGLE ĐÃ CÓ'**
  String get signInExistingGoogle;

  /// No description provided for @returningGoogleWarning.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này sẽ chuyển sang tài khoản Google đã chọn. Dữ liệu khách hiện tại vẫn thuộc tài khoản khách và sẽ không được gộp hay chuyển giao.'**
  String get returningGoogleWarning;

  /// No description provided for @continueAction.
  ///
  /// In vi, this message translates to:
  /// **'TIẾP TỤC'**
  String get continueAction;

  /// No description provided for @googleAuthCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã hủy đăng nhập Google. Tài khoản hiện tại không thay đổi.'**
  String get googleAuthCancelled;

  /// No description provided for @googleAuthFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể hoàn tất xác thực Google. Tài khoản hiện tại không thay đổi.'**
  String get googleAuthFailed;

  /// No description provided for @googleAccountConflict.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản Google này đã thuộc về người chơi khác. Không tài khoản hay tiến trình nào bị thay đổi.'**
  String get googleAccountConflict;

  /// No description provided for @googleIdentityChanged.
  ///
  /// In vi, this message translates to:
  /// **'Đã dừng liên kết vì danh tính người chơi thay đổi ngoài dự kiến.'**
  String get googleIdentityChanged;

  /// No description provided for @adsPrivacyOptions.
  ///
  /// In vi, this message translates to:
  /// **'Lựa chọn quyền riêng tư quảng cáo'**
  String get adsPrivacyOptions;

  /// No description provided for @wordDifficulty.
  ///
  /// In vi, this message translates to:
  /// **'Độ khó của từ'**
  String get wordDifficulty;

  /// No description provided for @randomDifficulty.
  ///
  /// In vi, this message translates to:
  /// **'Ngẫu nhiên'**
  String get randomDifficulty;

  /// No description provided for @difficultyEasy.
  ///
  /// In vi, this message translates to:
  /// **'Dễ'**
  String get difficultyEasy;

  /// No description provided for @difficultyMedium.
  ///
  /// In vi, this message translates to:
  /// **'Vừa'**
  String get difficultyMedium;

  /// No description provided for @difficultyHard.
  ///
  /// In vi, this message translates to:
  /// **'Khó'**
  String get difficultyHard;

  /// No description provided for @contentLoadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được chủ đề. Vui lòng thử lại.'**
  String get contentLoadFailed;

  /// No description provided for @retryContent.
  ///
  /// In vi, this message translates to:
  /// **'Tải lại chủ đề'**
  String get retryContent;

  /// No description provided for @errorWordContentUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đủ từ cho lựa chọn này. Chủ phòng hãy đổi chủ đề hoặc độ khó.'**
  String get errorWordContentUnavailable;

  /// No description provided for @roomInvitation.
  ///
  /// In vi, this message translates to:
  /// **'Vào chơi AI LÀ KẺ GIẢ MẠO? cùng tôi! Mã phòng: {code}. Mở ứng dụng và nhập mã để tham gia.'**
  String roomInvitation(String code);

  /// No description provided for @copyRoomCode.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép mã phòng'**
  String get copyRoomCode;

  /// No description provided for @shareRoomCode.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ mã phòng'**
  String get shareRoomCode;

  /// No description provided for @roomCodeCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép mã phòng'**
  String get roomCodeCopied;

  /// No description provided for @roomInvitationFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể sao chép hoặc chia sẻ. Hãy thử lại.'**
  String get roomInvitationFailed;

  /// No description provided for @staleRoomSettings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt phòng đã thay đổi. Tải lại cài đặt trước khi lưu.'**
  String get staleRoomSettings;

  /// No description provided for @reloadRoomSettings.
  ///
  /// In vi, this message translates to:
  /// **'Tải lại cài đặt'**
  String get reloadRoomSettings;

  /// No description provided for @hostActionRequired.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ chủ phòng mới thực hiện được thao tác này.'**
  String get hostActionRequired;

  /// No description provided for @playersNotReady.
  ///
  /// In vi, this message translates to:
  /// **'Chờ các thành viên sẵn sàng rồi thử lại.'**
  String get playersNotReady;

  /// No description provided for @leaveRoomConfirmation.
  ///
  /// In vi, this message translates to:
  /// **'Bạn muốn rời phòng này?'**
  String get leaveRoomConfirmation;

  /// No description provided for @leaveRoomExplanation.
  ///
  /// In vi, this message translates to:
  /// **'Bạn sẽ trở về màn hình chính nếu máy chủ chấp nhận yêu cầu rời phòng.'**
  String get leaveRoomExplanation;

  /// No description provided for @playerWon.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã thắng ván này!'**
  String get playerWon;

  /// No description provided for @playerLost.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã thua ván này.'**
  String get playerLost;

  /// No description provided for @resultNormalRole.
  ///
  /// In vi, this message translates to:
  /// **'Người thường'**
  String get resultNormalRole;

  /// No description provided for @resultImpostorRole.
  ///
  /// In vi, this message translates to:
  /// **'Kẻ giả mạo'**
  String get resultImpostorRole;

  /// No description provided for @resultVoteCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} phiếu'**
  String resultVoteCount(int count);

  /// No description provided for @inventory.
  ///
  /// In vi, this message translates to:
  /// **'Bộ sưu tập'**
  String get inventory;

  /// No description provided for @coinHistory.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử coins'**
  String get coinHistory;

  /// No description provided for @cosmeticAvatar.
  ///
  /// In vi, this message translates to:
  /// **'Avatar'**
  String get cosmeticAvatar;

  /// No description provided for @cosmeticFrame.
  ///
  /// In vi, this message translates to:
  /// **'Khung avatar'**
  String get cosmeticFrame;

  /// No description provided for @cosmeticTitle.
  ///
  /// In vi, this message translates to:
  /// **'Danh hiệu'**
  String get cosmeticTitle;

  /// No description provided for @economyInsufficient.
  ///
  /// In vi, this message translates to:
  /// **'Không đủ coins. Bạn có thể quay lại hồ sơ để xem quảng cáo nhận thưởng.'**
  String get economyInsufficient;

  /// No description provided for @economyNotOwned.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa sở hữu vật phẩm này.'**
  String get economyNotOwned;

  /// No description provided for @economyUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Vật phẩm hoặc cửa hàng hiện không khả dụng. Hãy tải lại.'**
  String get economyUnavailable;

  /// No description provided for @economyConflict.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu mua không khớp. Hãy mở lại cửa hàng và kiểm tra bộ sưu tập.'**
  String get economyConflict;

  /// No description provided for @economyFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác nhận được thao tác. Tải lại để kiểm tra; thử mua lại không trừ tiền hai lần.'**
  String get economyFailed;

  /// No description provided for @economyEarnCoins.
  ///
  /// In vi, this message translates to:
  /// **'Đến hồ sơ nhận thưởng'**
  String get economyEarnCoins;

  /// No description provided for @coinOpening.
  ///
  /// In vi, this message translates to:
  /// **'Số dư mở đầu'**
  String get coinOpening;

  /// No description provided for @coinMatch.
  ///
  /// In vi, this message translates to:
  /// **'Thưởng trận đấu'**
  String get coinMatch;

  /// No description provided for @coinAd.
  ///
  /// In vi, this message translates to:
  /// **'Thưởng quảng cáo đã xác minh'**
  String get coinAd;

  /// No description provided for @coinPurchase.
  ///
  /// In vi, this message translates to:
  /// **'Mua cosmetic'**
  String get coinPurchase;

  /// No description provided for @coinAdjustment.
  ///
  /// In vi, this message translates to:
  /// **'Điều chỉnh số dư'**
  String get coinAdjustment;

  /// No description provided for @coinHistoryEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có giao dịch.'**
  String get coinHistoryEmpty;

  /// No description provided for @cosmeticDefault.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục mặc định cho mục này'**
  String get cosmeticDefault;

  /// No description provided for @inventoryEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có vật phẩm trong mục này.'**
  String get inventoryEmpty;

  /// No description provided for @cosmeticFree.
  ///
  /// In vi, this message translates to:
  /// **'Miễn phí'**
  String get cosmeticFree;

  /// No description provided for @cosmeticEquipped.
  ///
  /// In vi, this message translates to:
  /// **'Đang sử dụng'**
  String get cosmeticEquipped;

  /// No description provided for @cosmeticEquip.
  ///
  /// In vi, this message translates to:
  /// **'Sử dụng'**
  String get cosmeticEquip;

  /// No description provided for @cosmeticPurchaseTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận mua'**
  String get cosmeticPurchaseTitle;

  /// No description provided for @cosmeticPurchaseConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Mua {name} với giá niêm yết {price} coins? Giá được máy chủ kiểm tra khi xử lý. Vật phẩm chỉ để trang trí.'**
  String cosmeticPurchaseConfirm(String name, int price);

  /// No description provided for @cosmeticPurchased.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ đã xác nhận vật phẩm trong bộ sưu tập.'**
  String get cosmeticPurchased;

  /// No description provided for @totalXp.
  ///
  /// In vi, this message translates to:
  /// **'Tổng XP: {amount}'**
  String totalXp(int amount);

  /// No description provided for @remainingXp.
  ///
  /// In vi, this message translates to:
  /// **'Còn {amount} XP để lên cấp'**
  String remainingXp(int amount);

  /// No description provided for @gamesLost.
  ///
  /// In vi, this message translates to:
  /// **'Trận thua'**
  String get gamesLost;

  /// No description provided for @socialSection.
  ///
  /// In vi, this message translates to:
  /// **'{value, select, friends{Bạn bè} incoming{Lời mời kết bạn nhận được} outgoing{Lời mời kết bạn đã gửi} discover{Tìm người chơi} blocked{Người chơi đã chặn} invitations{Lời mời phòng} notifications{Thông báo} achievements{Thành tựu} leaderboard{Bảng xếp hạng} privacy{Quyền riêng tư} global{Toàn cầu} xp{Tổng XP} wins{Số trận thắng} rate{Tỷ lệ thắng} other{Xã hội}}'**
  String socialSection(String value);

  /// No description provided for @socialAction.
  ///
  /// In vi, this message translates to:
  /// **'{value, select, request{Kết bạn} accept{Chấp nhận} decline{Từ chối} cancel{Hủy} remove{Xóa bạn} block{Chặn} unblock{Bỏ chặn} invite{Mời vào phòng} pending{Đang chờ} accepted{Đã chấp nhận} declined{Đã từ chối} cancelled{Đã hủy} expired{Đã hết hạn} friend_request{Lời mời kết bạn mới} friend_accepted{Lời mời kết bạn đã được chấp nhận} room_invite{Lời mời phòng mới} achievement{Đã mở khóa thành tựu} allow_requests{Cho phép lời mời kết bạn} allow_invites{Cho phép bạn bè mời vào phòng} global_board{Xuất hiện trên bảng xếp hạng toàn cầu} friends_board{Xuất hiện trên bảng xếp hạng bạn bè} other{Xã hội}}'**
  String socialAction(String value);

  /// No description provided for @socialError.
  ///
  /// In vi, this message translates to:
  /// **'{value, select, social_rate_limit{Đã đạt giới hạn thao tác hôm nay. Hãy thử lại vào ngày UTC tiếp theo.} social_limit{Đã đạt giới hạn bạn bè hoặc lời mời đang chờ.} player_unavailable{Không thể tương tác với người chơi này.} social_not_allowed{Thao tác không còn khả dụng. Hãy tải lại.} invitation_unavailable{Lời mời phòng không còn khả dụng.} invitation_expired{Lời mời đã hết hạn.} invitation_cooldown{Vui lòng chờ trước khi mời lại người bạn này.} already_in_another_room{Bạn đang ở phòng khác. Hãy chủ động rời phòng theo quy tắc hiện tại trước khi nhận lời mời.} room_full{Phòng đã đầy. Lời mời không giữ chỗ.} room_closed{Phòng không còn chờ người chơi.} network{Không thể kết nối. Vui lòng thử lại.} other{Không thể hoàn tất. Vui lòng thử lại.}}'**
  String socialError(String value);

  /// No description provided for @socialTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn bè & thành tựu'**
  String get socialTitle;

  /// No description provided for @socialInviteFriend.
  ///
  /// In vi, this message translates to:
  /// **'Mời bạn bè'**
  String get socialInviteFriend;

  /// No description provided for @socialCode.
  ///
  /// In vi, this message translates to:
  /// **'Mã người chơi'**
  String get socialCode;

  /// No description provided for @socialCopy.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép mã'**
  String get socialCopy;

  /// No description provided for @socialShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ mã'**
  String get socialShare;

  /// No description provided for @socialCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép mã người chơi'**
  String get socialCopied;

  /// No description provided for @socialEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có dữ liệu được phép hiển thị. Kiểm tra bộ lọc và quyền riêng tư.'**
  String get socialEmpty;

  /// No description provided for @socialReadAll.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu tất cả đã đọc'**
  String get socialReadAll;

  /// No description provided for @socialPrivacyHint.
  ///
  /// In vi, this message translates to:
  /// **'Bạn kiểm soát từng lựa chọn. Chặn không đẩy người chơi khỏi phòng đang tham gia.'**
  String get socialPrivacyHint;

  /// No description provided for @socialCodeHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập đúng mã gồm 8 chữ cái hoặc chữ số'**
  String get socialCodeHint;

  /// No description provided for @socialSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý. Xem danh sách lời mời để kiểm tra trạng thái.'**
  String get socialSent;

  /// No description provided for @socialUnlocked.
  ///
  /// In vi, this message translates to:
  /// **'Đã mở khóa'**
  String get socialUnlocked;

  /// No description provided for @socialLocked.
  ///
  /// In vi, this message translates to:
  /// **'Chưa mở khóa'**
  String get socialLocked;

  /// No description provided for @socialInviteHint.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời không giữ chỗ. Quyền nhận lời mời được kiểm tra lại khi tham gia.'**
  String get socialInviteHint;

  /// No description provided for @socialOwnRank.
  ///
  /// In vi, this message translates to:
  /// **'Hạng của bạn: {rank}'**
  String socialOwnRank(int rank);

  /// No description provided for @socialConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận {action}?'**
  String socialConfirm(String action);

  /// No description provided for @socialShareText.
  ///
  /// In vi, this message translates to:
  /// **'Kết bạn với tôi trong AI LÀ KẺ GIẢ MẠO? Mã người chơi: {code}'**
  String socialShareText(String code);

  /// No description provided for @socialMinimumGames.
  ///
  /// In vi, this message translates to:
  /// **'Tỷ lệ thắng chỉ xếp hạng sau ít nhất {count} trận.'**
  String socialMinimumGames(int count);

  /// No description provided for @economyPriceChanged.
  ///
  /// In vi, this message translates to:
  /// **'Giá đã thay đổi. Xem giá mới và xác nhận lại trước khi mua.'**
  String get economyPriceChanged;

  /// No description provided for @economyFeatured.
  ///
  /// In vi, this message translates to:
  /// **'Nổi bật'**
  String get economyFeatured;

  /// No description provided for @reportPlayer.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo người chơi'**
  String get reportPlayer;

  /// No description provided for @reportPlayers.
  ///
  /// In vi, this message translates to:
  /// **'Người chơi cùng phòng / trận gần đây'**
  String get reportPlayers;

  /// No description provided for @myReports.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo của tôi'**
  String get myReports;

  /// No description provided for @reportDescription.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả (không bắt buộc)'**
  String get reportDescription;

  /// No description provided for @reportPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo riêng tư cho đội kiểm duyệt. Không tự động phạt hoặc kết thúc ván.'**
  String get reportPrivacy;

  /// No description provided for @reportSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã ghi nhận báo cáo.'**
  String get reportSent;

  /// No description provided for @announcementsRetry.
  ///
  /// In vi, this message translates to:
  /// **'Tải lại thông báo hệ thống'**
  String get announcementsRetry;

  /// No description provided for @reportCategory.
  ///
  /// In vi, this message translates to:
  /// **'{value, select, name{Tên không phù hợp} harassment{Quấy rối} cheating{Nghi gian lận} spam{Spam} other{Khác} other{Không thể hoàn tất. Hãy thử lại.}}'**
  String reportCategory(String value);

  /// No description provided for @reportStatus.
  ///
  /// In vi, this message translates to:
  /// **'{value, select, pending{Chờ xử lý} under_review{Đang xem xét} resolved{Đã xử lý} dismissed{Đã đóng} other{Không thể hoàn tất. Hãy thử lại.}}'**
  String reportStatus(String value);

  /// No description provided for @reportError.
  ///
  /// In vi, this message translates to:
  /// **'{value, select, report_rate_limit{Đã đạt giới hạn báo cáo hôm nay.} report_unavailable{Không có ngữ cảnh hợp lệ để báo cáo người chơi này.} invalid_report{Vui lòng kiểm tra nội dung báo cáo.} other{Không thể hoàn tất. Hãy thử lại.}}'**
  String reportError(String value);

  /// No description provided for @helpTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cách chơi'**
  String get helpTitle;

  /// No description provided for @introTitle.
  ///
  /// In vi, this message translates to:
  /// **'Một bí mật. Ai đang giả vờ?'**
  String get introTitle;

  /// No description provided for @introStart.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá cách chơi'**
  String get introStart;

  /// No description provided for @skipIntro.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua'**
  String get skipIntro;

  /// No description provided for @nextStep.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp theo'**
  String get nextStep;

  /// No description provided for @previousStep.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get previousStep;

  /// No description provided for @finishIntro.
  ///
  /// In vi, this message translates to:
  /// **'Sẵn sàng chơi'**
  String get finishIntro;

  /// No description provided for @presentationSettings.
  ///
  /// In vi, this message translates to:
  /// **'Trải nghiệm trên thiết bị'**
  String get presentationSettings;

  /// No description provided for @languageSetting.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get languageSetting;

  /// No description provided for @soundSetting.
  ///
  /// In vi, this message translates to:
  /// **'Hiệu ứng âm thanh'**
  String get soundSetting;

  /// No description provided for @soundPlaceholder.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có bộ âm thanh được duyệt. Ứng dụng hiện giữ im lặng.'**
  String get soundPlaceholder;

  /// No description provided for @hapticSetting.
  ///
  /// In vi, this message translates to:
  /// **'Phản hồi rung nhẹ'**
  String get hapticSetting;

  /// No description provided for @motionSetting.
  ///
  /// In vi, this message translates to:
  /// **'Giảm chuyển động'**
  String get motionSetting;

  /// No description provided for @motionHint.
  ///
  /// In vi, this message translates to:
  /// **'Đồng thời tôn trọng cài đặt trợ năng của thiết bị.'**
  String get motionHint;

  /// No description provided for @preferenceSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu được tùy chọn trên thiết bị. Hãy thử lại.'**
  String get preferenceSaveError;

  /// No description provided for @privacyAndPurchases.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư và giao dịch'**
  String get privacyAndPurchases;

  /// No description provided for @privacyPurchaseHint.
  ///
  /// In vi, this message translates to:
  /// **'Mở hồ sơ để dùng tùy chọn quyền riêng tư quảng cáo, Remove Ads và khôi phục giao dịch hiện có.'**
  String get privacyPurchaseHint;

  /// No description provided for @socialPrivacyShortcut.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư xã hội'**
  String get socialPrivacyShortcut;

  /// No description provided for @appVersionLabel.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản'**
  String get appVersionLabel;

  /// No description provided for @revealAccessible.
  ///
  /// In vi, this message translates to:
  /// **'Chạm để xem vai trò riêng'**
  String get revealAccessible;

  /// No description provided for @rolePrivateHint.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ xem khi màn hình không bị người khác nhìn thấy.'**
  String get rolePrivateHint;

  /// No description provided for @phaseClueHelp.
  ///
  /// In vi, this message translates to:
  /// **'Đến lượt bạn, nhập gợi ý liên quan đến từ bí mật nhưng đừng nói thẳng từ đó.'**
  String get phaseClueHelp;

  /// No description provided for @phaseDiscussionHelp.
  ///
  /// In vi, this message translates to:
  /// **'So sánh các gợi ý và trao đổi cùng nhóm trước khi bỏ phiếu.'**
  String get phaseDiscussionHelp;

  /// No description provided for @phaseVotingHelp.
  ///
  /// In vi, this message translates to:
  /// **'Chọn người bạn nghi ngờ rồi xác nhận. Bạn không thể tự bỏ phiếu cho mình.'**
  String get phaseVotingHelp;

  /// No description provided for @phaseGuessHelp.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ người được chỉ định mới chọn một trong bốn đáp án. Xác nhận trước khi hết giờ.'**
  String get phaseGuessHelp;

  /// No description provided for @phaseResultHelp.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả và phần thưởng bên dưới đã được máy chủ xác nhận. Chủ phòng có thể cho cả nhóm chơi tiếp.'**
  String get phaseResultHelp;

  /// No description provided for @remainingTimeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian còn lại'**
  String get remainingTimeLabel;

  /// No description provided for @lobbyReadyHint.
  ///
  /// In vi, this message translates to:
  /// **'Chủ phòng bắt đầu khi đủ người và các thành viên đã sẵn sàng. Thay đổi thiết lập sẽ cần sẵn sàng lại.'**
  String get lobbyReadyHint;

  /// No description provided for @selectedChoice.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn'**
  String get selectedChoice;

  /// No description provided for @chooseAction.
  ///
  /// In vi, this message translates to:
  /// **'Chọn'**
  String get chooseAction;

  /// No description provided for @loadingPresentation.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải dữ liệu…'**
  String get loadingPresentation;

  /// No description provided for @helpStepTitle.
  ///
  /// In vi, this message translates to:
  /// **'{step, select, 0{Mời bạn bè vào phòng} 1{Giữ kín vai trò} 2{Gợi ý và thảo luận} 3{Bỏ phiếu và đoán cuối} 4{Kết quả và chơi tiếp} other{Kết quả và chơi tiếp}}'**
  String helpStepTitle(String step);

  /// No description provided for @helpStepBody.
  ///
  /// In vi, this message translates to:
  /// **'{step, select, 0{Tạo phòng riêng và chia sẻ mã, hoặc nhập mã của bạn bè để tham gia. Chủ phòng chọn thiết lập. Thành viên sẵn sàng trước khi bắt đầu.} 1{Người thường biết từ bí mật. Kẻ giả mạo không biết từ và phải hòa vào nhóm. Chỉ xem vai trò của mình; không để lộ màn hình.} 2{Lần lượt gửi gợi ý ngắn mà không nói thẳng từ bí mật. Sau vòng gợi ý, cả nhóm thảo luận để tìm người đáng nghi. Đồng hồ dùng thời hạn từ máy chủ.} 3{Không tự bỏ phiếu cho mình. Nếu hòa ở vòng đầu, nhóm bỏ phiếu lại giữa những người hòa. Nếu vòng hai vẫn hòa, máy chủ chọn ngẫu nhiên trong nhóm hòa. Nếu loại người thường, phe giả mạo thắng. Nếu loại kẻ giả mạo, người đó có cơ hội chọn từ đúng trong bốn đáp án: đúng thì phe giả mạo thắng; sai hoặc hết giờ thì phe thường thắng.} 4{Xem vai trò được công bố, kết quả và coins/XP đã xác nhận. Chủ phòng chọn Chơi lại để đưa nhóm về phòng chờ. Bạn cũng có thể rời phòng sau khi xác nhận.} other{Xem vai trò được công bố, kết quả và coins/XP đã xác nhận. Chủ phòng chọn Chơi lại để đưa nhóm về phòng chờ. Bạn cũng có thể rời phòng sau khi xác nhận.}}'**
  String helpStepBody(String step);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
