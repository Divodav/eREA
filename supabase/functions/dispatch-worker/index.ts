import { HttpError, rpc, serve } from '../_shared/server.ts';
function secureMatch(actual: string, expected: string): boolean {
  const left = new TextEncoder().encode(actual);
  const right = new TextEncoder().encode(expected);
  let mismatch = left.length ^ right.length;
  for (let index = 0; index < Math.max(left.length, right.length); index += 1) {
    mismatch |= (left[index] ?? 0) ^ (right[index] ?? 0);
  }
  return mismatch === 0;
}
serve(async req=>{
  const secret=Deno.env.get('DISPATCH_WORKER_SECRET');
  if(!secret || !secureMatch(req.headers.get('authorization') ?? '', `Bearer ${secret}`)) throw new HttpError(403,'Accès refusé.');
  await rpc('dispatch_tick',{}); return {ok:true};
});
