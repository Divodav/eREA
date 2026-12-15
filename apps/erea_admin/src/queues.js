import { db } from './backend.js';
import { canRead } from './capabilities.js';
import { money } from './format.js';
import { profileTableFor } from './profile-source.js';

const MINUTE = 60;
const HOUR = 3600;

/** Délais cibles par file : à valider avec le métier (plan §8). */
export const QUEUES = [
  {
    id: 'kyc',
    label: 'Identités à valider',
    description: 'Dossiers KYC reçus, en attente de décision.',
    section: 'kyc',
    sla: 24 * HOUR,
    icon: 'ShieldCheck',
    href: (id) => `/kyc/${id}`,
    severity: 'high',
  },
  {
    id: 'orders_pending',
    label: 'Commandes sans professionnel',
    description: 'Demandes en recherche active, sans artisan assigné.',
    section: 'orders',
    sla: 10 * MINUTE,
    icon: 'ClipboardList',
    href: (id) => `/orders/${id}`,
    severity: 'high',
  },
  {
    id: 'disputes',
    label: 'Litiges ouverts',
    description: 'Dossiers à assigner, instruire ou clôturer.',
    section: 'disputes',
    sla: 4 * HOUR,
    icon: 'MessageSquare',
    href: (id) => `/disputes/${id}`,
    severity: 'high',
  },
  {
    id: 'recharges',
    label: 'Recharges à rapprocher',
    description: 'Paiements Mobile Money en attente ou indéterminés.',
    section: 'recharges',
    sla: 15 * MINUTE,
    icon: 'Smartphone',
    href: (id) => `/recharges/${id}`,
    severity: 'high',
  },
  {
    id: 'reviews',
    label: 'Avis signalés',
    description: 'Contenus à examiner avant publication.',
    section: 'reviews',
    sla: 24 * HOUR,
    icon: 'Star',
    href: (id) => `/reviews/${id}`,
    severity: 'medium',
  },
  {
    id: 'suspended',
    label: 'Comptes suspendus',
    description: 'Suspensions à confirmer, réviser ou lever.',
    section: 'clients',
    sla: 48 * HOUR,
    icon: 'Users',
    href: (id) => `/clients/${id}`,
    severity: 'low',
  },
  {
    id: 'stale_live',
    label: 'Positions interrompues',
    description: 'Pros marqués en ligne dont la position n’a pas été actualisée.',
    section: 'live',
    sla: 5 * MINUTE,
    icon: 'MapPin',
    href: (id) => `/pros/${id}`,
    severity: 'medium',
  },
];

async function namesFor(role, ids) {
  const unique = [...new Set(ids.filter(Boolean))];
  if (!unique.length) return new Map();
  const { data, error } = await db.from(profileTableFor(role)).select('id,full_name').in('id', unique);
  if (error) throw error;
  return new Map((data ?? []).map((row) => [row.id, row.full_name]));
}

