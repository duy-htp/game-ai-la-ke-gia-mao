import { createPublicKey, generateKeyPairSync, sign } from 'node:crypto';
import { Buffer } from 'node:buffer';
import {
  GoogleKeys,
  KEY_URL,
  SsvError,
  verifyCallback,
} from './verification.ts';
import { handler } from './handler.ts';

function assert(ok: unknown, label = 'assertion failed'): asserts ok {
  if (!ok) throw new Error(label);
}
async function rejects(work: () => Promise<unknown>, category: string) {
  try {
    await work();
  } catch (e) {
    assert(
      e instanceof SsvError && e.category === category,
      `expected ${category}, got ${e}`,
    );
    return;
  }
  throw new Error(`expected ${category}`);
}
const pair = generateKeyPairSync('ec', { namedCurve: 'prime256v1' });
const other = generateKeyPairSync('ec', { namedCurve: 'prime256v1' });
const pem = pair.publicKey.export({ format: 'pem', type: 'spki' });
const data = () => ({ keys: [{ keyId: 7, pem }] });
const fetcher = (() => Promise.resolve(Response.json(data()))) as typeof fetch;
const allowed = new Set(['unit1']);
function message(extra = '') {
  return `ad_network=123&ad_unit=unit1&custom_data=${
    'a'.repeat(64)
  }&reward_amount=50&reward_item=coins&timestamp=1790812800000&transaction_id=012345abcdef${extra}`;
}
function signed(raw = message(), key = pair.privateKey) {
  const sig = sign('sha256', Buffer.from(decodeURIComponent(raw)), {
    key,
    dsaEncoding: 'der',
  }).toString('base64url');
  return `https://example.test/ssv?${raw}&signature=${sig}&key_id=7`;
}
Deno.test('ECDSA SHA256 DER: valid callback, exact verified fields', async () => {
  const r = await verifyCallback(signed(), new GoogleKeys(fetcher), allowed);
  assert(r.challenge === 'a'.repeat(64) && r.transactionId === '012345abcdef');
  assert(r.payloadHash.length === 64 && r.keyId === '7');
});
Deno.test('tampered custom_data, transaction and wrong signer rejected', async () => {
  for (
    const url of [
      signed().replace('a'.repeat(64), 'b'.repeat(64)),
      signed().replace('012345abcdef', '012345abcdee'),
      signed(message(), other.privateKey),
    ]
  ) {
    await rejects(
      () => verifyCallback(url, new GoogleKeys(fetcher), allowed),
      'invalid_signature',
    );
  }
});
Deno.test('reference semantics: percent decode once, retain literal plus and original order', async () => {
  for (const value of ['abc%20xyz', 'abc+xyz', '%E2%82%AC', '%2520']) {
    await verifyCallback(
      signed(message(`&user_id=${value}`)),
      new GoogleKeys(fetcher),
      allowed,
    );
  }
  const encoded = message('&user_id=%E2%82%AC');
  const rawSig = sign('sha256', Buffer.from(encoded), pair.privateKey).toString(
    'base64url',
  );
  await rejects(
    () =>
      verifyCallback(
        `https://example.test/?${encoded}&signature=${rawSig}&key_id=7`,
        new GoogleKeys(fetcher),
        allowed,
      ),
    'invalid_signature',
  );
  await rejects(
    () =>
      verifyCallback(
        signed().replace(
          'ad_network=123&ad_unit=unit1',
          'ad_unit=unit1&ad_network=123',
        ),
        new GoogleKeys(fetcher),
        allowed,
      ),
    'invalid_signature',
  );
});
Deno.test('malformed, duplicate keys, bad encoding, unsigned suffix fail closed', async () => {
  for (
    const url of [
      signed().replace('ad_unit=unit1', 'ad_unit=unit1&ad_unit=unit1'),
      signed().replace('ad_unit=unit1', 'ad_unit=%ZZ'),
      signed(message('&user_id=%26signature=x')),
    ]
  ) {
    await rejects(
      () => verifyCallback(url, new GoogleKeys(fetcher), allowed),
      'malformed_query',
    );
  }
  await rejects(
    () =>
      verifyCallback(signed() + '&extra=x', new GoogleKeys(fetcher), allowed),
    'signature_order',
  );
  await rejects(
    () =>
      verifyCallback(
        signed().replace(/signature=[^&]+/, 'signature=***'),
        new GoogleKeys(fetcher),
        allowed,
      ),
    'malformed_signature',
  );
});
Deno.test('missing challenge, wrong reward and unit rejected even when signed', async () => {
  for (
    const raw of [
      message().replace(/custom_data=[^&]+&/, ''),
      message().replace('reward_amount=50', 'reward_amount=500'),
      message().replace('reward_item=coins', 'reward_item=cash'),
    ]
  ) {
    await rejects(
      () => verifyCallback(signed(raw), new GoogleKeys(fetcher), allowed),
      'invalid_reward',
    );
  }
  await rejects(
    () => verifyCallback(signed(), new GoogleKeys(fetcher), new Set(['other'])),
    'ad_unit_denied',
  );
});
Deno.test('unknown key fails closed, cached keys fetched once', async () => {
  let calls = 0;
  const keys = new GoogleKeys(
    (() => {
      calls++;
      return Promise.resolve(Response.json(data()));
    }) as typeof fetch,
  );
  await keys.get('7');
  await keys.get('7');
  await rejects(() => keys.get('999'), 'unknown_key');
  assert(calls === 1);
});
Deno.test('rotation, concurrent refresh coalescing, TTL and fetch failure', async () => {
  let now = 0, calls = 0, fail = false, rotated = false;
  const keys = new GoogleKeys(
    (async (url) => {
      assert(url === KEY_URL);
      calls++;
      await Promise.resolve();
      if (fail) throw new Error('network');
      return Response.json({ keys: [{ keyId: rotated ? 8 : 7, pem }] });
    }) as typeof fetch,
    () => now,
  );
  await Promise.all([keys.get('7'), keys.get('7')]);
  assert(calls === 1);
  now = 31_000;
  rotated = true;
  await keys.get('8');
  assert(Number(calls) === 2);
  now += 3_600_001;
  fail = true;
  await rejects(() => keys.get('8'), 'keys_unavailable');
  await rejects(() => keys.get('8'), 'key_refresh_throttled');
});
Deno.test('malformed key response and non-EC key fail closed', async () => {
  for (const payload of [{ keys: [] }, { keys: [{ keyId: 7, pem: 'bad' }] }]) {
    const keys = new GoogleKeys(
      (() => Promise.resolve(Response.json(payload))) as typeof fetch,
    );
    await rejects(() => keys.get('7'), 'keys_unavailable');
  }
  assert(createPublicKey(pem).asymmetricKeyType === 'ec');
});
Deno.test('handler never calls DB on invalid signature or malformed request', async () => {
  let calls = 0;
  const h = handler(new GoogleKeys(fetcher), allowed, () => {
    calls++;
    return Promise.resolve({
      status: 'granted',
      duplicate: false,
      credited_now: 50,
    });
  }, () => {});
  assert((await h(new Request(signed(), { method: 'POST' }))).status === 405);
  assert(
    (await h(new Request(signed(message(), other.privateKey)))).status === 403,
  );
  assert((await h(new Request('https://example.test/'))).status === 400);
  assert(calls === 0);
});
Deno.test('handler retries use same transaction, acknowledges only DB success and logs safe fields', async () => {
  const seen = new Set<string>();
  const logs: Record<string, unknown>[] = [];
  const h = handler(new GoogleKeys(fetcher), allowed, (r) => {
    const duplicate = seen.has(r.transactionId);
    seen.add(r.transactionId);
    return Promise.resolve({
      status: 'granted',
      duplicate,
      credited_now: duplicate ? 0 : 50,
    });
  }, (x) => logs.push(x));
  const a = await h(new Request(signed()));
  const b = await h(new Request(signed()));
  assert(a.status === 200 && b.status === 200);
  assert(
    (await a.json()).credited_now === 50 && (await b.json()).credited_now === 0,
  );
  assert(!JSON.stringify(logs).includes('a'.repeat(64)));
});
Deno.test('DB failure, binding rejection, missing allowlist and key outage do not ACK', async () => {
  for (
    const [process, status] of [
      [() => Promise.reject(new Error('private DB detail')), 503],
      [() => Promise.reject(new SsvError('challenge_expired', 409)), 409],
    ] as const
  ) {
    const h = handler(new GoogleKeys(fetcher), allowed, process, () => {});
    const res = await h(new Request(signed()));
    assert(res.status === status);
    assert(!(await res.text()).includes('private DB detail'));
  }
  const noUnits = handler(
    new GoogleKeys(fetcher),
    new Set(),
    () => Promise.reject(),
    () => {},
  );
  assert((await noUnits(new Request(signed()))).status === 503);
  const offline = new GoogleKeys(
    (() => Promise.reject(new Error())) as typeof fetch,
  );
  const noKeys = handler(offline, allowed, () => Promise.reject(), () => {});
  assert((await noKeys(new Request(signed()))).status === 503);
});
