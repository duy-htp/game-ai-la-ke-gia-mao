# M19 — Release Foundation

Source implementation checkpoint. **NOT VALIDATED / NOT PRODUCTION READY.**
Workspace Developer/game-ai-la-ke-gia-mao, baseline develop `f2ccfc9 M18`, initially clean.
Historical migrations preserved; no migration applied, deployment, build, commit or push.

## Implemented source

- Account deletion from Settings and global Support, including guest/Google, confirmation,
  refreshed verified session, progress/errors/status/retry and local sign-out after acceptance.
- Two durable lifecycle tables, current-session five-minute confirmation, idempotent UID-bound
  request, immediate RPC/direct-RLS revocation for old JWTs, server-only Auth deletion Edge,
  two-minute processing lease and trusted reconciliation source. No arbitrary target UID from UI.
- Personal/social/cosmetic cleanup, reserved public code, explicit pseudonymous history/receipt
  retention, late SSV durable rejection and original RevenueCat purchase-source ownership.
  Existing game timers finish abandoned matches through trusted reconciliation; no forfeit rule.
- Single M17 operational_config extended for Android/iOS numeric minimum/recommended build,
  localized messages, constrained store destinations, maintenance schedule and shared revision.
  Admin editor keeps configuration.write/AAL2/audit/idempotency. No parallel config database.
- Runtime build metadata from Android PackageInfo / iOS Bundle. Required-update/maintenance
  presentation retains Navigator and ongoing room/game recovery. Support/deletion remain outside
  the blocking layer. Unknown/unavailable configuration fails open with bounded fetch and refresh.
- VI/EN support FAQ, legal URL/contact placeholders, explicit diagnostic preview/copy, existing
  game-help entry retained. No invented production contact or automatic diagnostic transmission.
- Bounded typed local diagnostic ring for startup/auth/config/recovery/RPC/game sync/provider
  issues; admin failures record only a fixed category. SSV transaction-prefix logging removed.
  No paid monitoring/crash provider. Existing auth/game/provider authority is unchanged.
- Privacy/Terms/community drafts, external deletion static page source, localized store metadata,
  source-grounded disclosure/permissions/branding inventory and release/admin/provider runbooks.
- Safe development/staging/production templates, production preflight source, private signing
  template and opt-in Android/iOS release build scripts (not executed).

## New backend surface

`20261205010000_account_lifecycle.sql`: account_deletions, deletion_verifications;
prepare_account_deletion, request_account_deletion, account_deletion_status,
claim_account_deletion, finish_account_deletion, reconcile_deleted_game; private access,
cleanup/profile/social guards, existing-RPC lifecycle wrappers and provider wrappers.
Profiles' Auth cascade FK is detached to preserve RESTRICT historical/financial dependencies;
live-identity insertion guard replaces creation integrity. This is a critical migration rehearsal
item, not a claim of validated correctness. Auth metadata is removed via Admin API, not client SQL.

`20261205020000_release_configuration.sql`: typed columns on existing operational_config;
get_release_configuration (safe public projection), admin_update_release_configuration.
New Edge `account-deletion` uses gateway JWT verification plus authoritative Auth verification.
Existing SSV verifier/key/canonical-query implementation is untouched; only terminal RPC outcome
contract extends to `account_deleted` and removes unnecessary transaction-prefix log field.

## Detailed handoff

- [Account architecture/data matrix](account-deletion.md)
- [Operational/deployment runbook](release-runbook.md)
- [Store/SDK/asset inventory](store-readiness.md)
- [M20 dependency plan](m20-acceptance-plan.md)
- [Deferred checklist](deferred-validation.md)
- Legal drafts: `docs/legal/privacy.{vi,en}.md`, `terms.{vi,en}.md`, `community.{vi,en}.md`.
- Public page: `apps/public-release/index.html`, not hosted.

## Source checks and deferred tests

Permitted source preparation only: Dart formatting, admin formatting, whitespace review.
No dependency additions, localization regeneration needed (M19 bilingual UI selects VI/EN
from current locale; M18 generated localization files untouched). All new automated tests are
written but **NOT RUN**: pgTAP lifecycle permissions/guest/nonanonymous/active-match/SSV/retention,
Edge verified UID/partial failures, Flutter numeric versions/windows/diagnostics/support layout,
admin permission continuity. M20 must expand races, native callback/device/recovery and failure
scenarios according to the acceptance matrix. No old test result proves this tree passes.

## Limitations and approvals

- Retention/purge periods, backup deletion, legacy audit snapshots/report evidence and provider
  records need final approved policy. UID tombstones are not anonymous. No certified compliance.
