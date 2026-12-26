import { admin, HttpError, json, serve } from '../_shared/server.ts';
import { reconcile } from '../_shared/flexpaie.ts';
serve(async req => {
  const callback = await json(req);
  const reference = typeof callback.reference === 'string' ? callback.reference : '';
  // FlexPaie peut renvoyer son propre numéro à la place de notre référence.
  const orderNumber = typeof callback.orderNumber === 'string' ? callback.orderNumber : reference;
  const ours = /^EREA_[a-f0-9]{32}$/.test(reference);
  if (!ours && !/^[a-zA-Z0-9_-]{12,200}$/.test(orderNumber)) throw new HttpError(400, 'Référence invalide.');
  const { data, error } = await admin.from('recharge_requests').select('*')
    .eq(ours ? 'reference' : 'flexpaie_reference', ours ? reference : orderNumber).single();
  if (error) throw new HttpError(404, 'Recharge introuvable.');
  // The merchant documentation has no signed callback contract. Never trust its success code.
  await reconcile(data, callback);
  return { received: true };
});
