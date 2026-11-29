import { handler } from './handler.ts';
import { GoogleKeys } from './verification.ts';
import { rewardProcessor } from './rpc.ts';
const units = new Set(
  (Deno.env.get('ADMOB_REWARDED_AD_UNITS') ?? '').split(',').map((x) =>
    x.trim()
  ).filter(Boolean),
);
Deno.serve(
  handler(
    new GoogleKeys(),
    units,
    rewardProcessor(
      Deno.env.get('SUPABASE_URL'),
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'),
    ),
  ),
);
