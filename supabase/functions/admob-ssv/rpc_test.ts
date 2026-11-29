import { rewardProcessor } from './rpc.ts';
import { SsvError, type VerifiedReward } from './verification.ts';
const reward: VerifiedReward = {
  challenge: 'a'.repeat(64),
  transactionId: 'abcdef1234',
  adUnit: 'unit',
  occurredAt: '2026-10-18T00:00:00.000Z',
  payloadHash: 'b'.repeat(64),
  keyId: '7',
};
function assert(x: unknown): asserts x {
  if (!x) throw new Error('assertion failed');
}
Deno.test('RPC adapter sends verified fields only to the privileged boundary', async () => {
  const process = rewardProcessor(
    'http://localhost:54321',
    'test-only-not-a-real-key',
    ((url, options) => {
      assert(
        url === 'http://localhost:54321/rest/v1/rpc/process_verified_ad_reward',
      );
      const headers = new Headers(options?.headers);
      assert(
        headers.get('authorization') === 'Bearer test-only-not-a-real-key',
      );
      const body = JSON.parse(String(options?.body));
      assert(
        body.p_provider === 'admob' && body.p_challenge === reward.challenge &&
          body.p_provider_event_id === reward.transactionId,
      );
      assert(!('p_player_id' in body));
      return Promise.resolve(Response.json({
        status: 'granted',
        duplicate: false,
        credited_now: 50,
      }));
    }) as typeof fetch,
  );
  assert((await process(reward)).credited_now === 50);
});
Deno.test('RPC distinguishes binding rejection from transient DB errors', async () => {
  for (
    const [message, code, status] of [['challenge_expired', 'P0001', 409], [
      'private database detail',
      'XX000',
      503,
    ], ['permission denied', '42501', 503]] as const
  ) {
    const process = rewardProcessor(
      'http://localhost',
      'test',
      (() =>
        Promise.resolve(
          Response.json({ message, code }, { status: 400 }),
        )) as typeof fetch,
    );
    try {
      await process(reward);
      throw new Error('expected error');
    } catch (e) {
      assert(e instanceof SsvError && e.status === status);
      assert(!e.message.includes('private database'));
    }
  }
});
Deno.test('RPC rejects invalid success payload and missing server credentials', async () => {
  for (
    const process of [
      rewardProcessor(undefined, undefined),
      rewardProcessor(
        'http://localhost',
        'test',
        (() =>
          Promise.resolve(Response.json({
            status: 'granted',
            duplicate: false,
            credited_now: 500,
          }))) as typeof fetch,
      ),
    ]
  ) {
    try {
      await process(reward);
      throw new Error('expected error');
    } catch (e) {
      assert(e instanceof SsvError && e.status === 503);
    }
  }
});
