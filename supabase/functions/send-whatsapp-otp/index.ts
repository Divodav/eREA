// Send SMS Hook de Supabase Auth : envoie par WhatsApp le code que
// Supabase Auth vient de générer, par Kapso (API Meta) ou par WaChap.
//
// Supabase Auth reste seul responsable des codes : génération, expiration,
// validation, tentatives, comptes et sessions. Cette fonction ne crée ni ne
// vérifie aucun code : elle vérifie la signature du hook, normalise le numéro,
// applique une limite anti-abus par numéro, puis transmet le code au
// fournisseur choisi.
//
// Secrets (supabase secrets set …) :
//   SEND_SMS_HOOK_SECRET       secret du hook, au format « v1,whsec_… »
//   WHATSAPP_OTP_PROVIDER      « kapso » (par défaut) ou « wachap »
//   WHATSAPP_OTP_FALLBACK      « kapso » pour retenter par Kapso si WaChap est
//                              indisponible (facultatif)
//   WHATSAPP_OTP_COUNTRY_CODES indicatifs autorisés (par défaut « 243 »)
//   WHATSAPP_OTP_TTL_MINUTES   durée de validité affichée (par défaut 5)
// Kapso :
//   KAPSO_API_KEY             clé API du projet Kapso (jamais côté client)
//   KAPSO_PHONE_NUMBER_ID     identifiant du numéro WhatsApp dans Kapso
//   KAPSO_OTP_TEMPLATE_NAME   nom du modèle d'authentification approuvé
//   KAPSO_OTP_TEMPLATE_LANG   langue du modèle (par défaut « fr »)
// WaChap :
//   WACHAP_API_KEY            clé secrète « sk_… » du tableau de bord WaChap
//   WACHAP_ACCOUNT_ID         ID du compte WhatsApp relié dans WaChap
import { Webhook } from 'npm:standardwebhooks@1.0.0';
import { admin } from '../_shared/server.ts';
import {
  isAllowedCountry, kapsoFailure, normalizeE164, otpProvider, otpTemplatePayload,
  wachapAccepted, wachapFailure, wachapTextPayload, type OtpProvider,
} from './logic.ts';

const KAPSO_BASE = 'https://api.kapso.ai/meta/whatsapp/v24.0';
const WACHAP_SEND_URL = 'https://api.wachap.com/v1/whatsapp/messages/send';
const MAX_BODY_BYTES = 16 * 1024;
const UNAVAILABLE = 'L’envoi du code WhatsApp est momentanément indisponible.';

type HookUser = { id?: string; phone?: string; new_phone?: string };
type HookPayload = { user?: HookUser; sms?: { otp?: string } };
type SendResult =
  | { ok: true; messageId: string | null }
  | { ok: false; status: number; code: string; message: string };

