# M20.B — Database & backend validation

Checkpoint 2026-12-03: **BLOCKED** tại migration thứ19; không phải backend acceptance PASS.
Không bắt đầu M20.C. Các kết quả prefix bên dưới không đại diện schema M19 hoàn chỉnh.

## Repository và preservation

Root `/Users/duythanhphuongduy/Developer/game-ai-la-ke-gia-mao`, writable;
branch develop, HEAD `6cbefde M20.A`. Working tree sạch đầu B; thay đổi từ M19
`a6e233f` đến HEAD chỉ là4 tài liệu M20.A. 21/21 SHA-256 migration khớp manifest A.
Không sửa migration, config chính, linked metadata, production data hoặc Google Auth.
Không reset/clean/stash/restore/commit/push/deploy.

## Isolation đã xác minh

- Workspace thử nghiệm `/private/tmp/m20b-q0hp07rs`; project `m20b-q0hp07rs`.
- DB container `supabase_db_m20b-q0hp07rs`, ID
  `9688819879c4a9a4a69056a428d1e0fe892bf456d4fccfc38401cb966fa320db`.
- DB volume `supabase_db_m20b-q0hp07rs`, mount `/var/lib/postgresql/data`;
  container/volume có label `com.supabase.cli.project=m20b-q0hp07rs`.
- DB connection loopback port55322/database postgres; API `http://127.0.0.1:55321`;
  config port khác stack cũ, đã kiểm tra bind trước start. Docker publish DB dùng
  HostIp0.0.0.0 theo CLI mặc định; tests kết nối qua container/loopback, không production.
- Auth.users rỗng trước fixtures. Schema `m20_validation.identity` chứa marker riêng,
  revoke public/anon/authenticated; manifest private `target.json` mode0600.
- Stack test có DB/Auth/Kong/REST/Realtime riêng; không reuse volume/network dữ liệu cũ.
  CLI tải images cần thiết; không cài system-wide tool, không tạo paid infrastructure.
- Stack gốc `supabase_db_game-ai-la-ke-gia-mao` ID
  `ffb669276925f65e092bab9f34a3df85366ed541716d6e53e4ff09bd67d4f1f2`, volume cùng tên,
  port54322 giữ nguyên trước/sau. Không gửi SQL/mutation vào stack gốc.
- Stack thử nghiệm và evidence còn giữ để tiếp tục; không stop/delete/recreate stack cũ.
  Test không reset database. Một số fixtures giữ audit có chủ đích.

## Production baseline

Linked project-ref tồn tại và bằng project identity trong production.local.json
(so sánh trong process, không in giá trị). `supabase migration list --linked` được
thử read-only nhưng timeout45s, không nhận được danh sách đáng tin cậy.
**Deployed versions UNVERIFIED**; expected9 lịch sử không được coi là verified.
Không truy xuất player data/schema dump, không repair/link/push/remote reset.
Verified-baseline upgrade rehearsal BLOCKED. Provisional upgrade cũng chưa chạy
vì full fresh chain đang lỗi; không bỏ migration19 để chạy M19 phía sau.

## Tool versions và thực thi

Cached Supabase CLI2.121.0; Deno2.9.6 (V8 15.0.245.2, TS6.0.3); Docker27.4.0.
Paths:

```sh
M20_SUPABASE="$HOME/.npm/_npx/aa8e5c70f9d8d161/node_modules/.bin/supabase"
M20_DENO="$HOME/.npm/_npx/05b6ef7b13673c57/node_modules/.bin/deno"
export M20_TEST_MANIFEST=/private/tmp/m20b-q0hp07rs/target.json
```

CLI start dùng workdir tạm, migration directory rỗng ban đầu, không seed;
exclude studio,postgres-meta,storage-api,imgproxy,mailpit,edge-runtime,logflare,vector,supavisor.
Sau xác minh container/volume/Auth rỗng, từng SQL nguồn được truyền stdin vào
`docker exec -i <verified-container> psql -U postgres -d postgres -X -v ON_ERROR_STOP=1 --single-transaction`.
Dừng ở lỗi đầu tiên; không chạy SQL phía sau, không sửa migration history remote.
Đây là replay SQL files nguyên bản, không phải bằng chứng migration list remote.

## Migration rehearsal

