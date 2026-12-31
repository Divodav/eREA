import { assertEquals } from 'jsr:@std/assert@1';
import {
  isAllowedCountry, kapsoFailure, normalizeE164, otpProvider, otpTemplatePayload, otpText,
  wachapAccepted, wachapFailure, wachapTextPayload,
} from './logic.ts';

Deno.test('normalise les numéros congolais en E.164', () => {
  assertEquals(normalizeE164('+243 812 345 678'), '+243812345678');
  assertEquals(normalizeE164('243812345678'), '+243812345678');
  assertEquals(normalizeE164('00243812345678'), '+243812345678');
  assertEquals(normalizeE164('0812345678'), '+243812345678');
  assertEquals(normalizeE164('812345678'), '+243812345678');
  assertEquals(normalizeE164('+33 6 12 34 56 78'), '+33612345678');
});

Deno.test('refuse les numéros invalides', () => {
  assertEquals(normalizeE164(''), null);
  assertEquals(normalizeE164('12'), null);
  assertEquals(normalizeE164('+2438123'), null);
  assertEquals(normalizeE164('+24381234567890'), null);
  assertEquals(normalizeE164('+243+812345678'), null);
});

Deno.test('limite les indicatifs autorisés', () => {
  assertEquals(isAllowedCountry('+243812345678', ['243']), true);
  assertEquals(isAllowedCountry('+33612345678', ['243']), false);
  assertEquals(isAllowedCountry('+33612345678', ['243', '33']), true);
});

Deno.test('construit le modèle AUTHENTICATION Kapso', () => {
  const body = otpTemplatePayload('+243812345678', '123456', 'erea_code', 'fr');
  assertEquals(body.to, '243812345678');
  assertEquals(body.template.name, 'erea_code');
  assertEquals(body.template.language.code, 'fr');
  assertEquals(body.template.components[0].parameters[0].text, '123456');
  assertEquals(body.template.components[1].sub_type, 'otp');
  assertEquals(body.template.components[1].parameters[0].text, '123456');
});

Deno.test('traduit les erreurs Kapso', () => {
  assertEquals(kapsoFailure(400, { error: { code: 131026, message: 'x' } }).status, 400);
  assertEquals(kapsoFailure(402, { error: 'billing', code: 'insufficient_credits' }).status, 503);
  assertEquals(kapsoFailure(402, { error: 'billing', code: 'insufficient_credits' }).code, 'insufficient_credits');
  assertEquals(kapsoFailure(429, {}).status, 429);
  assertEquals(kapsoFailure(401, { error: { message: 'bad key' } }).status, 503);
});

Deno.test('choisit le fournisseur (Kapso par défaut)', () => {
  assertEquals(otpProvider(undefined), 'kapso');
  assertEquals(otpProvider(''), 'kapso');
  assertEquals(otpProvider('kapso'), 'kapso');
  assertEquals(otpProvider(' WaChap '), 'wachap');
  assertEquals(otpProvider('autre'), 'kapso');
});

Deno.test('construit le message WaChap', () => {
  const body = wachapTextPayload('+243812345678', '123456', 'acc-1', 5);
  assertEquals(body.data.accountId, 'acc-1');
  assertEquals(body.data.to, '+243812345678');
  assertEquals(body.data.type, 'text');
  assertEquals(body.data.content.includes('123456'), true);
  assertEquals(body.data.content.includes('5 minutes'), true);
  assertEquals(otpText('9999', Number.NaN).includes('5 minutes'), true);
  assertEquals(otpText('9999', 10).includes('10 minutes'), true);
});

Deno.test('reconnaît un envoi WaChap accepté', () => {
  assertEquals(wachapAccepted(200, { success: true, messageId: 'x' }), true);
  assertEquals(wachapAccepted(200, {}), true);
  assertEquals(wachapAccepted(200, { success: false }), false);
  assertEquals(wachapAccepted(401, { success: false }), false);
});

Deno.test('traduit les erreurs WaChap', () => {
  const key = wachapFailure(401, { code: 'INVALID_SECRET_KEY' });
  assertEquals(key.status, 503);
  assertEquals(key.code, 'INVALID_SECRET_KEY');
  assertEquals(wachapFailure(404, { error: 'ACCOUNT_NOT_FOUND' }).code, 'ACCOUNT_NOT_FOUND');
  assertEquals(wachapFailure(404, { error: 'ACCOUNT_NOT_FOUND' }).status, 503);
  // Quota du forfait atteint : problème côté eREA, pas côté utilisateur.
  assertEquals(wachapFailure(429, { code: 'MESSAGE_LIMIT_REACHED' }).status, 503);
  assertEquals(wachapFailure(429, {}).status, 429);
  assertEquals(wachapFailure(400, { message: 'Number not on WhatsApp' }).status, 400);
  assertEquals(wachapFailure(500, {}).code, '500');
});
