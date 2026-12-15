import { money, date, can, canRead, csvContent } from './format.js';
export { money, date, can, canRead } from './format.js';
import { createClient } from '@supabase/supabase-js';

const rawUrl = import.meta.env.VITE_SUPABASE_URL;
const rawKey = import.meta.env.VITE_SUPABASE_ANON_KEY;

function isPublicSupabaseKey(key) {
  if (typeof key !== 'string') return false;
  if (key.startsWith('sb_publishable_')) return key.length > 'sb_publishable_'.length;
  if (key.startsWith('sb_secret_')) return false;
  const segments = key.split('.');
  if (segments.length !== 3) return false;
  try {
    const base64 = segments[1].replace(/-/g, '+').replace(/_/g, '/');
    const payload = JSON.parse(atob(base64.padEnd(Math.ceil(base64.length / 4) * 4, '=')));
    return payload.role === 'anon';
  } catch {
    return false;
  }
}

if (!rawUrl || !isPublicSupabaseKey(rawKey)) {
  throw new Error('Configuration Supabase publique requise (VITE_SUPABASE_URL et VITE_SUPABASE_ANON_KEY).');
}

export const db = createClient(rawUrl, rawKey, {
  auth: {
    // This static SPA has no server session layer to issue HttpOnly cookies.
    // Keep sessions in memory so refresh/close clears credentials instead of
    // leaving refresh tokens available to persistent browser scripts.
    persistSession: false,
    autoRefreshToken: true,
  },
});

export async function rpc(name, args = {}) {
  const { data, error } = await db.rpc(name, args);
  if (error) throw error;
  return data;
}

export async function edge(name, body) {
  let result = await db.functions.invoke(name, { body });
  if (result.error?.context?.status === 401) {
    const refreshed = await db.auth.refreshSession();
    if (refreshed.error || !refreshed.data.session) {
      await db.auth.signOut();
      throw Error('Votre session a expiré. Reconnectez-vous.');
    }
    result = await db.functions.invoke(name, { body });
  }
  const { data, error } = result;
  if (error) {
    let message = error.message;
    const payload = await error.context?.json?.().catch(() => null);
    message = payload?.error ?? message;
    throw Error(message);
  }
  if (data?.error) throw Error(data.error);
  return data;
}

/**
 * Exécute une requête paginée jusqu'à épuisement du résultat filtré.
 * Utilisé pour les exports complets : on n'exporte jamais uniquement la page
 * affichée à l'écran.
 */
export async function fetchAll(buildQuery, { pageSize = 500, max = 10000 } = {}) {
  const rows = [];
  let from = 0;
  while (from < max) {
    const { data, error } = await buildQuery(from, from + pageSize - 1);
    if (error) throw error;
    rows.push(...data);
    if (data.length < pageSize) break;
    from += pageSize;
  }
  return rows;
}

export const labels = {
  pending: 'En attente',
  accepted: 'Acceptée',
  in_progress: 'En prestation',
  completed: 'Terminée',
  cancelled: 'Annulée',
  approved: 'Validé',
  rejected: 'Refusé',
  draft: 'À compléter',
  success: 'Réussie',
  failed: 'Échouée',
  unknown: 'À vérifier',
  published: 'Publié',
  hidden: 'Masqué',
  reported: 'Signalé',
  open: 'Ouvert',
  resolved: 'Résolu',
  live: 'En ligne',
  inactive: 'Hors ligne',
  active: 'Actif',
  suspended: 'Suspendu',
  queued: 'En file',
  offered: 'Proposée',
  expired: 'Expirée',
  declined: 'Refusée',
  client: 'Client',
  pro: 'Professionnel',
  admin: 'Administrateur',
  super_admin: 'Super admin',
  support: 'Support',
  finance: 'Finance',
  read_only: 'Lecture seule',
  coiffure_homme: 'Coiffure homme',
  nails: 'Nails',
  makeup: 'Make-up',
  pro_moves: 'À domicile',
  client_moves: 'Au salon',
  recharge: 'Recharge',
  commission_deduction: 'Commission',
  penalty: 'Pénalité',
  admin_adjustment: 'Ajustement',
  mpesa: 'M-Pesa',
  orange: 'Orange Money',
  airtel: 'Airtel Money',
  afrimoney: 'Afrimoney',
  front: 'Recto',
  back: 'Verso',
  selfie: 'Selfie',
};

/** Libellés lisibles des actions du journal d'audit. */
export const actionLabels = {
  approve_kyc: 'Validation d’identité',
  reject_kyc: 'Refus d’identité',
  suspend: 'Suspension de compte',
  reactivate: 'Réactivation de compte',
  adjust_wallet: 'Ajustement de wallet',
  assign_dispute: 'Assignation de litige',
  resolve_dispute: 'Clôture de litige',
  moderate_review: 'Modération d’avis',
  settings: 'Modification des paramètres',
  service_tariff: 'Tarif d’une prestation',
  membership: 'Modification des droits',
  invite_admin: 'Invitation administrateur',
  admin_invite: 'Invitation administrateur',
  view_kyc_document: 'Consultation d’un document KYC',
  view_dispute_attachment: 'Consultation d’une pièce de litige',
  reconcile_recharge: 'Vérification Flexpaie',
  authorize_recharge_retry: 'Reprise autorisée pour une recharge',
  seed_recette: 'Jeu de données de recette',
};

export function csv(rows, columns, filename = 'erea-export.csv') {
  const content = csvContent(rows, columns);
  const link = document.createElement('a');
  const url = URL.createObjectURL(new Blob([content], { type: 'text/csv;charset=utf-8' }));
  link.href = url;
  link.download = filename;
  link.click();
  URL.revokeObjectURL(url);
}
