# M12 AdMob rewarded server-side verification

Status: implementation/local validation only. No function deployment, production
migration, console modification or live Google callback has been performed by
this task. Google Auth and RevenueCat behavior are outside this change.

## Economy and trust boundary

- Exactly +50 coins per verified eligible event.
- Maximum 10 successful grants per user per UTC **processing** day: 500 coins.
- UI receives `rewarded_daily_maximum`, used, remaining and eligibility from DB.
- Client SDK completion never grants currency.
- `create_ad_reward_challenge()` is authenticated-only, derives owner from
  `auth.uid()`, requires a profile, returns 32 random bytes encoded as hex, and
  stores only SHA-256 of the token. Expiration is 60 minutes. Issuance is bounded
  to 30 per rolling hour per profile; issuance does not consume a reward slot.
- Before show, Flutter awaits `setServerSideOptions(customData: challenge)`.
  No UID, email, auth token or credential goes into custom data.
- The public GET endpoint verifies Google's signature, validates the ad unit
  allowlist and `reward_amount=50` / `reward_item=coins`, then calls the
  service-role-only RPC. No player ID comes from the public callback.
- The DB binds challenge to profile, locks event/challenge/profile, consumes the
  challenge, records the outcome and updates coins in one transaction.
- The old three-argument RPC is removed. No trusted shortcut bypasses challenge.

## Signature verification

Sources checked during implementation:
- https://developers.google.com/admob/android/ssv
- https://github.com/tink-crypto/tink-java-apps/blob/main/rewardedads/src/main/java/com/google/crypto/tink/apps/rewardedads/RewardedAdsVerifier.java
- https://github.com/tink-crypto/tink-java-apps/blob/main/rewardedads/src/test/java/com/google/crypto/tink/apps/rewardedads/RewardedAdsVerifierTest.java
- https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/net/URI.html#getQuery()

The Tink reference uses `URI.getQuery()`, not `getRawQuery()`. Its encoded-URL
test signs the percent-decoded query. Our verifier preserves raw parameter order,
percent-decodes once (UTF-8), keeps literal `+`, takes the exact prefix before
`&signature=`, and verifies ECDSA/SHA-256 with DER signatures decoded from
Base64url. Host/path and the final `signature` / `key_id` fields are excluded.
There is **no** sorting, URLSearchParams reserialization, double decoding,
form-decoding of `+`, or alternate raw/decoded fallback. Malformed percent/UTF-8,
controls, duplicate fields and delimiter injection are rejected. The signature
and key ID must be the final two parameters. Business fields are trusted only
after verification. Crypto uses Deno's `node:crypto` implementation; no bespoke
elliptic-curve or DER implementation is used.

