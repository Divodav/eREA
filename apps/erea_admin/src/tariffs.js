// Tarif unique des prestations (CDF), fixé dans la console.

/** Libellés des prestations, dans l'ordre affiché aux clients. */
export const SERVICE_LABELS = {
  coiffure_homme: 'Coiffure homme',
  nails: 'Manucure',
  makeup: 'Maquillage',
};

export const TARIFF_MIN = 1000;
export const TARIFF_MAX = 1000000;

/** Contrôle partagé avec le serveur (admin_action « service_tariff »). */
export function tariffError(value) {
  const amount = Number(value);
  if (!Number.isInteger(amount)) return 'Saisissez un montant entier en CDF.';
  if (amount < TARIFF_MIN || amount > TARIFF_MAX) {
    return 'Le tarif doit être compris entre 1 000 et 1 000 000 CDF.';
  }
  return '';
}