const LOADERS = {
  async kyc(limit, role) {
    const { data, count, error } = await db
      .from('pro_profiles')
      .select('id,updated_at,document_type', { count: 'exact' })
      .eq('verification_status', 'pending')
      .order('updated_at', { ascending: true })
      .limit(limit);
    if (error) throw error;
    const names = await namesFor(role, (data ?? []).map((row) => row.id));
    return {
      count: count ?? 0,
      items: (data ?? []).map((row) => ({
        id: row.id,
        title: names.get(row.id) ?? 'Artisan sans nom',
        subtitle: `Pièce : ${row.document_type ?? 'non renseignée'}`,
        createdAt: row.updated_at,
        badge: 'pending',
      })),
    };
  },

  async orders_pending(limit) {
    const { data, count, error } = await db
      .from('orders')
      .select('id,created_at,service_type,estimated_price,currency,travel_option', { count: 'exact' })
      .eq('status', 'pending')
      .order('created_at', { ascending: true })
      .limit(limit);
    if (error) throw error;
    return {
      count: count ?? 0,
      items: (data ?? []).map((row) => ({
        id: row.id,
        title: `Commande ${String(row.id).slice(0, 8)}`,
        subtitle: `${row.service_type} · ${row.travel_option} · ${money(row.estimated_price, row.currency)}`,
        createdAt: row.created_at,
        badge: 'pending',
      })),
    };
  },

  async disputes(limit) {
    const { data, count, error } = await db
      .from('disputes')
      .select('id,created_at,reason,status,assigned_to', { count: 'exact' })
      .in('status', ['open', 'in_progress'])
      .order('created_at', { ascending: true })
      .limit(limit);
    if (error) throw error;
    return {
      count: count ?? 0,
      items: (data ?? []).map((row) => ({
        id: row.id,
        title: row.reason || 'Litige sans motif',
        subtitle: row.assigned_to ? 'Dossier assigné' : 'Non assigné',
        createdAt: row.created_at,
        badge: row.status,
      })),
    };
  },

  async recharges(limit, role) {
    const { data, count, error } = await db
      .from('recharge_requests')
      .select('id,created_at,reference,amount,currency,status,operator,pro_id', { count: 'exact' })
      .in('status', ['pending', 'unknown'])
      .order('created_at', { ascending: true })
      .limit(limit);
    if (error) throw error;
    const names = await namesFor(role, (data ?? []).map((row) => row.pro_id));
    return {
      count: count ?? 0,
      items: (data ?? []).map((row) => ({
        id: row.id,
        title: `${row.currency === 'CDF' ? money(row.amount) : 'Opération antérieure à rapprocher'} · ${names.get(row.pro_id) ?? 'Pro'}`,
        subtitle: `${row.reference} · ${row.operator}`,
        createdAt: row.created_at,
        badge: row.status,
      })),
    };
  },

  async reviews(limit) {
    const { data, count, error } = await db
      .from('reviews')
      .select('id,created_at,rating,comment,status', { count: 'exact' })
      .eq('status', 'reported')
      .order('created_at', { ascending: true })
      .limit(limit);
    if (error) throw error;
    return {
      count: count ?? 0,
      items: (data ?? []).map((row) => ({
        id: row.id,
        title: `${row.rating}/5 · ${String(row.comment ?? '').slice(0, 70) || 'Sans commentaire'}`,
        subtitle: 'Avis signalé par un utilisateur',
        createdAt: row.created_at,
        badge: 'reported',
      })),
    };
  },

  async suspended(limit, role) {
    const { data, count, error } = await db
      .from(profileTableFor(role))
      .select('id,created_at,full_name,suspension_reason', { count: 'exact' })
      .eq('is_suspended', true)
      // Compte unique : un compte pro est aussi client. Seuls les
      // administrateurs sont exclus de cette file.
      .in('role', ['client', 'pro'])
      .order('created_at', { ascending: false })
      .limit(limit);
    if (error) throw error;
    return {
      count: count ?? 0,
      items: (data ?? []).map((row) => ({
        id: row.id,
        title: row.full_name || 'Compte eREA',
        subtitle: row.suspension_reason || 'Motif non renseigné',
        createdAt: row.created_at,
        badge: 'suspended',
      })),
    };
  },

  async stale_live(limit, role) {
    const threshold = new Date(Date.now() - 2 * 60 * 1000).toISOString();
    const { data, count, error } = await db
      .from('pro_profiles')
      .select('id,heartbeat_at,is_live', { count: 'exact' })
      .eq('is_live', true)
      .lt('heartbeat_at', threshold)
      .order('heartbeat_at', { ascending: true })
      .limit(limit);
    if (error) throw error;
    const names = await namesFor(role, (data ?? []).map((row) => row.id));
    return {
      count: count ?? 0,
      items: (data ?? []).map((row) => ({
        id: row.id,
        title: names.get(row.id) ?? 'Professionnel',
        subtitle: 'Position non actualisée depuis plus de 2 minutes',
        createdAt: row.heartbeat_at,
        badge: 'unknown',
      })),
    };
  },
};

export function queuesFor(role) {
  return QUEUES.filter((queue) => canRead(role, queue.section)).map((queue) => ({
    ...queue,
    load: (limit) => LOADERS[queue.id](limit, role),
  }));
}

export async function loadQueue(queue, limit = 4) {
  return queue.load(limit);
}

export async function loadQueues(role, { limit = 4 } = {}) {
  const definitions = queuesFor(role);
  const results = await Promise.all(
    definitions.map(async (queue) => {
      try {
        const result = await loadQueue(queue, limit);
        return { ...queue, ...result, error: '' };
      } catch (error) {
        return { ...queue, count: 0, items: [], error: error.message };
      }
    })
  );
  return results;
}

/** Tri des files par urgence relative (dépassement de délai). */
export function queueUrgency(queue, now = Date.now()) {
  if (!queue.items?.length) return 0;
  const oldest = Math.min(
    ...queue.items.map((item) => (item.createdAt ? new Date(item.createdAt).getTime() : now))
  );
  const age = (now - oldest) / 1000;
  return queue.sla ? age / queue.sla : 0;
}
