import { handler, type DeletionBackend } from './handler.ts';
function assert(value: unknown) { if (!value) throw new Error('assertion failed'); }
Deno.test('no authentication cannot invoke privileged deletion', async () => {
  const backend: DeletionBackend = { user: () => {throw new Error('must not run');}, status: async()=>null, claim:async()=>true,remove: async()=>{}, finish: async()=>{} };
  assert((await handler(backend)(new Request('https://local', {method:'POST'}))).status===401);
});
Deno.test('body target ignored; only verified requesting UID removed', async () => {
  let target='';
  const backend: DeletionBackend = {user:async()=> 'verified-user',status:async()=>({state:'access_revoked'}),claim:async()=>true,remove:async(uid)=>{target=uid;},finish:async()=>{}};
  const response=await handler(backend)(new Request('https://local',{method:'POST',headers:{authorization:'Bearer test'},body:JSON.stringify({uid:'victim'})}));
  assert(response.status===200 && target==='verified-user');
});
Deno.test('partial auth removal failure never claims completion',async()=>{
 const response=await handler({user:async()=> 'u',status:async()=>({state:'access_revoked'}),claim:async()=>true,remove:async()=>{throw new Error('private error');},finish:async()=>{throw new Error('must not run');}})(new Request('https://local',{method:'POST',headers:{authorization:'Bearer test'}}));
 assert(response.status===503);assert(!(await response.text()).includes('private error'));
});
Deno.test('unrequested deletion is denied',async()=>{
 const response=await handler({user:async()=> 'u',status:async()=>null,claim:async()=>true,remove:async()=>{throw new Error('must not run');},finish:async()=>{}})(new Request('https://local',{method:'POST',headers:{authorization:'Bearer test'}}));assert(response.status===409);
});
Deno.test('concurrent lease holder prevents duplicate Auth operation',async()=>{
 const response=await handler({user:async()=> 'u',status:async()=>({state:'access_revoked'}),claim:async()=>false,remove:async()=>{throw new Error('must not run');},finish:async()=>{throw new Error('must not run');}})(new Request('https://local',{method:'POST',headers:{authorization:'Bearer test'}}));assert(response.status===202);
});
