// Règles de recharge du portail Pro, sans dépendance React : testées par
// `npm test` (node:test). Le serveur (`process-recharge`, `begin_recharge`)
// reste l'autorité finale.

export const MINIMUM_CDF = 5000;
export const MINIMUM_RECHARGE_CDF = 15000;

export function formatCdf(value) {
  const amount = Number(value ?? 0);
  return `${new Intl.NumberFormat('fr-CD', { maximumFractionDigits: 0 }).format(amount)} CDF`;
}

/** Numéro Mobile Money au format FlexPay : 243 suivi de 9 chiffres. */
export function normalizedPhone(value) {
  let digits = String(value ?? '').replace(/\D/g, '');
  if (digits.startsWith('00243')) digits = digits.slice(2);
  if (digits.startsWith('0')) digits = `243${digits.slice(1)}`;
  if (digits.length === 9) digits = `243${digits}`;
  if (!/^243\d{9}$/.test(digits)) {
    throw new Error('Saisissez un numéro Mobile Money RDC valide (+243 et 9 chiffres).');
  }
  return digits;
}

/** Montant saisi (espaces et virgules tolérés) ; NaN si illisible. */
export function parseAmount(value) {
  const cleaned = String(value ?? '').replace(/[\s,]/g, '');
  return cleaned === '' ? Number.NaN : Number(cleaned);
}

export function rechargeAmountError(amount) {
  if (!Number.isInteger(amount) || amount < MINIMUM_RECHARGE_CDF) {
    return 'Le montant minimum est de 15 000 CDF.';
  }
  return '';
}
