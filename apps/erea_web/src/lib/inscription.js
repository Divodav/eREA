// Règles de l'inscription Pro sur le web, sans dépendance React : testées par
// `npm test`. Elles reprennent celles de l'app ; le serveur (save_profile,
// save_services, save_salon, submit_kyc) reste l'autorité finale.

export const SERVICE_IDS = ['coiffure_homme', 'nails', 'makeup'];

export const DOCUMENT_TYPES = [
  { id: 'voter_card', label: 'Carte d’électeur' },
  { id: 'passport', label: 'Passeport' },
  { id: 'national_id', label: 'Carte nationale' },
];

export const DOCUMENT_KINDS = ['front', 'back', 'selfie'];

export const DAYS = [
  ['Lun', 'Lundi'], ['Mar', 'Mardi'], ['Mer', 'Mercredi'], ['Jeu', 'Jeudi'],
  ['Ven', 'Vendredi'], ['Sam', 'Samedi'], ['Dim', 'Dimanche'],
];

export const STEPS = ['profil', 'services', 'salon', 'identite', 'envoi'];

const FLAG_KEY = 'erea:inscription-pro';
const FLAG_TTL = 30 * 60 * 1000;

/** Mémorise qu'une connexion Google est partie de la page d'inscription. */
export function writeSignupFlag(storage, now = Date.now()) {
  try { storage.setItem(FLAG_KEY, String(now)); } catch { /* stockage indisponible */ }
}

export function readSignupFlag(storage, now = Date.now()) {
  try {
    const started = Number(storage.getItem(FLAG_KEY));
    return started > 0 && now - started >= 0 && now - started < FLAG_TTL;
  } catch {
    return false;
  }
}

export function clearSignupFlag(storage) {
  try { storage.removeItem(FLAG_KEY); } catch { /* stockage indisponible */ }
}

/** L'adresse porte-t-elle le résultat d'une connexion (réussie ou non) ? */
export function isAuthReturn(hash = '', search = '') {
  const fragment = new URLSearchParams(String(hash).replace(/^#/, ''));
  const query = new URLSearchParams(search);
  return ['access_token', 'error', 'error_code'].some((key) => fragment.has(key))
    || ['error', 'error_code'].some((key) => query.has(key));
}

/** Numéro WhatsApp au format du profil : +243 suivi de 9 chiffres. */
export function whatsappNumber(value) {
  let digits = String(value ?? '').replace(/\D/g, '');
  if (digits.startsWith('00243')) digits = digits.slice(2);
  if (digits.startsWith('0')) digits = digits.slice(1);
  if (digits.length === 9) digits = `243${digits}`;
  return /^243\d{9}$/.test(digits) ? `+${digits}` : null;
}

export function accountError({ email, password, accepted, creating }) {
  if (creating && !accepted) return 'Cochez la case pour accepter les conditions avant de créer votre compte.';
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(String(email ?? '').trim())) return 'Indiquez une adresse email valide.';
  if (String(password ?? '').length < 8) return 'Le mot de passe doit avoir 8 caractères minimum.';
  return '';
}

export function profileError({ name, phone, hasPhoto }) {
  if (!hasPhoto) return 'Ajoutez votre photo de profil.';
  const length = String(name ?? '').trim().length;
  if (length < 2 || length > 120) return 'Écrivez votre nom complet, comme sur votre pièce d’identité.';
  if (!whatsappNumber(phone)) return 'Vérifiez votre numéro WhatsApp : 9 chiffres après +243, par exemple 0812345678.';
  return '';
}

/** Le tarif n'est jamais envoyé : eREA le fixe côté serveur. */
export function servicesPayload(selected) {
  return SERVICE_IDS
    .filter((id) => selected.includes(id))
    .map((id) => ({ service_type: id, currency: 'CDF' }));
}

export function defaultHours() {
  return Object.fromEntries(DAYS.map(([key]) => [
    key, { open: key !== 'Dim', start: '09:00', end: '18:00' },
  ]));
}

export function salonError({ name, address, lat, lng, hours }) {
  const length = String(name ?? '').trim().length;
  if (length < 2 || length > 120) return 'Écrivez le nom du salon.';
  if (String(address ?? '').trim().length < 5) return 'Écrivez l’adresse du salon : avenue, numéro et commune.';
  if (!validPosition(lat, lng)) return 'Ajoutez la position du salon. Faites-le quand vous êtes sur place.';
  const open = Object.values(hours ?? {}).filter((day) => day.open);
  if (!open.length) return 'Indiquez au moins un jour d’ouverture.';
  if (open.some((day) => !day.start || !day.end || day.start >= day.end)) {
    return 'Vérifiez les horaires : l’ouverture doit précéder la fermeture.';
  }
  return '';
}

export function validPosition(lat, lng) {
  return Number.isFinite(lat) && Number.isFinite(lng)
    && Math.abs(lat) <= 90 && Math.abs(lng) <= 180;
}

export function salonPayload(salon) {
  return {
    name: salon.name.trim(),
    address: salon.address.trim(),
    lat: salon.lat,
    lng: salon.lng,
    photos: salon.photos ?? [],
    hours: salon.hours,
    share_opening: Boolean(salon.share),
  };
}

export function documentsPayload(documents) {
  return DOCUMENT_KINDS.map((kind) => ({ kind, object_path: documents[kind] }));
}

/** Ce qui est déjà enregistré, étape par étape. */
export function completion({ profile, services, salon, documents }) {
  return {
    profil: Boolean(profile?.avatar_path && profile?.phone_number
      && String(profile?.full_name ?? '').trim().length > 1),
    services: (services ?? []).length > 0,
    salon: Boolean(salon?.is_active),
    identite: DOCUMENT_KINDS.every((kind) => documents?.[kind]),
  };
}

/** Première étape à montrer quand la personne revient sur la page. */
export function resumeStep(done) {
  if (!done.profil) return 'profil';
  if (!done.services) return 'services';
  if (!done.identite) return done.salon ? 'identite' : 'salon';
  return 'envoi';
}

const AUTH_MESSAGES = {
  user_already_exists: 'Un compte existe déjà avec cet email. Choisissez « J’ai déjà un compte ».',
  email_exists: 'Un compte existe déjà avec cet email. Choisissez « J’ai déjà un compte ».',
  invalid_credentials: 'Email ou mot de passe incorrect.',
  weak_password: 'Ce mot de passe est trop simple. Choisissez-en un autre, avec 8 caractères minimum.',
  email_address_invalid: 'Cette adresse email n’est pas acceptée. Vérifiez-la.',
  over_request_rate_limit: 'Trop d’essais. Attendez quelques minutes puis réessayez.',
};

export function friendlyError(error) {
  if (AUTH_MESSAGES[error?.code]) return AUTH_MESSAGES[error.code];
  // P0001 : messages écrits en français par les fonctions eREA.
  if (error?.code === 'P0001' && error.message) return error.message;
  if (error?.code === '42501') return 'Votre session a expiré ou votre compte est suspendu. Reconnectez-vous.';
  if (error?.name === 'PhotoError') return error.message;
  return 'L’opération n’a pas abouti. Vérifiez votre connexion internet puis réessayez.';
}
