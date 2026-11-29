import { Buffer } from 'node:buffer';
import {
  createHash,
  createPublicKey,
  type KeyObject,
  verify,
} from 'node:crypto';

export class SsvError extends Error {
  constructor(public category: string, public status = 400) {
    super(category);
  }
}
export const KEY_URL =
  'https://www.gstatic.com/admob/reward/verifier-keys.json';
const TTL = 60 * 60 * 1000;
const REFRESH_COOLDOWN = 30_000;

export class GoogleKeys {
  private keys = new Map<string, KeyObject>();
  private expires = 0;
  private lastAttempt = -Infinity;
  private pending?: Promise<void>;
  constructor(private fetcher: typeof fetch = fetch, private now = Date.now) {}

  private async refresh(): Promise<void> {
    if (this.pending) return this.pending;
    if (this.now() - this.lastAttempt < REFRESH_COOLDOWN) {
      throw new SsvError('key_refresh_throttled', 503);
    }
    this.lastAttempt = this.now();
    this.pending = (async () => {
      try {
        const response = await this.fetcher(KEY_URL, {
          signal: AbortSignal.timeout(3000),
          redirect: 'error',
        });
        if (!response.ok || !response.body) throw new Error();
        const reader = response.body.getReader();
        const chunks: Uint8Array[] = [];
        let size = 0;
        try {
          while (true) {
            const { value, done } = await reader.read();
            if (done) break;
            size += value.length;
            if (size > 65536) throw new Error();
            chunks.push(value);
          }
        } finally {
          await reader.cancel();
        }
        const data = JSON.parse(Buffer.concat(chunks).toString('utf8'));
        if (
          !Array.isArray(data.keys) || !data.keys.length ||
          data.keys.length > 20
        ) throw new Error();
        const keys = new Map<string, KeyObject>();
        for (const row of data.keys) {
          if (
            !Number.isSafeInteger(row.keyId) || row.keyId < 0 ||
            typeof row.pem !== 'string'
          ) throw new Error();
          const key = createPublicKey(row.pem);
          if (key.asymmetricKeyType !== 'ec' || keys.has(String(row.keyId))) {
            throw new Error();
          }
          keys.set(String(row.keyId), key);
        }
        this.keys = keys;
        this.expires = this.now() + TTL;
      } catch {
        throw new SsvError('keys_unavailable', 503);
      }
    })();
    try {
      await this.pending;
    } finally {
      this.pending = undefined;
    }
  }

  async get(id: string): Promise<KeyObject> {
    const expired = this.now() >= this.expires;
    if (expired) await this.refresh();
    if (
      !this.keys.has(id) && !expired &&
      this.now() - this.lastAttempt >= REFRESH_COOLDOWN
    ) {
      await this.refresh();
    }
    const key = this.keys.get(id);
    if (!key) throw new SsvError('unknown_key', 403);
    return key;
  }
}

export interface VerifiedReward {
  challenge: string;
  transactionId: string;
  adUnit: string;
  occurredAt: string;
  payloadHash: string;
  keyId: string;
}

// Matches the Google-linked Tink RewardedAdsVerifier: URI.getQuery() decodes
// percent escapes once, then UTF-8 of the prefix before &signature= is verified.
// Never sort/re-serialize parameters, form-decode '+' or try alternate messages.
export async function verifyCallback(
  url: string,
  keys: GoogleKeys,
  allowedUnits: Set<string>,
): Promise<VerifiedReward> {
  if (url.length > 8192 || url.includes('#')) {
    throw new SsvError('malformed_query');
  }
  const raw = url.slice(url.indexOf('?') + 1);
  if (!url.includes('?')) throw new SsvError('malformed_query');
  const fields = new Map<string, string>();
  const parts = raw.split('&');
  let decoded: string;
  try {
    for (const part of parts) {
      const match = /^([a-z_]+)=(.*)$/.exec(part);
      if (!match || fields.has(match[1])) throw new Error();
      const value = decodeURIComponent(match[2]);
      // Reject delimiter injection and ambiguous controls; values are not reparsed.
      // deno-lint-ignore no-control-regex -- intentionally reject control bytes
      if (/[&\x00-\x1f\x7f]/.test(value)) throw new Error();
      fields.set(match[1], value);
    }
    decoded = decodeURIComponent(raw);
  } catch {
    throw new SsvError('malformed_query');
  }
  if (
    !parts.at(-2)?.startsWith('signature=') ||
    !parts.at(-1)?.startsWith('key_id=')
  ) {
    throw new SsvError('signature_order');
  }
  const permitted = new Set([
    'ad_network',
    'ad_unit',
    'custom_data',
    'reward_amount',
    'reward_item',
    'timestamp',
    'transaction_id',
    'user_id',
    'signature',
    'key_id',
  ]);
  if ([...fields.keys()].some((x) => !permitted.has(x))) {
    throw new SsvError('unknown_parameter');
  }
  const sig = fields.get('signature') ?? '';
  const keyId = fields.get('key_id') ?? '';
  if (
    !/^[A-Za-z0-9_-]+={0,2}$/.test(sig) || !/^(0|[1-9][0-9]{0,18})$/.test(keyId)
  ) throw new SsvError('malformed_signature');
  const signature = Buffer.from(sig, 'base64url');
  if (
    signature.toString('base64url') !== sig.replace(/=+$/, '') ||
    signature.length > 144
  ) throw new SsvError('malformed_signature');
  const boundary = decoded.lastIndexOf('&signature=');
  const message = decoded.slice(0, boundary);
  const key = await keys.get(keyId);
  let valid = false;
  try {
    valid = verify('sha256', Buffer.from(message, 'utf8'), {
      key,
      dsaEncoding: 'der',
    }, signature);
  } catch { /* fail closed */ }
  if (!valid) throw new SsvError('invalid_signature', 403);
  // These values become trusted only after verification.
  const challenge = fields.get('custom_data') ?? '';
  const transactionId = fields.get('transaction_id') ?? '';
  const adUnit = fields.get('ad_unit') ?? '';
  const timestamp = fields.get('timestamp') ?? '';
  if (
    !/^[0-9a-f]{64}$/.test(challenge) ||
    !/^[0-9a-fA-F]{8,200}$/.test(transactionId) ||
    !/^[0-9]+$/.test(fields.get('ad_network') ?? '') ||
    !/^[0-9]{1,16}$/.test(timestamp) ||
    fields.get('reward_amount') !== '50' ||
    fields.get('reward_item') !== 'coins'
  ) throw new SsvError('invalid_reward');
  if (!allowedUnits.has(adUnit)) throw new SsvError('ad_unit_denied', 403);
  const ms = Number(timestamp);
  if (!Number.isSafeInteger(ms) || ms <= 0 || ms > 8640000000000000) {
    throw new SsvError('invalid_timestamp');
  }
  return {
    challenge,
    transactionId,
    adUnit,
    occurredAt: new Date(ms).toISOString(),
    payloadHash: createHash('sha256').update(message).digest('hex'),
    keyId,
  };
}
