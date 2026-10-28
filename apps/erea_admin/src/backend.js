import {money,date,can,csvContent} from './format.js';
export {money,date,can,canRead} from './format.js';
import {createClient} from '@supabase/supabase-js';

const rawUrl = import.meta.env.VITE_SUPABASE_URL;
const rawKey = import.meta.env.VITE_SUPABASE_ANON_KEY;

if (!rawUrl || !rawKey || rawKey.startsWith('sb_secret_')) {
  throw new Error('Configuration Supabase publique requise (VITE_SUPABASE_URL et VITE_SUPABASE_ANON_KEY).');
}

export const db = createClient(rawUrl, rawKey);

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
    try {
      const payload = await error.context.json();
      message = payload.error ?? message;
    } catch {}
    throw Error(message);
  }
  if (data?.error) throw Error(data.error);
  return data;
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
  afrimoney: 'Afrimoney'
};

export function csv(rows, columns) {
  const content = csvContent(rows, columns);
  const link = document.createElement('a');
  const url = URL.createObjectURL(new Blob([content], { type: 'text/csv;charset=utf-8' }));
  link.href = url;
  link.download = 'erea-export.csv';
  link.click();
  URL.revokeObjectURL(url);
}
