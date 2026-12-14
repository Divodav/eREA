/**
 * Matrice unique des droits eREA Admin.
 *
 * Cette matrice est utilisée par l'interface (navigation, actions, colonnes).
 * Elle ne remplace jamais la sécurité serveur : `admin_access()`, les RLS,
 * `admin_action` et les Edge Functions restent l'autorité finale. Elle sert à
 * ne pas proposer une action qui serait de toute façon refusée.
 */

export const ROLES = ['super_admin', 'support', 'finance', 'read_only'];

export const ROLE_LABELS = {
  super_admin: 'Super administrateur',
  support: 'Support',
  finance: 'Finance',
  read_only: 'Lecture seule',
};

export const ROLE_SHORT = {
  super_admin: 'Super admin',
  support: 'Support',
  finance: 'Finance',
  read_only: 'Lecture',
};

const ALL = [...ROLES];
const OPS = ['super_admin', 'support'];
const OPERATORS = ['super_admin', 'support', 'finance'];
const MONEY = ['super_admin', 'finance'];
const SYSTEM = ['super_admin'];
const EXPORTERS = ['super_admin', 'support', 'finance'];

/** Sections lisibles par rôle (aligné sur les politiques RLS). */
export const SECTION_ACCESS = {
  dashboard: ALL,
  queues: OPERATORS,
  live: OPS,
  search: OPS,
  clients: OPS,
  pros: OPS,
  orders: OPS,
  reviews: OPS,
  settings: ALL,
  kyc: OPS,
  disputes: OPS,
  finance: MONEY,
  transactions: MONEY,
  recharges: MONEY,
  debts: MONEY,
  admins: SYSTEM,
  audit: SYSTEM,
  // Les documents KYC sont en plus restreints par la RLS : finance exclu.
  documents: ['super_admin', 'support'],
};

/** Capacités d'écriture : une seule case par rôle, jamais de cumul implicite. */
export const ACTION_ACCESS = {
  approve_kyc: ['super_admin', 'support'],
  reject_kyc: ['super_admin', 'support'],
  suspend: ['super_admin', 'support'],
  reactivate: ['super_admin', 'support'],
  assign_dispute: ['super_admin', 'support'],
  resolve_dispute: ['super_admin', 'support'],
  note_dispute: ['super_admin', 'support'],
  moderate_review: ['super_admin', 'support'],
  adjust_wallet: ['super_admin', 'finance'],
  reconcile_recharge: ['super_admin', 'finance'],
  retry_recharge: ['super_admin', 'finance'],
  settings: ['super_admin'],
  membership: ['super_admin'],
  invite_admin: ['super_admin'],
  export: EXPORTERS,
};

export function canRead(role, section) {
  if (!ROLES.includes(role)) return false;
  const key = section === '' || section === 'dashboard' ? 'dashboard' : section;
  const allowed = SECTION_ACCESS[key];
  if (!allowed) return false;
  return allowed.includes(role);
}

export function can(role, capability) {
  if (!ROLES.includes(role)) return false;
  if (role === 'super_admin') return capability !== undefined && capability !== null;
  if (role === 'read_only') return false;
  return capability === role;
}

export function canAct(role, action) {
  if (!ROLES.includes(role)) return false;
  const allowed = ACTION_ACCESS[action];
  if (!allowed) return false;
  return allowed.includes(role);
}

export function canEditSettings(role) {
  return canAct(role, 'settings');
}

/** Rôles dont les données personnelles sont masquées par défaut. */
export function masksPii(role) {
  return role !== 'super_admin';
}

/** Une action est-elle visible dans l'interface pour ce rôle ? */
export function actionsFor(role, actions) {
  return actions.filter((action) => canAct(role, action));
}

/** Sections lisibles par un rôle (utile pour les tests et les écrans de synthèse). */
export function sectionsForRole(role) {
  if (!ROLES.includes(role)) return [];
  return Object.keys(SECTION_ACCESS).filter((section) => canRead(role, section));
}

export const NAVIGATION = [
  {
    group: 'Pilotage',
    items: [
      { to: '/', label: 'Tableau de bord', section: 'dashboard', icon: 'LayoutDashboard' },
      { to: '/queues', label: 'Files prioritaires', section: 'queues', icon: 'ListChecks' },
      { to: '/live', label: 'Carte live', section: 'live', icon: 'MapPin' },
      { to: '/search', label: 'Recherche', section: 'search', icon: 'Search' },
    ],
  },
  {
    group: 'Support',
    items: [
      { to: '/clients', label: 'Clients', section: 'clients', icon: 'Users' },
      { to: '/pros', label: 'Professionnels', section: 'pros', icon: 'Scissors' },
      { to: '/kyc', label: 'Validations KYC', section: 'kyc', icon: 'ShieldCheck' },
      { to: '/orders', label: 'Commandes', section: 'orders', icon: 'ClipboardList' },
      { to: '/disputes', label: 'Litiges', section: 'disputes', icon: 'MessageSquare' },
      { to: '/reviews', label: 'Avis', section: 'reviews', icon: 'Star' },
    ],
  },
  {
    group: 'Finance',
    items: [
      { to: '/finance', label: 'Synthèse finance', section: 'finance', icon: 'Wallet' },
      { to: '/transactions', label: 'Mouvements wallet', section: 'transactions', icon: 'ArrowLeftRight' },
      { to: '/recharges', label: 'Recharges Flexpaie', section: 'recharges', icon: 'Smartphone' },
      { to: '/debts', label: 'Commissions à régulariser', section: 'debts', icon: 'AlertTriangle' },
    ],
  },
  {
    group: 'Système',
    items: [
      { to: '/settings', label: 'Paramètres', section: 'settings', icon: 'Settings' },
      { to: '/admins', label: 'Administrateurs', section: 'admins', icon: 'Shield' },
      { to: '/audit', label: 'Journal d’audit', section: 'audit', icon: 'History' },
    ],
  },
];

export function navigationFor(role) {
  return NAVIGATION.map((group) => ({
    ...group,
    items: group.items.filter((item) => canRead(role, item.section)),
  })).filter((group) => group.items.length > 0);
}
