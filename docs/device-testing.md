# Device testing matrix

Không đánh dấu PASS nếu chưa chạy trên thiết bị/simulator thật. Mỗi lần chạy cần
ghi thiết bị, OS, build SHA và bằng chứng không chứa secret.

| Platform | Scenario | Expected | Status |
|---|---|---|---|
| iPhone/iOS | Fresh launch | Giữ identity, khôi phục Home/Room/Game | Not run |
| iPhone/iOS | Background/resume | Ẩn secret, refetch, hội tụ deadline | Not run |
| iPhone/iOS | Network off/on | Giữ snapshot, banner, không rời room | Not run |
| iPhone/iOS | Kill/restart | Cùng user/role/room và đúng phase | Not run |
| iPhone/iOS | Complete game | Result/reward đúng một lần | Not run |
| iPhone/iOS | Play Again response loss | Lobby, không reset hai lần | Not run |
| iPhone/iOS | Profile edit/relaunch | Username/avatar mới được giữ, stats không đổi | Not run |
| iPhone/iOS | History pagination | Chỉ ván của user, không trùng khi load more | Not run |
| iPhone/iOS | Result → Profile | XP/coin/stats/history cập nhật authoritative | Not run |
| iPhone/iOS | Result interstitial | Chỉ safe boundary, ván đầu bỏ qua, failure không chặn | Not run |
| iPhone/iOS | Rewarded ad | Verified +50, close/failure không cộng xu | Not run |
| iPhone/iOS | Remove Ads sandbox | Purchase chặn interstitial, rewarded vẫn optional | Not run |
| iPhone/iOS | Restore/reinstall | Entitlement phục hồi sau reinstall | Not run |
| iPhone/iOS | Offline entitlement | Last-confirmed true tiếp tục chặn ads | Not run |
| iPhone/iOS | Purchase cancellation | Không entitlement, game tiếp tục | Not run |
| Android/Samsung | Fresh launch | Giữ identity, khôi phục Home/Room/Game | Not run |
| Android/Samsung | Background/resume | Ẩn secret, refetch, hội tụ deadline | Not run |
| Android/Samsung | Network off/on | Giữ snapshot, banner, không rời room | Not run |
| Android/Samsung | Kill/restart | Cùng user/role/room và đúng phase | Not run |
| Android/Samsung | Complete game | Result/reward đúng một lần | Not run |
| Android/Samsung | Play Again response loss | Lobby, không reset hai lần | Not run |
| Android/Samsung | Profile edit/relaunch | Username/avatar mới được giữ, stats không đổi | Not run |
| Android/Samsung | History pagination | Chỉ ván của user, không trùng khi load more | Not run |
| Android/Samsung | Result → Profile | XP/coin/stats/history cập nhật authoritative | Not run |
| Android/Samsung | Result interstitial | Chỉ safe boundary, ván đầu bỏ qua, failure không chặn | Not run |
| Android/Samsung | Rewarded ad | Verified +50, close/failure không cộng xu | Not run |
| Android/Samsung | Remove Ads sandbox | Purchase chặn interstitial, rewarded vẫn optional | Not run |
| Android/Samsung | Restore/reinstall | Entitlement phục hồi sau reinstall | Not run |
| Android/Samsung | Offline entitlement | Last-confirmed true tiếp tục chặn ads | Not run |
| Android/Samsung | Purchase cancellation | Không entitlement, game tiếp tục | Not run |

M12 verification on 2026-09-28 used Pixel 8 Android 16/API 36 ARM64 and iPhone
18 Pro/iOS 27 simulators. Android fresh launch and background/resume passed with
local Supabase. The official Google rewarded test ad loaded and displayed;
local completion did not change the authoritative 0-coin balance. This is only
a partial rewarded result because production SSV was not configured. iOS fresh
launch passed from a clean temporary checkout. Purchase, restore, reinstall,
interstitial cadence, live SSV and physical-device rows above remain `Not run`;
the table is intentionally not promoted to PASS from simulator evidence alone.

Release configuration is fail-closed before provider testing: Android requires
the native Gradle AdMob App ID, iOS Release/archive requires a production-shaped
Xcode AdMob App ID, and Dart independently requires both current-platform ad-unit
IDs. RevenueCat absence affects only purchase/restore availability.

Google authentication manual E2E steps and configuration boundaries are in
`docs/google-auth-setup.md`. Do not mark native Google authentication complete
from build success alone; guest UID preservation, returning login, conflict,
restart and recovery require the configured OAuth Test User on device.

Supabase SDK được phép persist refresh/session token trong secure platform
storage. Ứng dụng không persist keyword, role, vote target, Final Guess answer,
service-role key hoặc database credential.


## M12 rewarded SSV device acceptance (not yet run live)

Current limit: +50 per verified reward, maximum 10 grants / UTC processing day,
maximum 500 rewarded coins/day. Verify 9 grants shows 1/10 remaining and 450
rewarded coins; tenth reaches 500 and 0/10; eleventh/duplicates add nothing.
Use the app's server-issued opaque challenge, never a raw UID or reusable token.
Check delayed SSV while foreground/background, offline/online and app restart:
client callback alone must not alter coins. After bounded polling ends, refresh
Profile/reopen it to obtain eventual server state. No live SSV PASS is implied
by local crypto/DB tests. Follow `docs/admob-ssv.md` for console/deployment gates.
