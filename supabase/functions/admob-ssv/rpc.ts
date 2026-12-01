import { type Outcome, type ProcessReward } from './handler.ts';
import { SsvError } from './verification.ts';
export function rewardProcessor(
  base: string | undefined,
  secret: string | undefined,
  fetcher: typeof fetch = fetch,
): ProcessReward {
  return async (reward) => {
    if (!base || !secret) throw new SsvError('server_unconfigured', 503);
    const response = await fetcher(
      `${base}/rest/v1/rpc/process_verified_ad_reward`,
      {
        method: 'POST',
        signal: AbortSignal.timeout(5000),
        headers: {
          apikey: secret,
          Authorization: `Bearer ${secret}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          p_challenge: reward.challenge,
          p_provider: 'admob',
          p_provider_event_id: reward.transactionId,
          p_ad_unit: reward.adUnit,
          p_occurred_at: reward.occurredAt,
          p_payload_hash: reward.payloadHash,
        }),
      },
    );
    if (!response.ok) {
      const data = await response.json().catch(() => ({}));
      const rejected = new Set([
        'challenge_not_found',
        'challenge_consumed',
        'challenge_expired',
        'profile_not_found',
        'invalid_reward_event',
        'invalid_reward_timestamp',
        'reward_event_conflict',
      ]);
      if (data.code === 'P0001' && rejected.has(data.message)) {
        throw new SsvError(data.message, 409);
      }
      throw new SsvError('database_unavailable', 503);
    }
    const result = await response.json();
    if (
      !['granted', 'daily_limit_reached', 'account_deleted'].includes(result.status) ||
      typeof result.duplicate !== 'boolean' ||
      ![0, 50].includes(result.credited_now)
    ) throw new SsvError('invalid_database_result', 503);
    return result as Outcome;
  };
}