- Session possession + recent refreshed token is equivalent verification, not fresh Google
  password reauthentication; approve threat model/shared-device behavior before launch.
- Restore-after-deletion ownership policy unresolved; no automatic transfer, merge or refund.
- Reconciliation scheduling/alerts/operator SLA need setup; no hosted worker or live deletion run.
- Maintenance is a presentation control, not server security or a substitute for coordinated
  M14/M17 upgrade. Already joined lobbies remain available with active rooms.
- Support URLs are configurable/copyable; publication and verified external assisted deletion
  process are not live. Operator contacts/jurisdiction/audience remain explicit placeholders.
- Reports and blocks exist; forced rename/ban/suspension/appeal enforcement is not implemented.
  Final moderation policy/tooling/staffing is a release blocker, not silently invented in M19.
- ATT/privacy manifest decision depends on actual SDK/tracking configuration; no unnecessary
  permission added. Apple/Google disclosure/SDK documentation must be reverified for release.
- iOS icon inspected as Flutter placeholder; final Android/adaptive/icon artwork, graphics,
  screenshots and licenses need approval. Audio remains intentionally silent.
- Native metadata, all new migrations/RPC wrappers, UI and provider boundaries remain untested.
- Deno is not on this task's PATH; tests were prohibited for M19 regardless. M20 must provision
  the project-supported runtime before executing Edge tests; do not silently skip them.

M20 remains **NOT STARTED**. Implementation source is not acceptance or release approval.

## File inventory at M19 source checkpoint

18 existing tracked files modified; 39 files added (57 total). No historical migration edited.
The inventory below is the working-tree scope, not a commit or deployment manifest.

### Modified

- `android/app/src/main/kotlin/com/duyhtp/ailakegiamao/MainActivity.kt`
- `apps/admin-web/src/api.ts`
- `apps/admin-web/src/views/Resource.vue`
- `config/development.example.json`
- `docs/deferred-validation.md`
- `docs/product-completion-roadmap.md`
- `ios/Runner/AppDelegate.swift`
- `lib/app/app.dart`
- `lib/app/bootstrap.dart`
- `lib/core/config/app_config.dart`
- `lib/core/errors/repository_error_mapper.dart`
- `lib/features/game/data/supabase_game_repository.dart`
- `lib/features/monetization/application/monetization_controller.dart`
- `lib/features/room/data/room_repository_error_mapper.dart`
- `lib/features/settings/presentation/settings_screen.dart`
- `supabase/config.toml`
- `supabase/functions/admob-ssv/handler.ts`
- `supabase/functions/admob-ssv/rpc.ts`

### Added

- `android/key.properties.example`
- `apps/admin-web/src/diagnostics.ts`
- `apps/admin-web/src/views/ReleaseConfiguration.vue`
- `apps/admin-web/tests/release.spec.ts`
- `apps/public-release/README.md`
- `apps/public-release/index.html`
- `config/production.example.json`
- `config/staging.example.json`
- `docs/account-deletion.md`
- `docs/legal/community.en.md`
- `docs/legal/community.vi.md`
- `docs/legal/privacy.en.md`
- `docs/legal/privacy.vi.md`
- `docs/legal/terms.en.md`
- `docs/legal/terms.vi.md`
- `docs/m19-release-foundation.md`
- `docs/m20-acceptance-plan.md`
- `docs/release-runbook.md`
- `docs/store-readiness.md`
- `docs/store/metadata.en.md`
- `docs/store/metadata.vi.md`
- `lib/core/logging/local_diagnostics.dart`
- `lib/features/release/release_gate.dart`
- `lib/features/release/release_screen.dart`
- `lib/features/release/release_service.dart`
- `supabase/functions/account-deletion/handler.ts`
- `supabase/functions/account-deletion/handler_test.ts`
- `supabase/functions/account-deletion/index.ts`
- `supabase/migrations/20261205010000_account_lifecycle.sql`
- `supabase/migrations/20261205020000_release_configuration.sql`
- `supabase/tests/database/account_lifecycle_test.sql`
- `test/features/release/configuration_test.dart`
- `test/features/release/release_test.dart`
- `test/features/release/support_screen_test.dart`
- `tool/release/build-android.sh`
- `tool/release/build-ios.sh`
- `tool/release/prepare.py`
- `tool/release/prepare_test.py`
- `tool/release/reconcile-deletions.ts`

Source-only checks: Dart/admin formatting completed; `git diff --check` clean. A bounded
scan of changed/new text found no private-key blocks or JWT-shaped credential values.
This is not an exhaustive secret audit. production.local.json, OAuth.local.xcconfig and
android/key.properties remain ignored; no private local configuration contents were copied.
