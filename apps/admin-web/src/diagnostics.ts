// Bounded memory only. Never capture RPC arguments, bodies, names, UID or errors.
const events: {
  at: string;
  event: "admin_operation";
  category: "unavailable";
}[] = [];
export function recordAdminFailure() {
  events.push({
    at: new Date().toISOString(),
    event: "admin_operation",
    category: "unavailable",
  });
  if (events.length > 50) events.shift();
}
export const diagnosticSnapshot = () => events.map((e) => ({ ...e }));
