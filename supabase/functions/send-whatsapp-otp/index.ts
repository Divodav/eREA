// Send SMS Hook de Supabase Auth : envoie par WhatsApp (Kapso) le code que
// Supabase Auth vient de générer.
//
// Supabase Auth reste seul responsable des codes : génération, expiration,
// validation, tentatives, comptes et sessions. Cette fonction ne crée ni ne
// vérifie aucun code : elle vérifie la signature du hook, normalise le numéro,
// applique une limite anti-abus par numéro, puis transmet le code à Kapso avec
// le modèle WhatsApp de catégorie AUTHENTICATION approuvé par Meta.
//
// Secrets (supabase secrets set …) :
//   SEND_SMS_HOOK_SECRET      secret du hook, au format « v1,whsec_… »
//   KAPSO_API_KEY             clé API du projet Kapso (jamais côté client)
//   KAPSO_PHONE_NUMBER_ID     identifiant du numéro WhatsApp dans Kapso
//   KAPSO_OTP_TEMPLATE_NAME   nom du modèle d'authentification approuvé
//   KAPSO_OTP_TEMPLATE_LANG   langue du modèle (par défaut « fr »)
//   WHATSAPP_OTP_COUNTRY_CODES indicatifs autorisés (par défaut « 243 »)
import { Webhook } from 'npm:standardwebhooks@1.0.0';
import { admin } from '../_shared/server.ts';
import { normalizeE164, otpTemplatePayload, isAllowedCountry, kapsoFailure } from './logic.ts';

const KAPSO_BASE = 'https://api.kapso.ai/meta/whatsapp/v24.0';
const MAX_BODY_BYTES = 16 * 1024;

type HookUser = { id?: string; phone?: string; new_phone?: string };
type HookPayload = { user?: HookUser; sms?: { otp?: string } };

function hookError(status: number, message: string): Response {
  // Format attendu par Supabase Auth : le message est renvoyé à l'application.
  return new Response(JSON.stringify({ error: { http_code: status, message } }), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return hookError(405, 'Méthode refusée.');

  const rawSecret = Deno.env.get('SEND_SMS_HOOK_SECRET') ?? '';
  const apiKey = Deno.env.get('KAPSO_API_KEY') ?? '';
  const phoneNumberId = Deno.env.get('KAPSO_PHONE_NUMBER_ID') ?? '';
  const templateName = Deno.env.get('KAPSO_OTP_TEMPLATE_NAME') ?? '';
  const templateLang = Deno.env.get('KAPSO_OTP_TEMPLATE_LANG') ?? 'fr';
  const countryCodes = (Deno.env.get('WHATSAPP_OTP_COUNTRY_CODES') ?? '243')
    .split(',').map((code) => code.trim()).filter(Boolean);
  if (!rawSecret || !apiKey || !phoneNumberId || !templateName) {
    console.error('whatsapp_otp_misconfigured');
    return hookError(500, 'L’envoi du code WhatsApp est momentanément indisponible.');
  }

  // Corps brut obligatoire pour vérifier la signature (standard webhooks).
  const payload = await req.text();
  if (payload.length > MAX_BODY_BYTES) return hookError(413, 'Requête trop volumineuse.');

  let data: HookPayload;
  try {
    const wh = new Webhook(rawSecret.replace('v1,whsec_', ''));
    data = wh.verify(payload, Object.fromEntries(req.headers)) as HookPayload;
  } catch {
    return hookError(401, 'Signature du hook invalide.');
  }

  const otp = data.sms?.otp ?? '';
  // Changement de numéro : Supabase Auth envoie le code au nouveau numéro.
  const target = normalizeE164(data.user?.new_phone || data.user?.phone || '');
  if (!/^[0-9]{4,10}$/.test(otp) || !target) {
    return hookError(400, 'Numéro WhatsApp invalide. Saisissez un numéro au format +243.');
  }
  if (!isAllowedCountry(target, countryCodes)) {
    return hookError(400, 'La connexion par WhatsApp est réservée aux numéros de la RDC (+243).');
  }

  // Limite par numéro (en plus des limites de Supabase Auth).
  const { data: reservation, error: reserveError } = await admin.rpc('whatsapp_otp_reserve', {
    p_phone: target,
    p_user: data.user?.id ?? null,
  });
  if (reserveError) {
    console.error('whatsapp_otp_reserve_failed', { code: reserveError.code });
    return hookError(500, 'L’envoi du code WhatsApp est momentanément indisponible.');
  }
  if (!reservation?.allowed) {
    return hookError(429, 'Trop de codes demandés pour ce numéro. Réessayez dans une heure.');
  }
  const sendId = reservation.id as number;

  let response: Response;
  try {
    response = await fetch(`${KAPSO_BASE}/${encodeURIComponent(phoneNumberId)}/messages`, {
      method: 'POST',
      headers: { 'X-API-Key': apiKey, 'Content-Type': 'application/json' },
      body: JSON.stringify(otpTemplatePayload(target, otp, templateName, templateLang)),
      redirect: 'error',
      signal: AbortSignal.timeout(10000),
    });
  } catch {
    await admin.rpc('whatsapp_otp_result', { p_id: sendId, p_status: 'failed', p_error: 'network' });
    return hookError(502, 'WhatsApp ne répond pas pour le moment. Réessayez dans un instant.');
  }

  const body = await response.json().catch(() => ({}));
  if (!response.ok) {
    const failure = kapsoFailure(response.status, body);
    console.error('kapso_send_failed', { status: response.status, code: failure.code });
    await admin.rpc('whatsapp_otp_result', { p_id: sendId, p_status: 'failed', p_error: failure.code });
    return hookError(failure.status, failure.message);
  }

  const messageId = body?.messages?.[0]?.id ?? null;
  await admin.rpc('whatsapp_otp_result', { p_id: sendId, p_status: 'sent', p_message_id: messageId });
  return new Response('{}', { status: 200, headers: { 'Content-Type': 'application/json' } });
});
