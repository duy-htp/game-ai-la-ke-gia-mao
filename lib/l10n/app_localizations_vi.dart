// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get gameTitle => 'AI LÀ KẺ GIẢ MẠO?';

  @override
  String get gameTagline => 'Đọc vị bạn bè. Giữ kín bí mật.';

  @override
  String get createRoom => 'TẠO PHÒNG';

  @override
  String get joinRoom => 'VÀO PHÒNG';

  @override
  String get profile => 'Hồ sơ';

  @override
  String get shop => 'Cửa hàng';

  @override
  String get settings => 'Cài đặt';

  @override
  String get comingSoon => 'Tính năng sẽ có trong cột mốc tiếp theo.';

  @override
  String get developmentEnvironment => 'BẢN PHÁT TRIỂN';

  @override
  String get stagingEnvironment => 'BẢN KIỂM THỬ';

  @override
  String get identityMarkLabel => 'Biểu tượng chiếc mặt nạ bí ẩn';

  @override
  String get authInitializing => 'Đang khôi phục người chơi…';

  @override
  String get retry => 'THỬ LẠI';

  @override
  String get chooseYourName => 'CHỌN TÊN CỦA BẠN';

  @override
  String get displayName => 'Tên hiển thị';

  @override
  String get usernameHint => 'Ví dụ: Dũng';

  @override
  String get chooseAvatar => 'CHỌN NHÂN VẬT';

  @override
  String get startPlaying => 'BẮT ĐẦU CHƠI';

  @override
  String avatarOption(int number) {
    return 'Nhân vật $number';
  }

  @override
  String playerLevel(int level) {
    return 'Cấp $level';
  }

  @override
  String coinBalance(int coins) {
    return 'Số dư $coins xu';
  }

  @override
  String get errorNetworkUnavailable =>
      'Không có kết nối mạng. Vui lòng thử lại.';

  @override
  String get errorSessionExpired =>
      'Phiên đăng nhập đã hết hạn. Vui lòng bắt đầu lại.';

  @override
  String get errorUnexpected => 'Đã xảy ra lỗi. Vui lòng thử lại.';

  @override
  String get errorConfiguration =>
      'Ứng dụng chưa được cấu hình kết nối máy chủ.';

  @override
  String get errorAuthInitialization => 'Không thể khởi tạo phiên người chơi.';

  @override
  String get errorAnonymousSignIn =>
      'Không thể tạo phiên khách. Vui lòng thử lại.';

  @override
  String get errorProfileLoad => 'Không thể tải hồ sơ. Vui lòng thử lại.';

  @override
  String get errorUsernameBlank => 'Vui lòng nhập tên hiển thị.';

  @override
  String get errorUsernameTooShort => 'Tên phải có ít nhất 2 ký tự.';

  @override
  String get errorUsernameTooLong => 'Tên không được dài quá 20 ký tự.';

  @override
  String get errorUsernameInvalidCharacters =>
      'Tên chứa ký tự không được hỗ trợ.';

  @override
  String get errorInvalidAvatar => 'Vui lòng chọn một nhân vật hợp lệ.';

  @override
  String get errorProfileCreation => 'Không thể tạo hồ sơ. Vui lòng thử lại.';

  @override
  String get gameType => 'Trò chơi';

  @override
  String get maximumPlayers => 'Số người tối đa';

  @override
  String get create => 'TẠO PHÒNG';

  @override
  String get join => 'VÀO PHÒNG';

  @override
  String get cancel => 'HỦY';

  @override
  String get enterRoomCode => 'NHẬP MÃ PHÒNG';

  @override
  String get roomCode => 'Mã phòng';

  @override
  String get roomCodeHint => 'Nhập mã gồm 6 ký tự do chủ phòng chia sẻ.';

  @override
  String get waitingRoom => 'PHÒNG CHỜ';

  @override
  String get players => 'Người chơi';

  @override
  String get host => 'Chủ phòng';

  @override
  String get leaveRoom => 'RỜI PHÒNG';

  @override
  String get errorRoomInGame =>
      'Không thể rời phòng khi ván chơi đang diễn ra.';

  @override
  String get profileTitle => 'HỒ SƠ';

  @override
  String get editProfile => 'CHỈNH SỬA HỒ SƠ';

  @override
  String get save => 'LƯU';

  @override
  String get statistics => 'THỐNG KÊ';

  @override
  String get gamesPlayed => 'Số ván';

  @override
  String get gamesWon => 'Chiến thắng';

  @override
  String get normalWins => 'Thắng Người Thường';

  @override
  String get impostorWins => 'Thắng Kẻ Giả Mạo';

  @override
  String get correctVotes => 'Bình chọn đúng';

  @override
  String get winRateLabel => 'Tỷ lệ thắng';

  @override
  String winRate(int percent) {
    return 'Tỷ lệ thắng: $percent%';
  }

  @override
  String xpProgress(int current, int required) {
    return '$current / $required XP';
  }

  @override
  String get recentGames => 'LỊCH SỬ GẦN ĐÂY';

  @override
  String get noGameHistory => 'Chưa có ván hoàn thành.';

  @override
  String get historyWin => 'THẮNG';

  @override
  String get historyLoss => 'THUA';

  @override
  String get loadMore => 'TẢI THÊM';

  @override
  String get levelUp => 'LÊN CẤP!';

  @override
  String roomCodeValue(String code) {
    return 'Mã phòng $code';
  }

  @override
  String capacity(int current, int maximum) {
    return '$current/$maximum';
  }

  @override
  String get errorInvalidRoomCode => 'Mã phòng phải gồm đúng 6 ký tự hợp lệ.';

  @override
  String get errorRoomNotFound => 'Không tìm thấy phòng.';

  @override
  String get errorRoomClosed => 'Phòng này đã đóng.';

  @override
  String get errorRoomFull => 'Phòng đã đủ người.';

  @override
  String get errorAlreadyInRoom => 'Bạn đang ở trong một phòng khác.';

  @override
  String get errorUnsupportedGameType => 'Trò chơi này chưa được hỗ trợ.';

  @override
  String get errorInvalidMaxPlayers => 'Số người chơi phải từ 3 đến 10.';

  @override
  String get errorProfileRequired =>
      'Bạn cần hoàn tất hồ sơ trước khi vào phòng.';

  @override
  String get errorNotRoomMember => 'Bạn không còn ở trong phòng này.';

  @override
  String get errorRoomOperation => 'Không thể xử lý phòng. Vui lòng thử lại.';

  @override
  String get online => 'TRỰC TUYẾN';

  @override
  String get reconnecting => 'ĐANG KẾT NỐI LẠI...';

  @override
  String get onlineLower => 'Trực tuyến';

  @override
  String get disconnected => 'Mất kết nối';

  @override
  String get ready => 'SẴN SÀNG';

  @override
  String get notReady => 'CHƯA SẴN SÀNG';

  @override
  String get cancelReady => 'HỦY SẴN SÀNG';

  @override
  String get lobbySettings => 'CÀI ĐẶT PHÒNG';

  @override
  String get impostorCount => 'Số kẻ giả mạo';

  @override
  String get category => 'Chủ đề';

  @override
  String get randomCategory => 'Ngẫu nhiên';

  @override
  String get clueTime => 'Thời gian gợi ý';

  @override
  String get discussionTime => 'Thời gian thảo luận';

  @override
  String get saveSettings => 'LƯU CÀI ĐẶT';

  @override
  String get minimumPlayersRequired => 'Cần ít nhất 3 người chơi';

  @override
  String waitingReadyPlayers(int count) {
    return 'Đang chờ $count người sẵn sàng';
  }

  @override
  String get invalidLobbySettings => 'Cài đặt phòng chưa hợp lệ';

  @override
  String get startGame => 'BẮT ĐẦU';

  @override
  String get startAvailableMilestoneFive => 'BẮT ĐẦU · MILESTONE 5';

  @override
  String get categoryFood => 'Đồ ăn';

  @override
  String get categoryAnimals => 'Động vật';

  @override
  String get categoryPlaces => 'Địa điểm';

  @override
  String get categoryObjects => 'Đồ vật';

  @override
  String get categoryJobs => 'Nghề nghiệp';

  @override
  String get categorySports => 'Thể thao';

  @override
  String get categoryEntertainment => 'Giải trí';

  @override
  String get categoryVietnam => 'Việt Nam';

  @override
  String get categoryFriends => 'Bạn bè';

  @override
  String get categoryRelationships => 'Các mối quan hệ';

  @override
  String get holdToReveal => 'NHẤN GIỮ ĐỂ XEM VAI TRÒ';

  @override
  String get youAreNormal => 'BẠN LÀ NGƯỜI THƯỜNG';

  @override
  String get youAreImpostor => 'BẠN LÀ KẺ GIẢ MẠO';

  @override
  String get secretKeyword => 'TỪ KHÓA';

  @override
  String get impostorHint => 'Hãy quan sát manh mối và tìm ra từ khóa.';

  @override
  String get remembered => 'ĐÃ NHỚ';

  @override
  String get secretHidden => 'Vai trò đang được ẩn';

  @override
  String get errorGameOperation => 'Không thể bắt đầu hoặc tải ván chơi.';

  @override
  String get errorSecretUnavailable =>
      'Không thể tải vai trò bí mật. Vui lòng thử lại.';

  @override
  String get clueRound => 'VÒNG MANH MỐI';

  @override
  String get yourClueTurn => 'ĐẾN LƯỢT BẠN';

  @override
  String waitingForClue(String username) {
    return 'Đang chờ $username đưa manh mối...';
  }

  @override
  String get clueHint => 'Nhập manh mối (tối đa 80 ký tự)';

  @override
  String get submitClue => 'GỬI MANH MỐI';

  @override
  String get submittedClues => 'Các manh mối';

  @override
  String get noClueSubmitted => 'Không đưa ra manh mối';

  @override
  String get discussion => 'THẢO LUẬN';

  @override
  String get votingWillFollow =>
      'Bình chọn sẽ được triển khai ở milestone tiếp theo.';

  @override
  String get errorInvalidClue =>
      'Manh mối không hợp lệ. Hãy chọn manh mối khác.';

  @override
  String get errorNotCurrentTurn => 'Chưa đến lượt của bạn.';

  @override
  String get errorTurnExpired => 'Thời gian đưa manh mối đã hết.';

  @override
  String get errorClueAlreadySubmitted => 'Lượt này đã có manh mối.';

  @override
  String get readyToVote => 'SẴN SÀNG BỎ PHIẾU';

  @override
  String get cancelVoteReady => 'HỦY SẴN SÀNG';

  @override
  String get readyToVoteStatus => 'Sẵn sàng bỏ phiếu';

  @override
  String get discussingStatus => 'Đang thảo luận';

  @override
  String get votingTitle => 'BỎ PHIẾU';

  @override
  String get revoteTitle => 'BỎ PHIẾU LẠI · VÒNG 2';

  @override
  String votesSubmitted(int submitted, int total) {
    return 'Đã bỏ $submitted/$total phiếu';
  }

  @override
  String get confirmVoteTitle => 'Xác nhận bỏ phiếu';

  @override
  String confirmVoteFor(String username) {
    return 'Bạn muốn bỏ phiếu cho $username?';
  }

  @override
  String get confirmVote => 'XÁC NHẬN';

  @override
  String get voteSubmitted => 'Đã bỏ phiếu';

  @override
  String get waitingForVotes => 'Đang chờ những người chơi còn lại...';

  @override
  String get voteResultTitle => 'KẾT QUẢ BỎ PHIẾU';

  @override
  String get voteTie => 'HÒA PHIẾU';

  @override
  String get randomTieBreak => 'Hòa phiếu — hệ thống đã chọn ngẫu nhiên.';

  @override
  String eliminatedPlayer(String username) {
    return 'Người bị loại: $username';
  }

  @override
  String get errorInvalidVoteTarget => 'Không thể bỏ phiếu cho người chơi này.';

  @override
  String get errorSelfVote => 'Bạn không thể bỏ phiếu cho chính mình.';

  @override
  String get errorVoteAlreadySubmitted =>
      'Phiếu của bạn trong vòng này đã được chốt.';

  @override
  String get errorVoteExpired => 'Thời gian bỏ phiếu đã hết.';

  @override
  String get finalGuessTitle => 'ĐOÁN TỪ KHÓA';

  @override
  String get chooseKeyword => 'Chọn từ khóa bí mật';

  @override
  String waitingForFinalGuess(String username) {
    return '$username đang đoán từ khóa...';
  }

  @override
  String get finalGuessConfirmTitle => 'Câu trả lời cuối';

  @override
  String finalGuessConfirm(String choice) {
    return 'Bạn chắc chắn chọn $choice?';
  }

  @override
  String get gameResultTitle => 'KẾT QUẢ VÁN CHƠI';

  @override
  String get normalTeamWins => 'NGƯỜI THƯỜNG CHIẾN THẮNG!';

  @override
  String get impostorTeamWins => 'KẺ GIẢ MẠO CHIẾN THẮNG!';

  @override
  String resultKeyword(String keyword) {
    return 'Từ khóa: $keyword';
  }

  @override
  String get resultReasonNormalEliminated => 'Một Người Thường đã bị loại.';

  @override
  String get resultReasonGuessCorrect => 'Kẻ Giả Mạo đã đoán đúng từ khóa.';

  @override
  String get resultReasonGuessWrong => 'Kẻ Giả Mạo đã đoán sai từ khóa.';

  @override
  String get resultReasonGuessTimeout => 'Kẻ Giả Mạo đã hết thời gian.';

  @override
  String xpGained(int xp) {
    return '+$xp XP';
  }

  @override
  String coinsGained(int coins) {
    return '+$coins xu';
  }

  @override
  String newTotals(int level, int xp, int coins) {
    return 'Cấp $level · $xp XP · $coins xu';
  }

  @override
  String get playAgain => 'CHƠI LẠI';

  @override
  String get connectionLost =>
      'MẤT KẾT NỐI — HÃY THỬ LẠI NẾU KHÔNG TỰ KHÔI PHỤC';

  @override
  String get waitingForHost => 'Đang chờ chủ phòng...';

  @override
  String get errorNotGuessingPlayer =>
      'Chỉ Kẻ Giả Mạo bị loại mới được đoán từ khóa.';

  @override
  String get errorInvalidGuessChoice => 'Lựa chọn này không hợp lệ.';

  @override
  String get errorFinalGuessSubmitted => 'Câu trả lời cuối đã được chốt.';

  @override
  String get errorFinalGuessExpired => 'Thời gian đoán từ khóa đã hết.';

  @override
  String get watchAdCoins => 'XEM QUẢNG CÁO +50 XU';

  @override
  String rewardedRemaining(int remaining, int maximum) {
    return 'Còn $remaining/$maximum lượt hôm nay';
  }

  @override
  String get removeAds => 'GỠ QUẢNG CÁO';

  @override
  String get alreadyOwned => 'ĐÃ SỞ HỮU';

  @override
  String get storeUnavailable => 'Cửa hàng hiện không khả dụng';

  @override
  String get buy => 'MUA';

  @override
  String get restorePurchases => 'Khôi phục giao dịch';

  @override
  String get rewardVerificationPending =>
      'Đang xác minh phần thưởng. Số xu sẽ cập nhật sau khi máy chủ xác nhận.';

  @override
  String get adClosedEarly => 'Quảng cáo đã đóng trước khi hoàn tất.';

  @override
  String get adUnavailable => 'Hiện chưa có quảng cáo phù hợp.';

  @override
  String get adFailed => 'Không thể hiển thị quảng cáo.';

  @override
  String get purchaseVerificationPending => 'Giao dịch đang được xác minh.';

  @override
  String get purchaseCancelled => 'Bạn đã hủy giao dịch.';

  @override
  String get purchaseFailed => 'Giao dịch không thành công.';

  @override
  String get restoreVerificationPending =>
      'Đang xác minh giao dịch đã khôi phục.';

  @override
  String get nothingToRestore => 'Không tìm thấy giao dịch để khôi phục.';

  @override
  String get restoreFailed => 'Không thể khôi phục giao dịch.';

  @override
  String get continueAsGuest => 'TIẾP TỤC VỚI TƯ CÁCH KHÁCH';

  @override
  String get googleAccount => 'Tài khoản Google';

  @override
  String get guestAccount =>
      'Tài khoản khách — kết nối Google để bảo vệ tiến trình.';

  @override
  String get googleConnected => 'Đã kết nối Google';

  @override
  String get connectGoogle => 'KẾT NỐI TÀI KHOẢN GOOGLE';

  @override
  String get signInExistingGoogle => 'ĐĂNG NHẬP TÀI KHOẢN GOOGLE ĐÃ CÓ';

  @override
  String get returningGoogleWarning =>
      'Thao tác này sẽ chuyển sang tài khoản Google đã chọn. Dữ liệu khách hiện tại vẫn thuộc tài khoản khách và sẽ không được gộp hay chuyển giao.';

  @override
  String get continueAction => 'TIẾP TỤC';

  @override
  String get googleAuthCancelled =>
      'Bạn đã hủy đăng nhập Google. Tài khoản hiện tại không thay đổi.';

  @override
  String get googleAuthFailed =>
      'Không thể hoàn tất xác thực Google. Tài khoản hiện tại không thay đổi.';

  @override
  String get googleAccountConflict =>
      'Tài khoản Google này đã thuộc về người chơi khác. Không tài khoản hay tiến trình nào bị thay đổi.';

  @override
  String get googleIdentityChanged =>
      'Đã dừng liên kết vì danh tính người chơi thay đổi ngoài dự kiến.';

  @override
  String get adsPrivacyOptions => 'Lựa chọn quyền riêng tư quảng cáo';

  @override
  String get wordDifficulty => 'Độ khó của từ';

  @override
  String get randomDifficulty => 'Ngẫu nhiên';

  @override
  String get difficultyEasy => 'Dễ';

  @override
  String get difficultyMedium => 'Vừa';

  @override
  String get difficultyHard => 'Khó';

  @override
  String get contentLoadFailed => 'Chưa tải được chủ đề. Vui lòng thử lại.';

  @override
  String get retryContent => 'Tải lại chủ đề';

  @override
  String get errorWordContentUnavailable =>
      'Chưa đủ từ cho lựa chọn này. Chủ phòng hãy đổi chủ đề hoặc độ khó.';

  @override
  String roomInvitation(String code) {
    return 'Vào chơi AI LÀ KẺ GIẢ MẠO? cùng tôi! Mã phòng: $code. Mở ứng dụng và nhập mã để tham gia.';
  }

  @override
  String get copyRoomCode => 'Sao chép mã phòng';

  @override
  String get shareRoomCode => 'Chia sẻ mã phòng';

  @override
  String get roomCodeCopied => 'Đã sao chép mã phòng';

  @override
  String get roomInvitationFailed =>
      'Không thể sao chép hoặc chia sẻ. Hãy thử lại.';

  @override
  String get staleRoomSettings =>
      'Cài đặt phòng đã thay đổi. Tải lại cài đặt trước khi lưu.';

  @override
  String get reloadRoomSettings => 'Tải lại cài đặt';

  @override
  String get hostActionRequired =>
      'Chỉ chủ phòng mới thực hiện được thao tác này.';

  @override
  String get playersNotReady => 'Chờ các thành viên sẵn sàng rồi thử lại.';

  @override
  String get leaveRoomConfirmation => 'Bạn muốn rời phòng này?';

  @override
  String get leaveRoomExplanation =>
      'Bạn sẽ trở về màn hình chính nếu máy chủ chấp nhận yêu cầu rời phòng.';

  @override
  String get playerWon => 'Bạn đã thắng ván này!';

  @override
  String get playerLost => 'Bạn đã thua ván này.';

  @override
  String get resultNormalRole => 'Người thường';

  @override
  String get resultImpostorRole => 'Kẻ giả mạo';

  @override
  String resultVoteCount(int count) {
    return '$count phiếu';
  }

  @override
  String get inventory => 'Bộ sưu tập';

  @override
  String get coinHistory => 'Lịch sử coins';

  @override
  String get cosmeticAvatar => 'Avatar';

  @override
  String get cosmeticFrame => 'Khung avatar';

  @override
  String get cosmeticTitle => 'Danh hiệu';

  @override
  String get economyInsufficient =>
      'Không đủ coins. Bạn có thể quay lại hồ sơ để xem quảng cáo nhận thưởng.';

  @override
  String get economyNotOwned => 'Bạn chưa sở hữu vật phẩm này.';

  @override
  String get economyUnavailable =>
      'Vật phẩm hoặc cửa hàng hiện không khả dụng. Hãy tải lại.';

  @override
  String get economyConflict =>
      'Yêu cầu mua không khớp. Hãy mở lại cửa hàng và kiểm tra bộ sưu tập.';

  @override
  String get economyFailed =>
      'Chưa xác nhận được thao tác. Tải lại để kiểm tra; thử mua lại không trừ tiền hai lần.';

  @override
  String get economyEarnCoins => 'Đến hồ sơ nhận thưởng';

  @override
  String get coinOpening => 'Số dư mở đầu';

  @override
  String get coinMatch => 'Thưởng trận đấu';

  @override
  String get coinAd => 'Thưởng quảng cáo đã xác minh';

  @override
  String get coinPurchase => 'Mua cosmetic';

  @override
  String get coinAdjustment => 'Điều chỉnh số dư';

  @override
  String get coinHistoryEmpty => 'Chưa có giao dịch.';

  @override
  String get cosmeticDefault => 'Khôi phục mặc định cho mục này';

  @override
  String get inventoryEmpty => 'Chưa có vật phẩm trong mục này.';

  @override
  String get cosmeticFree => 'Miễn phí';

  @override
  String get cosmeticEquipped => 'Đang sử dụng';

  @override
  String get cosmeticEquip => 'Sử dụng';

  @override
  String get cosmeticPurchaseTitle => 'Xác nhận mua';

  @override
  String cosmeticPurchaseConfirm(String name, int price) {
    return 'Mua $name với giá niêm yết $price coins? Giá được máy chủ kiểm tra khi xử lý. Vật phẩm chỉ để trang trí.';
  }

  @override
  String get cosmeticPurchased =>
      'Máy chủ đã xác nhận vật phẩm trong bộ sưu tập.';

  @override
  String totalXp(int amount) {
    return 'Tổng XP: $amount';
  }

  @override
  String remainingXp(int amount) {
    return 'Còn $amount XP để lên cấp';
  }

  @override
  String get gamesLost => 'Trận thua';

  @override
  String socialSection(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'friends': 'Bạn bè',
      'incoming': 'Lời mời kết bạn nhận được',
      'outgoing': 'Lời mời kết bạn đã gửi',
      'discover': 'Tìm người chơi',
      'blocked': 'Người chơi đã chặn',
      'invitations': 'Lời mời phòng',
      'notifications': 'Thông báo',
      'achievements': 'Thành tựu',
      'leaderboard': 'Bảng xếp hạng',
      'privacy': 'Quyền riêng tư',
      'global': 'Toàn cầu',
      'xp': 'Tổng XP',
      'wins': 'Số trận thắng',
      'rate': 'Tỷ lệ thắng',
      'other': 'Xã hội',
    });
    return '$_temp0';
  }

  @override
  String socialAction(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'request': 'Kết bạn',
      'accept': 'Chấp nhận',
      'decline': 'Từ chối',
      'cancel': 'Hủy',
      'remove': 'Xóa bạn',
      'block': 'Chặn',
      'unblock': 'Bỏ chặn',
      'invite': 'Mời vào phòng',
      'pending': 'Đang chờ',
      'accepted': 'Đã chấp nhận',
      'declined': 'Đã từ chối',
      'cancelled': 'Đã hủy',
      'expired': 'Đã hết hạn',
      'friend_request': 'Lời mời kết bạn mới',
      'friend_accepted': 'Lời mời kết bạn đã được chấp nhận',
      'room_invite': 'Lời mời phòng mới',
      'achievement': 'Đã mở khóa thành tựu',
      'allow_requests': 'Cho phép lời mời kết bạn',
      'allow_invites': 'Cho phép bạn bè mời vào phòng',
      'global_board': 'Xuất hiện trên bảng xếp hạng toàn cầu',
      'friends_board': 'Xuất hiện trên bảng xếp hạng bạn bè',
      'other': 'Xã hội',
    });
    return '$_temp0';
  }

  @override
  String socialError(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'social_rate_limit': 'Đã đạt giới hạn thao tác hôm nay. Hãy thử lại vào ngày UTC tiếp theo.',
      'social_limit': 'Đã đạt giới hạn bạn bè hoặc lời mời đang chờ.',
      'player_unavailable': 'Không thể tương tác với người chơi này.',
      'social_not_allowed': 'Thao tác không còn khả dụng. Hãy tải lại.',
      'invitation_unavailable': 'Lời mời phòng không còn khả dụng.',
      'invitation_expired': 'Lời mời đã hết hạn.',
      'invitation_cooldown': 'Vui lòng chờ trước khi mời lại người bạn này.',
      'already_in_another_room': 'Bạn đang ở phòng khác. Hãy chủ động rời phòng theo quy tắc hiện tại trước khi nhận lời mời.',
      'room_full': 'Phòng đã đầy. Lời mời không giữ chỗ.',
      'room_closed': 'Phòng không còn chờ người chơi.',
      'network': 'Không thể kết nối. Vui lòng thử lại.',
      'other': 'Không thể hoàn tất. Vui lòng thử lại.',
    });
    return '$_temp0';
  }

  @override
  String get socialTitle => 'Bạn bè & thành tựu';

  @override
  String get socialInviteFriend => 'Mời bạn bè';

  @override
  String get socialCode => 'Mã người chơi';

  @override
  String get socialCopy => 'Sao chép mã';

  @override
  String get socialShare => 'Chia sẻ mã';

  @override
  String get socialCopied => 'Đã sao chép mã người chơi';

  @override
  String get socialEmpty =>
      'Chưa có dữ liệu được phép hiển thị. Kiểm tra bộ lọc và quyền riêng tư.';

  @override
  String get socialReadAll => 'Đánh dấu tất cả đã đọc';

  @override
  String get socialPrivacyHint =>
      'Bạn kiểm soát từng lựa chọn. Chặn không đẩy người chơi khỏi phòng đang tham gia.';

  @override
  String get socialCodeHint => 'Nhập đúng mã gồm 8 chữ cái hoặc chữ số';

  @override
  String get socialSent =>
      'Đã xử lý. Xem danh sách lời mời để kiểm tra trạng thái.';

  @override
  String get socialUnlocked => 'Đã mở khóa';

  @override
  String get socialLocked => 'Chưa mở khóa';

  @override
  String get socialInviteHint =>
      'Lời mời không giữ chỗ. Quyền nhận lời mời được kiểm tra lại khi tham gia.';

  @override
  String socialOwnRank(int rank) {
    return 'Hạng của bạn: $rank';
  }

  @override
  String socialConfirm(String action) {
    return 'Xác nhận $action?';
  }

  @override
  String socialShareText(String code) {
    return 'Kết bạn với tôi trong AI LÀ KẺ GIẢ MẠO? Mã người chơi: $code';
  }

  @override
  String socialMinimumGames(int count) {
    return 'Tỷ lệ thắng chỉ xếp hạng sau ít nhất $count trận.';
  }

  @override
  String get economyPriceChanged =>
      'Giá đã thay đổi. Xem giá mới và xác nhận lại trước khi mua.';

  @override
  String get economyFeatured => 'Nổi bật';

  @override
  String get reportPlayer => 'Báo cáo người chơi';

  @override
  String get reportPlayers => 'Người chơi cùng phòng / trận gần đây';

  @override
  String get myReports => 'Báo cáo của tôi';

  @override
  String get reportDescription => 'Mô tả (không bắt buộc)';

  @override
  String get reportPrivacy =>
      'Báo cáo riêng tư cho đội kiểm duyệt. Không tự động phạt hoặc kết thúc ván.';

  @override
  String get reportSent => 'Đã ghi nhận báo cáo.';

  @override
  String get announcementsRetry => 'Tải lại thông báo hệ thống';

  @override
  String reportCategory(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'name': 'Tên không phù hợp',
      'harassment': 'Quấy rối',
      'cheating': 'Nghi gian lận',
      'spam': 'Spam',
      'other': 'Khác',
      'other': 'Không thể hoàn tất. Hãy thử lại.',
    });
    return '$_temp0';
  }

  @override
  String reportStatus(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'pending': 'Chờ xử lý',
      'under_review': 'Đang xem xét',
      'resolved': 'Đã xử lý',
      'dismissed': 'Đã đóng',
      'other': 'Không thể hoàn tất. Hãy thử lại.',
    });
    return '$_temp0';
  }

  @override
  String reportError(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'report_rate_limit': 'Đã đạt giới hạn báo cáo hôm nay.',
      'report_unavailable':
          'Không có ngữ cảnh hợp lệ để báo cáo người chơi này.',
      'invalid_report': 'Vui lòng kiểm tra nội dung báo cáo.',
      'other': 'Không thể hoàn tất. Hãy thử lại.',
    });
    return '$_temp0';
  }

  @override
  String get helpTitle => 'Cách chơi';

  @override
  String get introTitle => 'Một bí mật. Ai đang giả vờ?';

  @override
  String get introStart => 'Khám phá cách chơi';

  @override
  String get skipIntro => 'Bỏ qua';

  @override
  String get nextStep => 'Tiếp theo';

  @override
  String get previousStep => 'Quay lại';

  @override
  String get finishIntro => 'Sẵn sàng chơi';

  @override
  String get presentationSettings => 'Trải nghiệm trên thiết bị';

  @override
  String get languageSetting => 'Ngôn ngữ';

  @override
  String get soundSetting => 'Hiệu ứng âm thanh';

  @override
  String get soundPlaceholder =>
      'Chưa có bộ âm thanh được duyệt. Ứng dụng hiện giữ im lặng.';

  @override
  String get hapticSetting => 'Phản hồi rung nhẹ';

  @override
  String get motionSetting => 'Giảm chuyển động';

  @override
  String get motionHint => 'Đồng thời tôn trọng cài đặt trợ năng của thiết bị.';

  @override
  String get preferenceSaveError =>
      'Chưa lưu được tùy chọn trên thiết bị. Hãy thử lại.';

  @override
  String get privacyAndPurchases => 'Quyền riêng tư và giao dịch';

  @override
  String get privacyPurchaseHint =>
      'Mở hồ sơ để dùng tùy chọn quyền riêng tư quảng cáo, Remove Ads và khôi phục giao dịch hiện có.';

  @override
  String get socialPrivacyShortcut => 'Quyền riêng tư xã hội';

  @override
  String get appVersionLabel => 'Phiên bản';

  @override
  String get revealAccessible => 'Chạm để xem vai trò riêng';

  @override
  String get rolePrivateHint =>
      'Chỉ xem khi màn hình không bị người khác nhìn thấy.';

  @override
  String get phaseClueHelp =>
      'Đến lượt bạn, nhập gợi ý liên quan đến từ bí mật nhưng đừng nói thẳng từ đó.';

  @override
  String get phaseDiscussionHelp =>
      'So sánh các gợi ý và trao đổi cùng nhóm trước khi bỏ phiếu.';

  @override
  String get phaseVotingHelp =>
      'Chọn người bạn nghi ngờ rồi xác nhận. Bạn không thể tự bỏ phiếu cho mình.';

  @override
  String get phaseGuessHelp =>
      'Chỉ người được chỉ định mới chọn một trong bốn đáp án. Xác nhận trước khi hết giờ.';

  @override
  String get phaseResultHelp =>
      'Kết quả và phần thưởng bên dưới đã được máy chủ xác nhận. Chủ phòng có thể cho cả nhóm chơi tiếp.';

  @override
  String get remainingTimeLabel => 'Thời gian còn lại';

  @override
  String get lobbyReadyHint =>
      'Chủ phòng bắt đầu khi đủ người và các thành viên đã sẵn sàng. Thay đổi thiết lập sẽ cần sẵn sàng lại.';

  @override
  String get selectedChoice => 'Đã chọn';

  @override
  String get chooseAction => 'Chọn';

  @override
  String get loadingPresentation => 'Đang tải dữ liệu…';

  @override
  String helpStepTitle(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      '0': 'Mời bạn bè vào phòng',
      '1': 'Giữ kín vai trò',
      '2': 'Gợi ý và thảo luận',
      '3': 'Bỏ phiếu và đoán cuối',
      '4': 'Kết quả và chơi tiếp',
      'other': 'Kết quả và chơi tiếp',
    });
    return '$_temp0';
  }

  @override
  String helpStepBody(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      '0': 'Tạo phòng riêng và chia sẻ mã, hoặc nhập mã của bạn bè để tham gia. Chủ phòng chọn thiết lập. Thành viên sẵn sàng trước khi bắt đầu.',
      '1': 'Người thường biết từ bí mật. Kẻ giả mạo không biết từ và phải hòa vào nhóm. Chỉ xem vai trò của mình; không để lộ màn hình.',
      '2': 'Lần lượt gửi gợi ý ngắn mà không nói thẳng từ bí mật. Sau vòng gợi ý, cả nhóm thảo luận để tìm người đáng nghi. Đồng hồ dùng thời hạn từ máy chủ.',
      '3': 'Không tự bỏ phiếu cho mình. Nếu hòa ở vòng đầu, nhóm bỏ phiếu lại giữa những người hòa. Nếu vòng hai vẫn hòa, máy chủ chọn ngẫu nhiên trong nhóm hòa. Nếu loại người thường, phe giả mạo thắng. Nếu loại kẻ giả mạo, người đó có cơ hội chọn từ đúng trong bốn đáp án: đúng thì phe giả mạo thắng; sai hoặc hết giờ thì phe thường thắng.',
      '4': 'Xem vai trò được công bố, kết quả và coins/XP đã xác nhận. Chủ phòng chọn Chơi lại để đưa nhóm về phòng chờ. Bạn cũng có thể rời phòng sau khi xác nhận.',
      'other': 'Xem vai trò được công bố, kết quả và coins/XP đã xác nhận. Chủ phòng chọn Chơi lại để đưa nhóm về phòng chờ. Bạn cũng có thể rời phòng sau khi xác nhận.',
    });
    return '$_temp0';
  }
}