Inventory chính xác21 filenames/checksums: [manifest M20.A](m20-a-baseline-readiness.md#5-migration-manifest-và-integrity).
18 files từ `20260924010000_create_profiles.sql` tới
`20261204020000_admin_operations.sql` chạy exit0, khoảng0.05–0.08s/file.

File19 `20261204030000_admin_queries.sql`: **exit3**, transaction rollback:

```text
ERROR: syntax error at or near "day"
select d::date day,...
```

SHA-256 nguyên bản: `32acaa15385f66b61d7973099ee07a711cbd3012681e833ae1f0a48e7fb3facc`.
Review còn thấy `andg.finished_at` thiếu khoảng trắng trong cùng câu SQL.
Đề xuất tối thiểu: `d::date AS "day"` và `and g.finished_at`; field JSON/logic giữ nguyên.
**Chưa sửa**: deployment status chưa rõ nên đã hỏi duyệt riêng theo chính sách M20.B.
Không thể dùng migration sau để sửa lỗi parse của migration trước.
Files20/21 `20261205010000_account_lifecycle.sql`,
`20261205020000_release_configuration.sql`: **NOT RUN — prerequisite failed**.
Không checksum nào thay đổi, không migration mới.

## Test-target hardening

`supabase/tests/disposable_target.py` yêu cầu M20_TEST_MANIFEST, không có fallback.
Kiểm tra prefix project, container ID/labels, DB port, database name, volume/mount/ownership,
API project/port và marker SQL trước mutation. Host loopback đơn thuần không đủ.
Shell fixtures có UUID cố định còn kiểm tra collision trong auth.users/rooms/games trước
đăng ký cleanup; từ chối dữ liệu tồn tại để không xóa fixture không thuộc lượt chạy.

Sáu shell scripts và shared Python economy helper bỏ hard-coded stack cũ; social/admin
dùng chung helper nên hưởng guard. Voting/result/clue logs chuyển vào mktemp directory
riêng thay global /tmp wildcard; các cleanup SQL vẫn giới hạn fixture IDs của suite.
Các script dùng retained append-only audit không bypass trigger để cleanup.

`run_database.py` chỉ chấp nhận SQL thuộc repository tests/database, guard trước tạo
extension pgTAP/chạy fixtures; mỗi file hiện có begin/rollback. Exit success yêu cầu
không SQL error, không not-ok, đúng một plan và actual assertion count khớp plan.
Evidence ghi trong thư mục output do caller chọn. Không cho raw arbitrary SQL file.

Safety tests:3 unittest PASS (unsafe manifests gồm default stack/remote host/default ports/
missing marker/volume/container, missing env trước Docker, wrong container identity).
Thực chạy cả9 race entrypoints không M20_TEST_MANIFEST:9/9 trả nonzero trước mutation.
Shell syntax kiểm tra bằng bash -n. Guard positive verification chạy thành công trên stack mới.

## DB kết quả — chỉ prefix18

16 files,521 assertions,0 failed,16 exit0. Không chạy admin_operations_test.sql và
account_lifecycle_test.sql trên schema thiếu prerequisite. Không gọi đây là full DB PASS.

| File | Assertions | Result |
|---|---:|---|
| profiles_rls_test.sql |22|PASS|
| rooms_rls_test.sql |40|PASS|
| admob_ssv_test.sql |36|PASS|
| entitlement_sources_test.sql |13|PASS|
| clue_round_test.sql |32|PASS|
| complete_game_test.sql |46|PASS|
| game_distribution_test.sql |8|PASS|
| monetization_test.sql |28|PASS|
| profile_history_test.sql |22|PASS|
| progression_economy_test.sql |50|PASS|
| realtime_lobby_test.sql |32|PASS|
| room_settings_revision_test.sql |13|PASS|
| secure_game_engine_test.sql |32|PASS|
| secure_voting_test.sql |36|PASS|
| social_engagement_test.sql |87|PASS|
| word_content_test.sql |24|PASS|

Command: `python3 supabase/tests/run_database.py --output <private-evidence-dir> <explicit SQL list>`.
Hai batch dùng prefix-db và prefix-other dưới workspace thử nghiệm; mỗi file0.065–0.133s.
Ownership/RLS/game/content/economy/social assertions trong các suite trên đã chạy;
chưa bao phủ lifecycle wrappers, stale JWT M19 hoặc admin projections bị rollback.
Backfill empty fresh schema không chứng minh existing-player data preservation.

## Concurrency — chỉ prefix18

Chín suites đều exit0; assertions nguyên bản giữ nguyên.

| Script | Seconds | Invariants |
|---|---:|---|
| admin_races.py |1.35|adjust/purchase, idempotent audit, price race, opposing Owners|
| clue_round_races.sh |1.00|ack/deadline/advance/submit/timeout/final duplicates|
| economy_races.py |1.16|overspend, purchase retry, reward/debit, ledger conservation|
| game_start_race.sh |0.56|one game,3 players|
| monetization_races.sh |1.56|10th-slot race10/+500, retries unchanged, next event and duplicate entitlement|
| result_reward_races.sh |1.80|advance/guess/timeout/rewards/play again|
| room_join_race.sh |2.64|one final-seat join, one room_full,3 unique seats|
| social_races.py |2.31|crossed requests, block/accept, invites/limits, achievements|
| voting_races.sh |1.17|ready/deadline/duplicate/final votes/revote|

Commands: `bash supabase/tests/concurrency/<name>.sh` hoặc
`python3 supabase/tests/concurrency/<name>.py`, với explicit manifest ở trên.
Logs/results.json giữ tại prefix-races. Không timeout/failed suite; không provider calls.
M19 deletion/match/SSV/purchase/social races **chưa viết/chạy** do prerequisite blocked.
Không coi kết quả race này là bằng chứng post-M19 lock ordering/deadlock safety.

## Edge Functions

- `deno test --allow-env supabase/functions/`:25 passed,0 failed;4 test files,
  lần cuối khoảng169ms (không gồm process startup).
- `deno check` ba index.ts admob-ssv/revenuecat-webhook/account-deletion:exit0.
- `deno lint supabase/functions/`:ban đầu exit1 với20 require-await violations;
  sau sửa exit0,12 files checked.
- Account-deletion mock chuyển async không await thành Promise.resolve/reject;
  không đổi runtime handler, backend authorization hay assertions; định dạng lại test file.
- Sau sửa chạy lại cả25 tests PASS, bao gồm5 account-deletion,3 SSV RPC,
  11 SSV crypto/query/cache/handler,6 RevenueCat webhook tests.
- Không live SSV/Google verifier endpoint/provider credentials/deployment.
  Mock Edge tests không chứng minh RPC M19 thật đã chạy được.

## Defects, bảo mật và blockers

| Mức | Finding | Root cause / xử lý |
|---|---|---|
| P1 | Full fresh chain không chạy | Migration19 alias/day và thiếu khoảng trắng; chờ duyệt sửa checksum |
| P2 | Race harness mặc định stack cũ, /tmp global output | Thêm positive guard, fixture collision check, per-run output |
| P2 | Deno lint fail | Async mocks không await; sửa Promise mocks, full Edge tests rerun PASS |
| External / missing evidence | Production history timeout | Upgrade production compatibility UNVERIFIED |

Chưa phát hiện P0 trong phạm vi đã chạy; không kết luận toàn backend không có P0.
CLI start tạo local-only credentials trong log private. Một lần đọc đuôi startup log đã
vô tình đưa credentials của stack disposable vào tool output; không phải production secrets.
Không chép chúng vào source/tài liệu; log được hạn chế0600 và không đọc raw startup log lại.
Các credentials này chỉ phục vụ stack synthetic, không tái sử dụng ngoài môi trường thử nghiệm.
Chưa audit toàn bộ credential history; production config chỉ so sánh identity trong process.

Required actions:
1. Duyệt hai sửa syntax tối thiểu của migration19 với deployment status chưa xác minh,
   hoặc cung cấp trusted deployed evidence trước sửa. Giữ nguyên file đến khi được duyệt.
2. Sau sửa, replay full fresh21 từ đầu trên disposable target được kiểm tra lại;
   ghi checksum trước/sau, thêm regression admin_dashboard có dữ liệu theo ngày.
3. Verify production baseline; nếu chưa được, provisional historical-prefix upgrade phải
   ghi rõ giới hạn, không được đánh dấu production compatibility PASS.
4. Chạy upgrade/data preservation,18 DB suites/full RLS/catalog grants, bổ sung M19
   lifecycle/late-provider/active-game concurrency, rerun all9 races và Edge check/lint/tests.
5. Full backend regression hiện NOT COMPLETE; M20.C không được mở tự động.
Retention/restore-after-deletion/legal/moderation/provider/signing blockers từ M20.A còn nguyên.

## Files và evidence

Thay đổi runtime/production migration:0.
Thay test account-deletion mocks;6 shell race files; economy_races.py shared helper.
Thêm disposable_target.py, disposable_target_test.py, run_database.py.
Thêm báo cáo này; cập nhật acceptance-plan/deferred-validation/roadmap.
Evidence private: per-migration logs, prefix-db/results.json, prefix-other/results.json,
prefix-races/results.json dưới /private/tmp/m20b-q0hp07rs; không track raw credential logs.

Đã chạy Git baseline/checksum/read-only inventory, Docker inspect/images/ps/volume inspect,
CLI help/start isolated, migration list linked timeout, psql replay18+failed19,
16 DB files,9 concurrency scripts,3 guard unittests,9 missing-target rejections,
Deno version/check/lint/test/fmt(test file only), bash -n, git diff --check.
Không chạy Flutter/admin acceptance/native build, không deploy hoặc sửa external provider.

**BLOCKED — cần duyệt sửa migration19 trước tiếp tục full-chain M20.B.**
