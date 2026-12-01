# M19 — Release runbook (prepared, NOT EXECUTED)

M20 starts only on a separate instruction. No command below was used to deploy/apply/build
in M19. Never paste secrets into task output, command arguments, screenshots or tracked files.

## Environment and prerequisites

Separate development, staging and production Supabase projects, OAuth clients, AdMob units,
RevenueCat apps/keys/webhook environment and store products. Copy a sanitized
`config/<environment>.example.json` to an ignored local JSON. Compile-time values are public,
not a secret store. `SUPABASE_ANON_KEY` contains only a Supabase publishable/legacy anon key.
Use real platform OAuth IDs, reversed iOS client ID, AdMob App IDs/units, RevenueCat **public**
SDK key, SUPPORT_CONTACT, PRIVACY_URL, TERMS_URL, DELETION_URL, approved store URLs. Missing
support/legal fields must block release approval, not silently use an invented address.

Server-only: Supabase service-role key, `REVENUECAT_WEBHOOK_AUTH`, allowed RevenueCat app IDs
and webhook environment, `ADMOB_REWARDED_AD_UNITS`. Provider/key ownership and project identity
must be independently checked. Secrets go in approved deployment secret storage; never Flutter,
admin VITE variables or public deletion page. No automatic production fallback to test ads:
existing native/runtime guards preserved. `tool/release/prepare.py` validates ignored production
configuration shape without echoing values. Provider ownership cannot be inferred from syntax.

## Database rehearsal and staged deployment

1. Inventory actual files and deployed migration history; do not infer deployed state from HEAD.
   Known pending versions: 20261001010000, 20261129010000, 20261130010000,
   20261130020000, 20261201010000, 20261202010000, 20261203010000,
   20261204010000, 20261204020000, 20261204030000; M19 adds
   20261205010000_account_lifecycle.sql and 20261205020000_release_configuration.sql.
2. Back up DB/Auth schemas, data, storage references and migration history; verify restore to an
   isolated project. Classify PII and restrict backup access. Restore must reapply deletion
   tombstones so erased identities cannot silently return. Define approved retention/expiry.
3. Rehearse fresh chain and upgrade from an authorized sanitized deployed-baseline copy. Record
   row counts, constraints, receipts, balances, Auth IDs, report/audit integrity. Run full DB,
   concurrency and Edge suites only in M20. Explicitly inspect lifecycle wrapper grants/defaults,
   OID dependencies, private schema access, Auth FK detachment and provider callback behavior.
4. Validate M14 settings-revision and M17 three-argument checked purchase protocols with the
   coordinated client. Old clients are incompatible; presentation version gates alone are not a
   security boundary. Keep unchecked purchase helpers revoked. Agree minimum builds and rollout
   window; do not assume store review timing is immediate.
5. Stage backend + Edge + clients, refresh schema cache using the approved Supabase procedure,
   exercise recovery/receipt replay. Review migration execution plan and locks on representative
   data before approval. Record schema versions and rollback decision owners.
6. Only after sign-off, obtain a fresh recoverable production backup, approve the exact migration
   list, apply reviewed pending migrations in order, deploy matching Edge configuration and clients,
   then smoke-test bounded fixtures. M19 does **none** of these steps.

Do not drop/recreate production tables to roll back. Schema/data removal, consumed events,
account erasure and Auth deletion are irreversible without unacceptable resurrection risk.
Prefer reviewed forward fixes or compatible code rollback; disable new entry points if necessary.
Restoring backups requires replaying transaction deduplication, deletion and provider events;
never blindly roll back the ledger or append-only audit. Define incident authority before rollout.

## Provider runbooks

- **Google:** preserve package/bundle IDs. Verify debug/upload/Play App Signing SHA-1 in intended
  OAuth project, iOS client/reversed scheme and Supabase configuration. Stage guest linking and
  returning login with authoritative same UID; metadata must not overwrite game profile. Do not
  reuse historical Android PASS as proof of the new combined build.
- **AdMob SSV:** configure allowlisted production rewarded units and approved callback URL;
  Edge secrets server-only. Verify raw/canonical query + Google ECDSA/key rotation, challenge
  expiry/one-time use, transaction retries, 9/10/11 grants and race for final daily slot. Live
  provider test only after explicit M20 approval. Deleted-account callback must persist +0.
- **RevenueCat:** verify exact app/store product/entitlement mapping and environment, set webhook
  authorization in secret storage, sandbox purchase/restore/cancel/refund and out-of-order retry.
  Original transaction ownership survives account deletion; no account transfer/merge. Approve
  restore-after-deletion policy before production. Never log webhook body/credential.
- **UMP/ATT:** check consent configuration, privacy entry availability, geography and approved
  test-device settings. Inspect actual ad tracking/SDK manifest before deciding ATT. If needed,
  implement approved permission UX/descriptions before launch; UMP does not alone settle ATT.
