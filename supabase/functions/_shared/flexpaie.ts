import { admin, HttpError, request, rpc } from './server.ts';
export function credentials() {
  const token = Deno.env.get('FLEXPAIE_BEARER_TOKEN');
  const merchant = Deno.env.get('FLEXPAIE_MERCHANT_CODE');
  if (!token || !merchant) throw new HttpError(503, 'Les recharges sont momentanément indisponibles.');
  return { token, merchant };
}
export async function reconcile(recharge: Record<string, any>, callback: Record<string, unknown> = {}) {
  const { token } = credentials();
  const orderNumber = recharge.flexpaie_reference || callback.orderNumber;
  if (!orderNumber || !/^[a-zA-Z0-9_-]{3,200}$/.test(String(orderNumber))) throw new HttpError(409, 'La référence du paiement est en cours de vérification.');
  const check = await request(`https://apicheck.flexpaie.com/api/rest/v1/check/${encodeURIComponent(String(orderNumber))}`, { headers: { Authorization: `Bearer ${token}` } });
  const tx = check.transaction;
  if (String(check.code) !== '0' || !tx) return { status: recharge.status, message: 'Nous vérifions votre paiement.' };
  if (tx.reference !== recharge.reference || String(tx.orderNumber) !== String(orderNumber) || Number(tx.amount) !== Number(recharge.amount) || tx.currency !== recharge.currency) throw new HttpError(409, 'Les informations du paiement ne correspondent pas. Le support doit vérifier la transaction.');
  const status = String(tx.status) === '0' ? 'success' : String(tx.status) === '1' ? 'failed' : 'pending';
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(JSON.stringify({ tx, callback }))));
  const eventKey = Array.from(hash, x => x.toString(16).padStart(2, '0')).join('');
  return await rpc('settle_recharge', { p_id: recharge.id, p_reference: tx.reference, p_amount: tx.amount, p_currency: tx.currency, p_order_number: String(orderNumber), p_status: status, p_event_key: eventKey, p_payload: { verified: check, callback } });
}
export async function findRecharge(id: string) {
  const { data, error } = await admin.from('recharge_requests').select('*').eq('id', id).single();
  if (error) throw new HttpError(404, 'Recharge introuvable.'); return data;
}
