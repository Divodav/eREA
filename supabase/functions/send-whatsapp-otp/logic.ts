// Fonctions pures du hook WhatsApp, testées par logic.test.ts.

/** Normalise un numéro au format E.164 (« +243812345678 »), ou renvoie null. */
export function normalizeE164(input: string): string | null {
  let digits = (input ?? '').replace(/[^0-9+]/g, '');
  if (digits.startsWith('+')) digits = digits.slice(1);
  if (digits.includes('+')) return null;
  if (digits.startsWith('00')) digits = digits.slice(2);
  // Numéro congolais saisi en national : 0812345678 ou 812345678.
  if (/^0[0-9]{9}$/.test(digits)) digits = `243${digits.slice(1)}`;
  else if (/^[89][0-9]{8}$/.test(digits)) digits = `243${digits}`;
  if (!/^[1-9][0-9]{7,14}$/.test(digits)) return null;
  if (digits.startsWith('243') && !/^243[0-9]{9}$/.test(digits)) return null;
  return `+${digits}`;
}

export function isAllowedCountry(e164: string, countryCodes: string[]): boolean {
  return countryCodes.some((code) => e164.startsWith(`+${code}`));
}

/** Corps de l'appel Kapso : modèle AUTHENTICATION avec bouton « copier le code ». */
export function otpTemplatePayload(e164: string, otp: string, name: string, language: string) {
  return {
    messaging_product: 'whatsapp',
    to: e164.replace(/^\+/, ''),
    type: 'template',
    template: {
      name,
      language: { code: language },
      components: [
        { type: 'body', parameters: [{ type: 'text', text: otp }] },
        { type: 'button', sub_type: 'otp', index: '0', parameters: [{ type: 'text', text: otp }] },
      ],
    },
  };
}

type KapsoError = { error?: { message?: string; code?: number | string } | string; code?: string };

/** Traduit une erreur Kapso en réponse du hook (message lisible par l'utilisateur). */
export function kapsoFailure(status: number, body: KapsoError): { status: number; code: string; message: string } {
  const metaCode = typeof body?.error === 'object' ? String(body.error?.code ?? '') : '';
  const code = String(body?.code ?? (metaCode || status));
  // 131026 : le destinataire n'a pas WhatsApp ou ne peut pas recevoir le message.
  if (metaCode === '131026' || metaCode === '131030') {
    return { status: 400, code, message: 'Ce numéro ne semble pas utiliser WhatsApp. Vérifiez-le ou connectez-vous par email.' };
  }
  if (status === 400 || status === 404 || status === 422) {
    return { status: 400, code, message: 'Le code WhatsApp n’a pas pu être envoyé à ce numéro. Vérifiez-le puis réessayez.' };
  }
  if (status === 429 || metaCode === '130429' || metaCode === '131056') {
    return { status: 429, code, message: 'Trop d’envois vers ce numéro. Patientez quelques minutes avant de réessayer.' };
  }
  // 401 (clé), 402 (facturation Meta), 423 (compte en revue) : problème côté eREA.
  return { status: 503, code, message: 'L’envoi du code WhatsApp est momentanément indisponible. Connectez-vous par email ou réessayez plus tard.' };
}