- **Delayed callbacks:** keep provider verification active during maintenance. Distinguish
  verification rejection, transport failure and DB retry. Inspect redacted event categories and
  transaction receipts with privileged tools, not request bodies in application logs. Retry the
  same event only; never manually duplicate a +50 grant to compensate for delay.
- **Economy discrepancy:** preserve receipt/source references; compare ledger sum, profile balance,
  match receipts and SSV UTC processing dates. Do not edit ledger/history. Approved audited admin
  adjustment only where policy permits; deletion extinguishment is identifiable as adjustment.

## Account deletion operations

Run the prepared reconciliation script only from a trusted worker environment with
`ALLOW_DELETION_RECONCILIATION=approved`, SUPABASE_URL and service-role secret. It processes up to
100 outstanding records, deletes remaining Auth identities, finalizes state, and advances one due
existing game phase. Schedule repeated passes; monitor queue age, pending/error counts and
queue fairness (least-recently attempted records first) and two-minute lease expiry.
Each worker claims a lease before Auth administration; concurrent attempts defer.
Never supply arbitrary user IDs via public endpoints. The client must not claim complete erasure
while restricted evidence remains. Review handling matrix and backup re-deletion policy.

For a partial failure: inspect durable request internally; if Auth exists, retry Admin delete;
if absent, finalize receipt. Then run timer reconciliation until no active match, normal leave
and personal-data cleanup complete. Do not restore access to work around a failed cleanup.
Owner/MFA deprovisioning is separate: approved replacement Owner, audited membership revocation,
session revocation, final-Owner protection, documented break-glass/MFA recovery with independent
approval. No ordinary player workflow removes an admin or edits audit evidence.

## Maintenance and version operations

Existing M17 `configuration.write` and AAL2 control release fields with shared revision,
request idempotency and immutable audit. Enter plaintext VI/EN messages, integer min/latest
builds per platform and approved store destination. Android URL is fixed package Play page;
iOS URL restricted to numeric app ID on apps.apple.com. Set optional UTC maintenance window.
Concurrent M17/M19 configuration edits use the same revision; refresh after conflicts.

Startup/home/create/join presentation is blocked for required-update/active maintenance;
already joined rooms (including lobbies), games and recovery remain usable. Essential Support,
local diagnostics and account deletion stay accessible. Callbacks/rewards are not disabled.
Unknown config/build fails open, retries on resume/minute; no permanent network-induced lockout.
This flag cannot secure incompatible old clients or replace coordinated schema deployment.

## Native release packaging

Android: review identifier/label/merged permissions. Provision approved upload keystore outside
repository and ignored key.properties; never generate one implicitly or use debug signing.
Register upload and Play App Signing certificate SHA-1 as appropriate. After M20 validation,
`sh tool/release/build-android.sh` produces an AAB using private configuration. Inspect signing,
versionCode, native/Dart AdMob agreement and bundled config; upload only with separate approval.

 iOS: owner configures team, signing certificate and provisioning profile for existing bundle ID,
ignored OAuth.local.xcconfig and native AdMob variables. Validate existing Release guard, Google
URL scheme, actual Bundle version, privacy manifests and ATT decision. After M20 acceptance,
`sh tool/release/build-ios.sh` archives/exports using approved Xcode signing. Inspect archive and
export method; no certificate/profile creation, archive or upload was performed in M19.

## Admin and public-site hosting

Admin `apps/admin-web`: public VITE_SUPABASE_URL / VITE_SUPABASE_PUBLISHABLE_KEY only. In M20 run
`npm ci`, `npm test`, `npm run build` (includes typecheck). Host dist over HTTPS with SPA fallback
for app routes, immutable hashed assets and noncached index. Restrict CSP to self + exact Supabase
HTTPS/WSS host (review MFA QR/data-image usage), frame-ancestors none, nosniff, strict referrer
policy, permissions policy denying unused capabilities, HSTS after domain readiness. Rehearse CSP
before enforcement; no broad unsafe script permissions. Auth uses sessionStorage; XSS prevention
and AAL2 are essential. Server RPCs enforce membership even for stale sessions.

Provision first Owner via trusted audited operational procedure, then enforce MFA enrollment;
no production seed or self-escalation. Verify revoke/MFA recovery with two-person policy. Audit
access remains permission-controlled. Release configuration uses same M17 permission set.
Public deletion page is static source only; approve and host operator/contact/retention/privacy
links, verify external support identity procedure and correct store URLs before removing draft label.

## Incident and rollout

Define on-call operator, security/contact channel, severity, evidence access and response SLA.
For suspected credential exposure: restrict access, rotate affected secret server-side, preserve
sanitized audit/evidence, assess affected data and notification obligations with authorized counsel.
Do not post tokens or personal records in issue threads. For gameplay/economy failures, preserve
receipts, pause new entry through maintenance where useful, keep callbacks/recovery functioning,
choose forward fix and record audit. Roll out gradually only after store review, staging/device
acceptance and explicit owner approval. No fabricated availability/latency/revenue metrics.
