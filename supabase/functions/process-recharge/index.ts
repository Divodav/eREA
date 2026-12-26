import { admin, HttpError, json, rpc, send, serve, url, user } from '../_shared/server.ts';
import { credentials } from '../_shared/flexpaie.ts';
import { mobileMoneyBody, PAYMENT_URL, readPaymentResponse } from '../_shared/flexpaie_protocol.ts';

serve(async req => {
  const { id } = await user(req);
  const input = await json(req);
  const phone = String(input.phone ?? '').replace(/^\+/, '');
  const amount = Number(input.amount);
  const key = String(input.idempotency_key ?? '');
  if (!/^243[0-9]{9}$/.test(phone) || input.currency !== 'CDF' ||
      !['mpesa', 'orange', 'airtel', 'afrimoney'].includes(input.operator) ||
      !Number.isSafeInteger(amount) || amount < 15000 ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(key)) {
    throw new HttpError(400, 'Vérifiez le montant (minimum 15 000 CDF), l’opérateur et le numéro.');
  }

  const intent = await rpc('begin_recharge', {
    p_pro: id,
    p_amount: amount,
    p_currency: input.currency,
    p_phone: phone,
    p_operator: input.operator,
    p_key: key,
  });
  // Une demande déjà envoyée à FlexPay (même clé) n'est jamais renvoyée :
  // cela éviterait un second débit Mobile Money.
  if (intent.status !== 'pending' || intent.initiated_at != null) return intent;
  const { token, merchant } = credentials();
  if (!await rpc('claim_recharge', { p_id: intent.id })) return intent;
  try {
    const response = await send(PAYMENT_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify(mobileMoneyBody({
        merchant,
        reference: intent.reference,
        phone,
        amount: intent.amount,
        currency: intent.currency,
        callbackUrl: `${url}/functions/v1/flexpaie-webhook`,
      })),
    }, 25000);
    const body = await response.json().catch(() => null);
    const { status, message, orderNumber } = readPaymentResponse(response.status, body);
    if (status !== 'pending') {
      console.error('flexpaie_payment_not_accepted', {
        recharge: intent.id,
        http: response.status,
        code: body?.code ?? null,
        fields: body && typeof body === 'object' ? Object.keys(body).slice(0, 12) : null,
        message: status === 'failed' ? message : null,
      });
    }
    const { data, error } = await admin.from('recharge_requests').update({
      // Sans numéro reçu, garder celui que le webhook a pu enregistrer entre-temps.
      ...(orderNumber ? { flexpaie_reference: orderNumber } : {}),
      status,
      message,
      updated_at: new Date().toISOString(),
    }).eq('id', intent.id).in('status', ['pending', 'unknown']).select().maybeSingle();
    if (error) throw error;
    return data ?? (await admin.from('recharge_requests').select('*').eq('id', intent.id).single()).data;
  } catch (e) {
    console.error('flexpaie_payment_unconfirmed', { recharge: intent.id, name: (e as Error).name });
    await admin.from('recharge_requests').update({
      status: 'unknown',
      message: 'Aucune confirmation définitive reçue. Vérifiez votre solde Mobile Money avant de relancer.',
    }).eq('id', intent.id).eq('status', 'pending');
    return {
      ...intent,
      status: 'unknown',
      message: 'Nous vérifions votre demande. Ne payez pas une seconde fois.',
    };
  }
});
