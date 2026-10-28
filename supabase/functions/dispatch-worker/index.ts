import { HttpError, rpc, serve } from '../_shared/server.ts';
serve(async req=>{
  const secret=Deno.env.get('DISPATCH_WORKER_SECRET');
  if(!secret || req.headers.get('authorization')!==`Bearer ${secret}`) throw new HttpError(403,'Accès refusé.');
  await rpc('dispatch_tick',{}); return {ok:true};
});
