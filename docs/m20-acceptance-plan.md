# M20 — Dependency-ordered acceptance plan

**M20.A INVENTORIED — READY WITH REQUIRED ACTIONS. B STARTED / BLOCKED; C–G NOT STARTED.**
See [M20.A evidence and prerequisites](m20-a-baseline-readiness.md). No runtime acceptance row is PASS. Historical M12 Android Google Auth
manual results and older analyze/146 tests remain historical evidence, not proof of the
current combined tree. Every test in `docs/deferred-validation.md` remains required.
Stop a dependent phase when its prerequisites fail; fix forward and record new evidence.
P0 blocks all rollout; P1 blocks the affected release/platform; P2 requires explicit waiver.
Evidence must identify commit/diff, environment, migration versions, build, tool versions,
fixture IDs kept privately, command/result and date. Never attach credentials/private game data.

| ID / phase | Origin | Prerequisites | Expected behavior | Method | Required evidence | Severity | Status |
|---|---|---|---|---|---|---|---|
| A1 Repository baseline | M12–19 | User authorizes M20 | Preserve complete tree, no lost work | Git status/diff and source inventory | Exact checkpoint + file inventory | P0 | COMPLETE — clean develop a6e233f; documentation-only delta |
| A2 Dependencies | M12–19 | A1 | Flutter/native/admin/Edge versions compatible | Resolve locked deps, SDK review | Lock/version report | P0 | INVENTORIED — doctor OK; build/resolve validation deferred |
| A3 Secrets | M12–19 | A1 | Only public placeholders tracked; private files ignored | Secret scan + tracked/ignored review | Redacted findings | P0 | REVIEWED — bounded scan0 hits; private configs ignored0600 |
| A4 Environment boundaries | M12,19 | Real owner config | Staging/prod distinct; no test-ad/debug-sign fallback | Template/validator negative tests | Config matrix without values | P0 | REQUIRED ACTIONS — staging missing; local target isolation unverified |
| A5 Migration inventory | M12–19 | A1 + deployed history | Exact pending order, historical files immutable | Compare migration history/content | Approved migration manifest | P0 | INVENTORIED —21 files/12 historically pending; remote UNVERIFIED |
| B1 Fresh chain | M12–19 | A1–5; disposable DB | Every migration builds coherent schema | Fresh local database chain | Full SQL logs, versions | P0 | BLOCKED —18 pass; migration19 syntax failure |
| B2 Upgrade preservation | M12–19 | B1 + sanitized deployed baseline | Preserve UID, balances, receipts, history, audit | Upgrade rehearsal, before/after counts | Reconciled data report | P0 | BLOCKED —remote baseline UNVERIFIED; fresh chain fails |
| B3 Authorization | M1–19 | B1 | RLS/FORCE RLS, grants, SECURITY DEFINER boundaries | DB suites and adversarial callers | Role/RPC coverage and assertions | P0 | NOT RUN |
| B4 Lifecycle wrappers | M19 | B3 | All preexisting signatures/defaults callable; private bypass denied | Catalog + RPC/dependency tests | Function/grant diff, stable/volatile behavior | P0 | NOT RUN |
| B5 Game/content | M13–14 | B2–4 | Pools, 4 choices, settings revision, phase rules/rewards intact | Database and concurrency suites | Pool/phase/race assertions | P0 | NOT RUN |
| B6 Economy | M12,15,17 | B2–4 | +50/10/500, 9→10 race exact once, next UTC day, checked prices | DB and monetization/admin races | Ledger at9/10/11, retry totals | P0 | NOT RUN |
| B7 Social/admin | M16–17 | B3 | Private defaults, rate limits, reports, AAL2/RBAC/final Owner | DB/admin concurrency | Authorization + stale-revision/audit evidence | P0 | NOT RUN |
| B8 Deletion protocol | M19 | B4 | Guest/nonanonymous verified session, expiry, cross-UID denial, duplicates | account_lifecycle_test.sql + expanded race fixtures | Auth/profile/status/ledger assertions | P0 | NOT RUN |
| B9 Deletion game/cleanup | M19 | B5,B8 | Immediate revocation, existing timers, no cooperation dependency, no extra rewards | Every-phase deletion/reconcile races | Final membership/clue/coin cleanup, receipts | P0 | NOT RUN |
| B10 Provider after deletion | M12,19 | B6,B8 | SSV +0 durable; RC ownership/refunds preserved; no profile recreation | DB callbacks, duplicate/conflicting event tests | Tombstone/provider receipts | P0 | NOT RUN |
| B11 Edge | M12,19 | A2,B8 | Exact crypto/query semantics, key rotation, webhook auth, deletion lease/retries | All Deno tests + malicious requests | Crypto, handler, RPC contract output | P0 | PARTIAL —25 mocked tests/check/lint PASS; DB M19 integration blocked |
| B12 Failure/restore | M12–19 | B2,B8–11 | Partial SQL/Auth failure recoverable; no erased identity resurrection | Kill/retry/backup restore rehearsal | Recovery timeline and reconciled evidence | P0 | NOT RUN |
| C1 Flutter | M12–19 | B1–11 | Analyzer clean and all tests pass without weakening | flutter analyze; flutter test | Current-tree full output/count | P0 | NOT RUN |
| C2 Admin | M17–19 | A2,B7 | Typecheck/tests/build; MFA/access/error screens | npm test; npm run build | Build/test output, dependency audit | P0 | NOT RUN |
| C3 Android packaging | M12,19 | A4,C1 | Identifier/label/build consistent, fail-closed signing, metadata channel | Debug + approved release config/build | Manifest/signature/version evidence | P1 | BLOCKED — signing/config |
| C4 iOS packaging | M12,19 | A4,C1 | Bundle version/scheme/signing/privacy manifests correct | Xcode debug/archive inspection | Signed artifact/manifest evidence | P1 | BLOCKED — signing/config |
| C5 Localization/layout | M13–19 | C1–2 | VI/EN complete, 320px/tablet/large text/keyboard | Widget + actual UI walkthrough | Screenshots and overflow report | P1 | NOT RUN |
| C6 Accessibility/privacy | M18–19 | C5 | TalkBack/VoiceOver/focus/touch/reduced motion; no secret in switcher | Semantics/device tests | Checklist, redacted captures | P1 | NOT RUN |
| C7 Diagnostics | M19 | C1–2 | Typed bounded records, explicit copy only, no sensitive data | Canary tokens/words/body errors | Redaction and no-network evidence | P0 | NOT RUN |
| C8 Performance | M9,16–19 | C1–6 | Bounded queries/timers/polling, stable frame/memory behavior | EXPLAIN + device profiling | Measured traces, agreed budgets | P1 | NOT RUN |
| D1 Staging preparation | M12–19 | B,C + owner provision | Isolated environment, approved secrets and fixture identities | Runbook rehearsal | Environment evidence without secrets | P0 | BLOCKED — provider config |
| D2 Google Auth | M12,19 | D1 | Guest→Google same UID; returning same profile; no auto-guest | Native Android/iOS E2E | Authoritative UID equality, restart | P0 | NOT RUN |
| D3 AdMob live SSV | M12,19 | D1,B11 | Real signed callback, delayed polling, +50/10 cap, deletion rejection | Approved live provider E2E | Redacted verified receipt/counters | P0 | BLOCKED — AdMob config |
| D4 UMP/ATT | M12,19 | D1 + tracking decision | Consent correct by configuration/region, privacy control | Provider/device E2E | Consent state and denied/allowed behavior | P0 | BLOCKED — policy/config |
| D5 RevenueCat | M12,19 | D1 + store products | Sandbox purchase/restore/refund/reversal, correct owner | Store sandbox + webhook retries | Entitlement-source ledger evidence | P0 | BLOCKED — store/webhook |
| D6 Gameplay/recovery | M13–14,18 | D1,C | Across-device rules, all roles/phases, reconnect and revision guards | Multiplayer E2E every phase | Timeline + authoritative result | P0 | NOT RUN |
| D7 Economy/social | M15–17 | D5–6 | Prices/receipts/inventory, opt-outs/blocks/invites/reports | Integrated two+account scenarios | Receipt/social visibility evidence | P0 | NOT RUN |
| D8 Admin | M17,19 | D1 | AAL2, revoke, final Owner, audited edits/imports/config | Role matrix and multi-session E2E | Audit IDs privately retained | P0 | NOT RUN |
| D9 Account lifecycle | M19 | B8–12,D2,D5,D6 | Fresh identity checks, partial Auth failure, cleanup/retry, no transfer | Guest/Google/admin/active-game E2E | Durable states + no old-JWT access | P0 | NOT RUN |
| D10 Release controls | M19 | D1,D8 | Android/iOS numeric gates, unknown fail-open, essential support, active-game continuity | Version/window/offline/resume scenarios | UI + authoritative state evidence | P0 | NOT RUN |
| E1 Physical Android/iOS | M12–19 | D | Native adapters work on supported real devices | Device matrix both platforms | OS/model/build per test | P1 | BLOCKED — devices/signing |
| E2 Network/lifecycle | M9,18–19 | E1 | Drop/roam/restart/resume safe; no secrets in app switcher | Multiplayer fault injection | Recovered state and privacy captures | P0 | NOT RUN |
| E3 Ads/purchases | M12,19 | E1,D3–5 | Native UIs/consent/reward/restore/cancel correct | Real device provider flows | Receipt/state verification | P0 | NOT RUN |
| E4 Haptics/audio/accessibility | M18 | E1 + asset decision | Defaults and reduced motion respected, silent adapter honest | Accessibility/haptic tests; audio if approved | Device behavior + approved asset record | P1 | NOT RUN |
| F1 Branding/assets | M18–19 | C5,E1 | Original approved icons/art/graphics/screenshots | License/art review and actual captures | Final assets + approvals | P1 | BLOCKED — Flutter placeholder icon |
| F2 Economy balancing | M15–17 | D7 | Approved catalog/limits/adjustment policy, no new products | Product review of actual data/config | Signed balancing decision | P1 | BLOCKED — product approval |
| F3 Moderation | M16–19 | D7–8 | Names/clues enforcement and escalation staffed | Policy/tooling gap review + acceptance | Enforcement/appeals/support evidence | P0 | BLOCKED — incomplete enforcement |
| F4 Legal/retention | M19 | Data matrix + provider evidence | Operator, legal drafts, retention/purge/backup/deletion policy approved | Qualified final review | Approved VI/EN policy and decision record | P0 | BLOCKED — approvals |
| F5 Privacy/disclosures | M12,19 | D4,F4 | Accurate SDK/identity/tracking/permissions mapping | Official docs + built manifest + forms review | Final Data Safety/App Privacy worksheets | P0 | BLOCKED — SDK/policy review |
| F6 Public support/deletion | M19 | F4 + verified support workflow | Live HTTPS URLs, meaningful verified external request route | Hosted pages + support rehearsal | URL checks and verified request evidence | P0 | BLOCKED — operator/contact/hosting |
| F7 Signing/store metadata | M12,19 | C3–4,F1–6 | Correct identifiers/signing/release SHA-1, truthful localized listing | Store/preflight review | Approved metadata/artifact manifest | P0 | BLOCKED — production setup |
| F8 Release approval | M12–19 | All prior blockers resolved | Explicit owner go/no-go, runbook/on-call ready | Sign-off meeting / written approval | Named approvals and rollback criteria | P0 | BLOCKED |
| G1 Backup/deployment | M12–19 | F8 | Recoverable backup and exact approved migration/client order | Production runbook, separate authorization | Backup restore proof + deployment record | P0 | BLOCKED — approval |
| G2 Provider configuration | M12,19 | G1 | Correct production SSV/webhook/OAuth/consent secrets, no test fallback | Approved console/config changes | Redacted configuration verification | P0 | BLOCKED — approval |
| G3 Smoke/monitoring | M12–19 | G1–2 | Auth/room/callback/deletion checks and queue alerts healthy | Approved bounded production smoke | Actual measured outcomes, no fabricated metrics | P0 | BLOCKED |
| G4 Submission/rollout | M19 | G3,F7–8 | Approved listings/artifacts, staged rollout, incident owner | Store submission/controlled rollout | Store receipts + rollout/incident record | P0 | BLOCKED — approval |

New automated sources in M19 cover core lifecycle permissions/idempotency/SSV and retained
ownership, Edge verified UID/partial failures, numeric versions/windows/local diagnostics,
VI/EN support at large text and admin permission continuity. Broader concurrency/provider/device
coverage is explicitly listed above and must be expanded/executed during M20; source tests alone
are not acceptance evidence. Do not omit older suites because the new feature appears isolated.

## M20.B checkpoint 2026-12-03 — BLOCKED

[Backend evidence](m20-b-backend-validation.md): isolated project m20b-q0hp07rs;
18/21 migration chạy, file19 admin_queries lỗi cú pháp,20–21 chưa chạy.
Chờ duyệt sửa migration có deployment status chưa xác minh; chưa sửa migration.
Prefix18:16 DB suites/521 assertions và9 race suites PASS; không phải full schema M19.
Edge25 tests/check/lint PASS sau sửa lint mock. Remote migration history timeout.
Upgrade/data preservation/full backend regression chưa hoàn tất; M20.C NOT STARTED.
