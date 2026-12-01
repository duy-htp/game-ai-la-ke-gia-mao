export interface DeletionBackend {
  user(token: string): Promise<string | null>;
  status(token: string): Promise<{ state: string } | null>;
  claim(uid: string): Promise<boolean>;
  remove(uid: string): Promise<void>;
  finish(uid: string): Promise<void>;
}
// No target UID or credentials accepted in a request body.
export function handler(backend: DeletionBackend) {
  return async (request: Request): Promise<Response> => {
    const reply = (state: string, status = 200) => Response.json({ state }, {
      status, headers: { 'cache-control': 'no-store' },
    });
    if (request.method !== 'POST') return reply('method_not_allowed', 405);
    const token = request.headers.get('authorization')?.match(/^Bearer (\S+)$/)?.[1];
    if (!token) return reply('authentication_required', 401);
    try {
      const uid = await backend.user(token);
      if (!uid) return reply('authentication_required', 401);
      const deletion = await backend.status(token);
      if (!deletion) return reply('deletion_request_required', 409);
      if (!(await backend.claim(uid))) return reply('reconciliation_pending', 202);
      await backend.remove(uid);
      await backend.finish(uid);
      return reply('auth_removed');
    } catch {
      // The durable request remains locked and visible to trusted reconciliation.
      return reply('reconciliation_pending', 503);
    }
  };
}
