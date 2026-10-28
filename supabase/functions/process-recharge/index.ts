import { admin, HttpError, json, request, rpc, serve, url, user } from '../_shared/server.ts';
import { credentials } from '../_shared/flexpaie.ts';
serve(async req => {
  const { id } = await user(req); const input = await json(req);
  const { token, merchant } = credentials();
  const phone = String(input.phone ?? '').replace(/^\+/,'');
  if (!/^243[0-9]{9}$/.test(phone) || !['USD','CDF'].includes(input.currency) || !['mpesa','orange','airtel','afrimoney'].includes(input.operator) || !Number.isFinite(Number(input.amount)) || Number(input.amount)<=0) throw new HttpError(400,'Vérifiez le montant, la devise et le numéro.');
  const intent = await rpc('begin_recharge',{p_pro:id,p_amount:input.amount,p_currency:input.currency,p_phone:phone,p_operator:input.operator,p_key:input.idempotency_key});
  if (!await rpc('claim_recharge',{p_id:intent.id})) return intent;
  try {
    const result = await request('https://backend.flexpay.cd/api/rest/v1/paymentService',{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${token}`},body:JSON.stringify({merchant,type:'1',reference:intent.reference,phone,amount:String(intent.amount),currency:intent.currency,callbackUrl:`${url}/functions/v1/flexpaie-webhook`})});
    const accepted = String(result.code)==='0' && typeof result.orderNumber==='string' && result.orderNumber.length>0;
    const {data,error}=await admin.from('recharge_requests').update({flexpaie_reference:accepted?result.orderNumber:null,status:accepted?'pending':'failed',message:accepted?'Confirmez sur votre téléphone.':String(result.message ?? 'Paiement refusé'),updated_at:new Date().toISOString()}).eq('id',intent.id).neq('status','success').select().maybeSingle();
    if(error) throw error;
    return data ?? (await admin.from('recharge_requests').select('*').eq('id',intent.id).single()).data;
  } catch {
    await admin.from('recharge_requests').update({status:'unknown',message:'Nous vérifions la réception de votre demande.'}).eq('id',intent.id).eq('status','pending');
    return {...intent,status:'unknown',message:'Nous vérifions votre demande. Ne payez pas une seconde fois.'};
  }
});
