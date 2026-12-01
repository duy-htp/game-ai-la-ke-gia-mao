import { handler } from './handler.ts';
const base = Deno.env.get('SUPABASE_URL') ?? '';
const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
async function call(path: string, token: string, method = 'GET', body?: unknown) {
  if (!base || !key) throw new Error('server_unconfigured');
  const response = await fetch(`${base}${path}`, {
    method, signal: AbortSignal.timeout(10000),
    headers: { apikey: key, Authorization: `Bearer ${token}`, 'content-type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  if (!response.ok) throw new Error('operation_failed');
  return response.json();
}
Deno.serve(handler({
  user: async (token) => (await call('/auth/v1/user', token)).id ?? null,
  status: (token) => call('/rest/v1/rpc/account_deletion_status', token, 'POST', {}),
  claim: (uid) => call('/rest/v1/rpc/claim_account_deletion', key, 'POST', { p_player: uid }),
  remove: async (uid) => { await call(`/auth/v1/admin/users/${encodeURIComponent(uid)}`, key, 'DELETE'); },
  finish: async (uid) => { await call('/rest/v1/rpc/finish_account_deletion', key, 'POST', { p_player: uid }); },
}));