function hookError(status: number, message: string): Response {
  // Format attendu par Supabase Auth : le message est renvoyé à l'application.
  return new Response(JSON.stringify({ error: { http_code: status, message } }), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

const env = (name: string, fallback = '') => Deno.env.get(name) ?? fallback;

function kapsoReady(): boolean {
  return Boolean(env('KAPSO_API_KEY') && env('KAPSO_PHONE_NUMBER_ID') && env('KAPSO_OTP_TEMPLATE_NAME'));
}

function wachapReady(): boolean {
  return Boolean(env('WACHAP_API_KEY') && env('WACHAP_ACCOUNT_ID'));
}

function ready(provider: OtpProvider): boolean {
  return provider === 'wachap' ? wachapReady() : kapsoReady();
}

const networkFailure: SendResult = {
  ok: false, status: 502, code: 'network',
  message: 'WhatsApp ne répond pas pour le moment. Réessayez dans un instant.',
};

async function sendKapso(target: string, otp: string): Promise<SendResult> {
  let response: Response;
  try {
    response = await fetch(`${KAPSO_BASE}/${encodeURIComponent(env('KAPSO_PHONE_NUMBER_ID'))}/messages`, {
      method: 'POST',
      headers: { 'X-API-Key': env('KAPSO_API_KEY'), 'Content-Type': 'application/json' },
      body: JSON.stringify(otpTemplatePayload(
        target, otp, env('KAPSO_OTP_TEMPLATE_NAME'), env('KAPSO_OTP_TEMPLATE_LANG', 'fr'),
      )),
      redirect: 'error',
      signal: AbortSignal.timeout(10000),
    });
  } catch {
    return networkFailure;
  }
  const body = await response.json().catch(() => ({}));
  if (!response.ok) {
    const failure = kapsoFailure(response.status, body);
    console.error('kapso_send_failed', { status: response.status, code: failure.code });
    return { ok: false, ...failure };
  }
  return { ok: true, messageId: body?.messages?.[0]?.id ?? null };
}

async function sendWachap(target: string, otp: string): Promise<SendResult> {
  const ttl = Number(env('WHATSAPP_OTP_TTL_MINUTES', '5'));
  let response: Response;
  try {
    response = await fetch(WACHAP_SEND_URL, {
      method: 'POST',
      headers: { Authorization: `Bearer ${env('WACHAP_API_KEY')}`, 'Content-Type': 'application/json' },
      body: JSON.stringify(wachapTextPayload(target, otp, env('WACHAP_ACCOUNT_ID'), ttl)),
      redirect: 'error',
      signal: AbortSignal.timeout(15000),
    });
  } catch {
    return networkFailure;
  }
  const body = await response.json().catch(() => ({}));
  if (!wachapAccepted(response.status, body)) {
    const failure = wachapFailure(response.status, body);
    console.error('wachap_send_failed', { status: response.status, code: failure.code });
    return { ok: false, ...failure };
  }
  return { ok: true, messageId: typeof body?.messageId === 'string' ? body.messageId : null };
}

function send(provider: OtpProvider, target: string, otp: string): Promise<SendResult> {
  return provider === 'wachap' ? sendWachap(target, otp) : sendKapso(target, otp);
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return hookError(405, 'Méthode refusée.');

  const rawSecret = env('SEND_SMS_HOOK_SECRET');
  const provider = otpProvider(env('WHATSAPP_OTP_PROVIDER'));
  const fallback: OtpProvider | null =
    provider === 'wachap' && env('WHATSAPP_OTP_FALLBACK').trim().toLowerCase() === 'kapso' && kapsoReady()
      ? 'kapso' : null;
  const countryCodes = env('WHATSAPP_OTP_COUNTRY_CODES', '243')
    .split(',').map((code) => code.trim()).filter(Boolean);
  if (!rawSecret || !ready(provider)) {
    console.error('whatsapp_otp_misconfigured', { provider });
    return hookError(500, UNAVAILABLE);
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
    return hookError(500, UNAVAILABLE);
  }
  if (!reservation?.allowed) {
    return hookError(429, 'Trop de codes demandés pour ce numéro. Réessayez dans une heure.');
  }
  const sendId = reservation.id as number;

  let result = await send(provider, target, otp);
  let used: OtpProvider = provider;
  // Retour par Kapso seulement si WaChap est indisponible (pas pour un numéro invalide).
  if (!result.ok && fallback && result.status >= 500) {
    console.error('whatsapp_otp_fallback', { from: provider, to: fallback, code: result.code });
    result = await send(fallback, target, otp);
    used = fallback;
  }

  if (!result.ok) {
    await admin.rpc('whatsapp_otp_result', { p_id: sendId, p_status: 'failed', p_error: `${used}:${result.code}` });
    return hookError(result.status, result.message);
  }
  await admin.rpc('whatsapp_otp_result', { p_id: sendId, p_status: 'sent', p_message_id: result.messageId });
  return new Response('{}', { status: 200, headers: { 'Content-Type': 'application/json' } });
});
