import { admin, HttpError, json, serve } from '../_shared/server.ts';
import { reconcile } from '../_shared/flexpaie.ts';
serve(async req => {
  const callback = await json(req);
  if (typeof callback.reference!=='string' || !/^EREA_[a-f0-9]{32}$/.test(callback.reference)) throw new HttpError(400,'Référence invalide.');
  const {data,error}=await admin.from('recharge_requests').select('*').eq('reference',callback.reference).single();
  if(error) throw new HttpError(404,'Recharge introuvable.');
  // The merchant documentation has no signed callback contract. Never trust its success code.
  await reconcile(data,callback);
  return {received:true};
});
