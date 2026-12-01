# M19 — Account lifecycle (source only, NOT RUN)

## Protocol and identity

Settings and the global Support entry expose deletion to signed-in guests and Google users,
including active-room and required-update/maintenance states. No linking prerequisite.
Client refreshes its session, calls authoritative `getUser`, then prepares a five-minute
cryptographic confirmation bound to `auth.uid()` and the live `auth.sessions.id`.
`prepare_account_deletion` requires a JWT issued within five minutes. This is **session
possession verification**, not a Google password prompt or proof against a stolen refreshed
session. Product/security must approve this equivalent safeguard before release, especially
shared-device behavior. Confirmation explains irreversibility, ownership loss and retention.
No arbitrary target UID is accepted by the user request or Edge handler.

`request_account_deletion(request_id, confirmation)` takes an exclusive account lock,
checks live session, confirmation expiry and administrator membership, then atomically:
- Leaves a non-active room using existing leave semantics.
- Persists one request per UID (`access_revoked`), consumes confirmation.
- Replaces name/avatar; removes social pairs/blocks/invitations/notifications, cosmetics,
  achievements and rate counters; disables leaderboards/discovery preferences.
- Scrubs completed-match clue text; clears aggregate progression and extinguishes coins
  with an ordinary audited adjustment when no active match remains.

Every pre-existing authenticated public RPC is moved behind a lifecycle wrapper. The
original OID lives in `private`, no authenticated EXECUTE; public signatures/defaults stay.
Wrappers take shared account locks and reject missing Auth identities/deletion tombstones.
Restrictive RLS covers direct authenticated table/realtime access. New public RPCs must
explicitly use the guard (exceptions: safe release config, own deletion status/retry).
Previously issued JWTs are **not assumed revoked by Auth deletion**. Broadcast messages
contain invalidation only; verify cached channel authorization and revocation in M20.

Authenticated Edge `account-deletion` keeps gateway JWT verification **enabled**, calls
Auth getUser with the bearer, checks durable own request, uses server-only Auth Admin DELETE,
then service-only `finish_account_deletion`. `auth_removed` means login identity removed;
it does not mean all retained records are erased. The client only reports this state after
backend confirmation. It signs out locally after accepted submission, including pending cleanup.

## Recovery and locks

One request per UID; a two-minute service-only lease spans Auth deletion so concurrent
Edge/worker attempts defer and failed attempts become retryable. Reconciliation selects
least-recently attempted requests to avoid starving newer entries. Repeats return original receipt, never a different user's receipt.
A short transaction-wide lifecycle barrier is shared by existing authenticated RPCs and
provider processors, exclusive for deletion acceptance/game reconciliation. It precedes
per-account/admin/row locks to prevent cross-account social mutation races. It is never
held across the Auth HTTP request. Measure contention in M20. RPC access locks serialize
normal self mutations with acceptance. Social target guards reject
new relationships/notifications involving deleted accounts; notification/achievement inserts
for deleted recipients become no-ops. PostgreSQL deadlock/serialization errors must be retried
with the same request ID; multi-account social/game races are an explicit M20 blocker.
Owner provisioning must not target a deletion tombstone. All administrator membership,
including inactive members, blocks ordinary deletion. Deprovision through trusted operations:
provision a replacement Owner first, audit reason, revoke membership/session, remove membership
only after last-Owner guard permits it; never disable audit triggers.

If Auth deletion fails, access remains revoked and reconciliation retries. If Auth deletion
succeeds but receipt finalization fails, the user can no longer authenticate; the trusted
worker must call finish after verifying Auth absence. Never ask the user to recreate an account.
Run `tool/release/reconcile-deletions.ts` in trusted operations after M20 validation. It does
not run automatically in M19. Production scheduling/alerts/ownership and SLA remain blockers.

## Active matches

No forced forfeit, role disclosure, duplicate rewards, or change to gameplay rules. Access
ends immediately; existing match participants and server timers remain. Trusted
`reconcile_deleted_game` advances one existing due phase per invocation using the existing
engine and discards its private snapshot. Repeated scheduled runs progress abandoned games
without another player's cooperation. Once result exists it invokes existing leave semantics,
then clears residual aggregates/clues. It returns no private game data. Match rewards remain
idempotent; balances are extinguished only after existing rewards settle. Verify timeout-only
progress and room host transfer for every phase in M20 before scheduling.