The only trusted key URL is
`https://www.gstatic.com/admob/reward/verifier-keys.json`. Key ID selects an EC
public key. JSON response is capped at 64 KiB, key count at 20, timeout 3 seconds,
redirects forbidden. Cache TTL is one hour (below Google's 24-hour maximum).
Unknown keys trigger refresh when the 30-second refresh cooldown permits it;
concurrent refreshes coalesce. Expired keys are never used after fetch failure.
Test keys/endpoints are never enabled in the production entrypoint.

## Idempotency and time

`ad_rewards` retains unique `(provider, provider_event_id)`; provider is fixed to
`admob`. Duplicate transaction must match challenge hash, ad unit, timestamp and
verified payload hash. A different binding is a conflict. Challenge hash is also
unique per ledger entry. PostgreSQL transaction advisory locks serialize the same
provider transaction; profile row locks serialize different rewards for one user.
A single timestamp, captured after locks, sets processing day and grant time.
The provider timestamp must fit the challenge issuance/processing interval with
five minutes clock tolerance. Retry lookup precedes expiry/consumption checks.

Duplicate successful events return `credited_now=0`. Daily-limit outcomes are
persisted and consume the challenge, but do not count toward granted usage.
Retrying a rejected event next day never turns it into a reward. A new challenge
and event on the next UTC day may receive +50. Failures roll back all three
records/changes. Fixture tests move ledger timestamps into yesterday to test UTC
reset without adding a production test-clock override.

## HTTP and operations

- 200 only after a valid DB outcome: granted, duplicate, or daily limit.
- 400 malformed/invalid payload; 403 signature/key/unit denied; 409 binding,
  expiration or event conflict; 405 non-GET.
- 503 key retrieval/configuration/transient database failure; never fail open.
- Logs: provider, shortened transaction ID, key ID, outcome/duplicate, HTTP status
  or fixed error category. Never log raw query/challenge, UID, credentials, DB
  exception text, auth headers, service-role key or full payload.
- Google documents at most five retries one second apart for non-200 responses.
  Extended outages can exhaust delivery retries. This implementation does not
  claim guaranteed recovery after Google's retry window; monitor 503s and plan
  provider-supported reconciliation rather than client-side compensation.
- Flutter performs at most six reads, separated by two seconds, stopping when
  authoritative usage changes, quota is exhausted, UTC day changes, account
  changes or controller is disposed. Challenge/read waits have five-second
  timeout bounds. Opening/pull-refreshing Profile reconciles later outcomes.
- Expired unconsumed challenge retention should be periodically reviewed; do not
  delete consumed challenges referenced by the audit ledger or idempotency data.

## Local validation

```sh
npx --yes supabase migration up --local
npx --yes supabase test db
bash supabase/tests/concurrency/monetization_races.sh
npx --yes deno test --allow-env supabase/functions/admob-ssv/
npx --yes deno check supabase/functions/admob-ssv/index.ts
flutter analyze
flutter test
git diff --check
```

Do not reset a local database containing work to run these tests. DB tests are
transactional; race tests use isolated random fixtures and clean only those.
No real provider credentials are needed for crypto/HTTP unit tests.

## Future production deployment — instructions only, NOT executed

1. Review/approve this migration and function, complete consent/device readiness,
   and first rehearse on a separate staging Supabase project with test devices.
   Record exact rewarded callback `ad_unit` values for each approved platform;
   do not guess from a displayed ID suffix. Set rewards to `50` and `coins`.
2. Explicitly link the intended project, inspect remote migration history and
   dry run; confirm the only pending change is the reviewed M12 migration:
   ```sh
   npx --yes supabase link --project-ref <approved-project-ref>
   npx --yes supabase migration list --linked
   npx --yes supabase db push --dry-run
   ```
3. After production approval/backup, apply the migration:
   ```sh
   npx --yes supabase db push
   ```
   This changes the state contract and removes the old grant signature. Roll out
   the updated Flutter build with it; old clients never obtain raw-UID rewards.
4. Configure a comma-separated exact allowlist on the intended project:
   ```sh
   npx --yes supabase secrets set --project-ref <approved-project-ref> ADMOB_REWARDED_AD_UNITS='<exact-callback-unit-1>,<exact-callback-unit-2>'
   npx --yes supabase functions deploy admob-ssv --project-ref <approved-project-ref>
   ```
   `supabase/config.toml` disables gateway JWT verification only for `admob-ssv`.
   Supabase injects URL/service-role environment server-side. Never place those
   credentials in Flutter/config examples or command output logs.
5. AdMob: Apps → chosen app → Ad units → chosen rewarded unit → Advanced
   settings → Server-side verification → Set up and verify callback URL.
   Use `https://<approved-project-ref>.supabase.co/functions/v1/admob-ssv`.
   For verification, use a fresh real challenge for a dedicated test profile;
   console custom data is only test input, not a permanent reusable challenge.
   Verify URL → Use verified URL → Save. Enable mediation network coverage only
   if those networks are included in the agreed test scope.
6. Run approved provider/device E2E: one +50, duplicate +0, 9/10/11 boundaries,
   delayed callback and restart, then UTC reset. Never use console verification
   to grant test rewards into a real player's account. Do not mark live E2E PASS
   from the local suite. Keep the existing TestGoogle account unchanged.

## Old-limit audit

- Deployed `20260928010000_monetization_foundation.sql` remains unchanged; M12
  replaces its active state/grant functions with the ten-grant implementation.
- Profile's hard-coded denominator was removed; model and UI use backend maximum.
- Monetization fake, DB expectations, race setup and current docs use 10/500.
- Historical September 28 `3/3` evidence remains explicitly labelled historical.
- `% 3` interstitial frequency and game participant counts are unrelated and
  intentionally unchanged.
