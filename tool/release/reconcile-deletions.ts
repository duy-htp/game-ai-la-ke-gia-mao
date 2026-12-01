// TRUSTED OPERATOR ONLY. Source prepared in M19; do not execute until M20 approval.
// Run repeatedly, with key supplied by secret manager. Never pass secrets as args.
const base = Deno.env.get('SUPABASE_URL');
const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
if (Deno.env.get('ALLOW_DELETION_RECONCILIATION') !== 'approved' || !base || !key) throw new Error('operator_configuration_required');
async function request(path: string, method='GET', body?: unknown) {
  return fetch(`${base}${path}`, {method, signal:AbortSignal.timeout(15000), headers:{apikey:key!,Authorization:`Bearer ${key}`,'content-type':'application/json'},body:body===undefined?undefined:JSON.stringify(body)});
}
const response = await request('/rest/v1/account_deletions?select=player_id,state&or=(state.neq.auth_removed,gameplay_cleaned_at.is.null)&order=last_attempt_at.asc.nullsfirst,requested_at.asc&limit=100');
if (!response.ok) throw new Error('queue_unavailable');
let completed=0, pending=0;
for (const row of await response.json()) {
  try {
    const claim=await request('/rest/v1/rpc/claim_account_deletion','POST',{p_player:row.player_id});
    if (!claim.ok || !(await claim.json())) { pending++; continue; }
    if (row.state !== 'auth_removed') {
      const user=await request(`/auth/v1/admin/users/${encodeURIComponent(row.player_id)}`);
      if (user.status!==404) {
        if (!user.ok) throw new Error('auth_unavailable');
        if (!(await request(`/auth/v1/admin/users/${encodeURIComponent(row.player_id)}`,'DELETE')).ok) throw new Error('removal_pending');
      }
      if (!(await request('/rest/v1/rpc/finish_account_deletion','POST',{p_player:row.player_id})).ok) throw new Error('finish_pending');
    }
    if (!(await request('/rest/v1/rpc/reconcile_deleted_game','POST',{p_player:row.player_id})).ok) throw new Error('game_pending');
    completed++;
  } catch { pending++; }
}
// Counts are run-local, not fabricated production metrics. No identifiers/bodies.
console.info(JSON.stringify({event:'deletion_reconciliation',completed,pending}));
