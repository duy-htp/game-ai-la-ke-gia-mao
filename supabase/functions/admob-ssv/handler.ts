import {
  GoogleKeys,
  SsvError,
  type VerifiedReward,
  verifyCallback,
} from './verification.ts';
export interface Outcome {
  status: 'granted' | 'daily_limit_reached';
  duplicate: boolean;
  credited_now: number;
}
export type ProcessReward = (reward: VerifiedReward) => Promise<Outcome>;
export function handler(
  keys: GoogleKeys,
  units: Set<string>,
  process: ProcessReward,
  log: (data: Record<string, unknown>) => void = (data) =>
    console.info(JSON.stringify(data)),
) {
  return async (request: Request): Promise<Response> => {
    if (request.method !== 'GET') {
      return new Response(null, { status: 405, headers: { Allow: 'GET' } });
    }
    try {
      if (!units.size) throw new SsvError('allowlist_unconfigured', 503);
      const reward = await verifyCallback(request.url, keys, units);
      const result = await process(reward);
      log({
        provider: 'admob',
        event: reward.transactionId.slice(0, 12),
        key_id: reward.keyId,
        outcome: result.status,
        duplicate: result.duplicate,
        http: 200,
      });
      return new Response(JSON.stringify({ accepted: true, ...result }), {
        status: 200,
        headers: {
          'content-type': 'application/json',
          'cache-control': 'no-store',
        },
      });
    } catch (error) {
      const category = error instanceof SsvError
        ? error.category
        : 'processing_unavailable';
      const status = error instanceof SsvError ? error.status : 503;
      log({ provider: 'admob', category, http: status });
      return new Response(JSON.stringify({ error: category }), {
        status,
        headers: {
          'content-type': 'application/json',
          'cache-control': 'no-store',
        },
      });
    }
  };
}