## Source-grounded handling matrix

All retained UID-linked rows are **pseudonymous**, not anonymous. No invented statutory period.

| Category / source | Purpose, ownership / dependency | Delete / anonymize behavior | Retention, cleanup and open decision |
|---|---|---|---|
| `auth.users`, identities, sessions | Supabase login; profiles formerly cascade FK | Trusted hard Auth deletion; profile FK detached only in new migration | Verify provider identity/session cleanup and backup lifecycle in M20 |
| profiles | Name/avatar, balances, aggregate XP/stats; many RESTRICT FKs | Name/avatar scrubbed immediately; coins/XP/stats zero after active match | Minimal UID tombstone keeps FK/transaction integrity; retention review required |
| rooms, room_players | Host/creator, occupancy/history | Existing leave outside game; after timers/result for active game | Historical membership retained; no orphan or new penalty |
| games, game_players, turns, votes, final guesses/options | Rules, match outcome, reward proof | Retain structural outcome; own completed clue text replaced `[deleted]` | Retention duration/purge design approval pending; never expose active secrets |
| game_rewards | Match reward idempotency | Keep original unique match/player receipt | Prevent reward replay; archival retention decision pending |
| coin_transactions, cosmetic_purchases | Financial/game-economy ledger and request idempotency | Keep transactions; append balance extinguishment | No transfer; retention policy approval pending |
| ad_reward_challenges, ad_rewards | One-time SSV proof / global provider transaction IDs | Keep used references; delayed valid event gets durable `account_deleted`, +0 | No reuse of event/challenge. Expired unused challenge cleanup policy pending |
| entitlement_sources, monetization_events, player_entitlements | Original store ownership, refunds/reversals/dedup | Keep owner UID and provider truth; inaccessible account cannot use entitlement | Late refund/update recorded; no reassignment. Restoration after deletion requires explicit policy approval |
| cosmetic_inventory/equipment | Owned presentation items | Delete on acceptance | Receipts remain; no transfer |
| social_profiles | Unique public code, opt-ins | Disable preferences, reserve code forever | Never reuse player code; code is pseudonymous |
| relationships, requests, blocks, invitations, notices, attempts | Social graph and anti-abuse counters | Delete both sides / notices involving caller | No external push integration exists |
| player_achievements | Presentation progression | Delete, block reinsertion | Match evidence separately retained |
| player_reports | Safety evidence, reporter/target RESTRICT | Retain restricted report/category/text/internal review evidence | Minimize case-by-case; approved retention and enforcement process required |
| administrators | Auth FK RESTRICT, final Owner | Ordinary deletion denied, trusted deprovision only | Preserve last Owner, RBAC, AAL2 |
| admin_audit/admin_requests | Accountability, append-only evidence | No deletion or audit-trigger bypass | Some historical snapshots may contain names; minimization/legal policy blocker |
| deletion request | Revocation, reconciliation and identity tombstone | Keep UID/request/state/times, no email/tokens | Necessary to reject old JWTs; final retention review pending |
| local device preferences/diagnostics | Presentation only / bounded troubleshooting | No automatic upload; session removed on completion | OS backup/storage and SDK caches need device verification |

## Provider behavior

SSV crypto/canonical-query/key verification remains unchanged. Lifecycle wrapper serializes
against deletion before processing. A deleted account's independently valid event is retained
as `account_deleted`; retries +0. Existing successful receipts remain duplicate +0. Reward
rates stay +50 / 10 successful UTC grants / 500. RevenueCat preserves original owner/source
and refund ordering, cannot recreate profiles or transfer purchases; recording entitlement
truth on an inaccessible tombstone does not grant usable access. No refunds are promised.

## Release blockers

NOT RUN: new migration chain, wrapper grants/dependencies/volatility, RLS, all deletion states,
Auth FK dependencies, retries after Auth deletion, multi-account concurrency, active-game timer
reconciliation, callback ledger ownership, real guest/Google/Android/iOS UX and accessibility.
BLOCKED: final retention/purge and backup policy, equivalent identity-safeguard approval,
restore-after-deletion policy, public support contacts/URLs, reconciliation scheduling and
moderation enforcement. This implementation is not a claim of store/legal compliance.
