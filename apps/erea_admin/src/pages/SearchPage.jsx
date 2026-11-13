import React, { useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import {
  ArrowRight,
  ClipboardList,
  History,
  MessageSquare,
  Search as SearchIcon,
  Smartphone,
  Users,
} from 'lucide-react';
import { db } from '../backend.js';
import { actionLabels } from '../backend.js';
import { useAuth } from '../auth.jsx';
import { canRead, masksPii } from '../capabilities.js';
import { date, formatPhone, maskName, maskPhone, money, relativeTime } from '../format.js';
import { useRemote } from '../components/useRemote.js';
import {
  Badge,
  Card,
  Empty,
  ErrorBanner,
  Loading,
  PageHead,
  StatusBadge,
} from '../components/ui.jsx';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function Search() {
  const [params, setParams] = useSearchParams();
  const { role } = useAuth();
  const initial = params.get('q') ?? '';
  const [term, setTerm] = useState(initial);
  const query = (params.get('q') ?? '').trim();
  const masked = masksPii(role);

  const remote = useRemote(
    async () => {
      if (query.length < 2) return { groups: [], empty: true };
      const clean = query.replace(/[,()%_]/g, ' ').trim();
      const isUuid = UUID.test(clean);
      const like = `%${clean}%`;
      const groups = [];

      const safe = async (name, enabled, run) => {
        if (!enabled) return null;
        try {
          const result = await run();
          return { name, ...result };
        } catch (error) {
          return { name, error: error.message, items: [], count: 0 };
        }
      };

      const accounts = await safe('Comptes', true, async () => {
        let request = db
          .from('profiles')
          .select('id,full_name,phone_number,role,is_suspended,created_at', { count: 'exact' })
          .limit(8);
        request = isUuid
          ? request.eq('id', clean)
          : request.or(`full_name.ilike.${like},phone_number.ilike.${like}`);
        const { data, error, count } = await request;
        if (error) throw error;
        return { items: data ?? [], count: count ?? 0 };
      });
      if (accounts) groups.push(accounts);

      const orders = await safe('Commandes', canRead(role, 'orders') && isUuid, async () => {
        const { data, error, count } = await db
          .from('orders')
          .select('id,created_at,status,service_type,estimated_price,currency', { count: 'exact' })
          .eq('id', clean)
          .limit(8);
        if (error) throw error;
        return { items: data ?? [], count: count ?? 0 };
      });
      if (orders) groups.push(orders);

      const recharges = await safe('Recharges', canRead(role, 'recharges'), async () => {
        let request = db
          .from('recharge_requests')
          .select('id,reference,flexpaie_reference,status,amount,currency,operator,created_at,pro_id', {
            count: 'exact',
          })
          .limit(8);
        request = isUuid
          ? request.eq('id', clean)
          : request.or(`reference.ilike.${like},flexpaie_reference.ilike.${like}`);
        const { data, error, count } = await request;
        if (error) throw error;
        return { items: data ?? [], count: count ?? 0 };
      });
      if (recharges) groups.push(recharges);

      const disputes = await safe('Litiges', canRead(role, 'disputes'), async () => {
        let request = db
          .from('disputes')
          .select('id,created_at,status,reason,assigned_to', { count: 'exact' })
          .limit(8);
        request = isUuid
          ? request.eq('id', clean)
          : request.ilike('reason', like);
        const { data, error, count } = await request;
        if (error) throw error;
        return { items: data ?? [], count: count ?? 0 };
      });
      if (disputes) groups.push(disputes);

      const audit = await safe('Journal d’audit', canRead(role, 'audit'), async () => {
        const { data, error, count } = await db
          .from('admin_audit_log')
          .select('id,created_at,action,target_id,justification,actor_id', { count: 'exact' })
          .or(`action.ilike.${like},justification.ilike.${like}`)
          .order('created_at', { ascending: false })
          .limit(8);
        if (error) throw error;
        return { items: data ?? [], count: count ?? 0 };
      });
      if (audit) groups.push(audit);

      return { groups, empty: false };
    },
    [query, role],
    { pollMs: 0 }
  );

  const total = useMemo(
    () => (remote.data?.groups ?? []).reduce((sum, group) => sum + (group.count ?? 0), 0),
    [remote.data]
  );

  const visibleGroups = useMemo(
    () => (remote.data?.groups ?? []).filter((group) => (group.count ?? 0) > 0 || group.error),
    [remote.data]
  );

  function submit(event) {
    event.preventDefault();
    const next = new URLSearchParams(params);
    if (term.trim()) next.set('q', term.trim());
    else next.delete('q');
    setParams(next, { replace: true });
  }

  return (
    <>
      <PageHead
        title="Recherche"
        breadcrumb={
          <>
            <Link to="/">Tableau de bord</Link>
            <span>/</span>
            <span>Recherche</span>
          </>
        }
        subtitle="Recherche transversale : identifiant, nom, téléphone, référence de recharge ou motif de litige. Les résultats respectent les droits de votre rôle."
      />

      <Card>
        <form onSubmit={submit} className="inline" style={{ gap: 10 }}>
          <div style={{ position: 'relative', flex: 1 }}>
            <SearchIcon
              size={16}
              aria-hidden="true"
              style={{ position: 'absolute', left: 12, top: 11, color: 'var(--text-3)' }}
            />
            <input
              className="input"
              style={{ paddingLeft: 34, minHeight: 38, fontSize: 13 }}
              aria-label="Rechercher"
              placeholder="Nom, téléphone, UUID, référence EREA_…, motif de litige"
              value={term}
              onChange={(event) => setTerm(event.target.value)}
              autoFocus
            />
          </div>
          <button type="submit" className="btn btn-primary">
            Rechercher
          </button>
        </form>
        <p className="muted" style={{ marginTop: 8, fontSize: 11 }}>
          Les identifiants UUID doivent être complets. Les noms et téléphones sont recherchés
          par Correspondance partielle ; les recherches sont limitées à 8 résultats par
          catégorie.
        </p>
      </Card>

      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      {!query ? (
        <div style={{ marginTop: 16 }}>
          <Empty
            title="Commencez votre recherche"
            message="Saisissez au moins deux caractères. Vous pouvez aussi utiliser la palette de commandes avec ⌘K."
          />
          <div className="grid grid-3" style={{ marginTop: 16 }}>
            <Card title="Raccourcis" icon={ClipboardList}>
              <div className="stack" style={{ gap: 8 }}>
                <Link to="/queues" className="btn btn-secondary btn-block">
                  Files prioritaires
                </Link>
                <Link to="/orders" className="btn btn-secondary btn-block">
                  Commandes
                </Link>
                <Link to="/clients" className="btn btn-secondary btn-block">
                  Clients
                </Link>
              </div>
            </Card>
            <Card title="Bonnes pratiques" icon={SearchIcon}>
              <ul className="stack" style={{ margin: 0, paddingLeft: 16, gap: 6, fontSize: 11.5, color: 'var(--text-2)' }}>
                <li>Recherchez un téléphone au format +243…</li>
                <li>Un UUID de commande s’obtient depuis la fiche client.</li>
                <li>La référence de recharge commence par EREA_.</li>
              </ul>
            </Card>
            <Card title="Confidentialité" icon={Users}>
              <p className="muted" style={{ fontSize: 11.5, lineHeight: 1.6 }}>
                Une recherche ne révèle jamais l’existence d’un compte auquel votre rôle n’a
                pas accès : les catégories non autorisées sont absentes des résultats.
              </p>
            </Card>
          </div>
        </div>
      ) : remote.loading && !remote.data ? (
        <Loading />
      ) : total === 0 ? (
        <div style={{ marginTop: 16 }}>
          <Empty
            title="Aucun résultat"
            message={`Aucun dossier ne correspond à « ${query} » avec les droits du rôle ${role}.`}
          />
        </div>
      ) : (
        <div className="stack" style={{ marginTop: 16, gap: 16 }}>
          <p className="muted" style={{ fontSize: 11.5 }}>
            {total} résultat{total > 1 ? 's' : ''} pour « {query} ».
          </p>
          {visibleGroups.map((group) => (
            <Card
              key={group.name}
              title={group.name}
              subtitle={`${group.count} correspondance${group.count > 1 ? 's' : ''}, ${Math.min(8, group.items.length)} affichée${group.items.length > 1 ? 's' : ''}`}
              icon={
                group.name === 'Comptes'
                  ? Users
                  : group.name === 'Commandes'
                    ? ClipboardList
                    : group.name === 'Recharges'
                      ? Smartphone
                      : group.name === 'Litiges'
                        ? MessageSquare
                        : History
              }
            >
              {group.error ? (
                <p className="muted" style={{ fontSize: 12 }}>
                  Lecture impossible : {group.error}
                </p>
              ) : group.items.length === 0 ? (
                <p className="muted" style={{ fontSize: 12 }}>
                  Aucune correspondance dans cette catégorie.
                </p>
              ) : (
                <div className="stack" style={{ gap: 8 }}>
                  {group.items.map((item) => (
                    <SearchRow key={item.id} group={group.name} item={item} masked={masked} role={role} />
                  ))}
                </div>
              )}
            </Card>
          ))}
        </div>
      )}
    </>
  );
}

function SearchRow({ group, item, masked, role }) {
  if (group === 'Comptes') {
    const isPro = item.role === 'pro';
    const href = isPro ? `/pros/${item.id}` : `/clients/${item.id}`;
    return (
      <Link to={href} className="queue-row" style={{ border: '1px solid var(--line)', borderRadius: 10 }}>
        <span className="queue-glyph">
          <Users size={14} aria-hidden="true" />
        </span>
        <div className="queue-main">
          <span className="queue-title">{masked ? maskName(item.full_name) : item.full_name}</span>
          <span className="queue-sub">
            {masked ? maskPhone(item.phone_number) : formatPhone(item.phone_number)} ·{' '}
            {item.role === 'pro' ? 'Professionnel' : item.role === 'admin' ? 'Administrateur' : 'Client'} ·{' '}
            {relativeTime(item.created_at)}
          </span>
        </div>
        {item.is_suspended ? <Badge tone="bad">Suspendu</Badge> : null}
        <ArrowRight size={14} aria-hidden="true" style={{ color: 'var(--text-4)' }} />
      </Link>
    );
  }

  if (group === 'Commandes') {
    return (
      <Link to={`/orders/${item.id}`} className="queue-row" style={{ border: '1px solid var(--line)', borderRadius: 10 }}>
        <span className="queue-glyph">
          <ClipboardList size={14} aria-hidden="true" />
        </span>
        <div className="queue-main">
          <span className="queue-title mono">{item.id}</span>
          <span className="queue-sub">
            {date(item.created_at)} · {money(item.estimated_price, item.currency)}
          </span>
        </div>
        <StatusBadge value={item.status} />
        <ArrowRight size={14} aria-hidden="true" style={{ color: 'var(--text-4)' }} />
      </Link>
    );
  }

  if (group === 'Recharges') {
    return (
      <Link
        to={`/recharges/${item.id}`}
        className="queue-row"
        style={{ border: '1px solid var(--line)', borderRadius: 10 }}
      >
        <span className="queue-glyph">
          <Smartphone size={14} aria-hidden="true" />
        </span>
        <div className="queue-main">
          <span className="queue-title mono">{item.reference}</span>
          <span className="queue-sub">
            {money(item.amount, item.currency)} · {item.operator} · {relativeTime(item.created_at)}
          </span>
        </div>
        <StatusBadge value={item.status} />
        <ArrowRight size={14} aria-hidden="true" style={{ color: 'var(--text-4)' }} />
      </Link>
    );
  }

  if (group === 'Litiges') {
    return (
      <Link
        to={`/disputes/${item.id}`}
        className="queue-row"
        style={{ border: '1px solid var(--line)', borderRadius: 10 }}
      >
        <span className="queue-glyph">
          <MessageSquare size={14} aria-hidden="true" />
        </span>
        <div className="queue-main">
          <span className="queue-title">{item.reason}</span>
          <span className="queue-sub">
            {relativeTime(item.created_at)} · {item.assigned_to ? 'Assigné' : 'Non assigné'}
          </span>
        </div>
        <StatusBadge value={item.status} />
        <ArrowRight size={14} aria-hidden="true" style={{ color: 'var(--text-4)' }} />
      </Link>
    );
  }

  return (
    <div className="queue-row" style={{ border: '1px solid var(--line)', borderRadius: 10 }}>
      <span className="queue-glyph">
        <History size={14} aria-hidden="true" />
      </span>
      <div className="queue-main">
        <span className="queue-title">{actionLabels[item.action] ?? item.action}</span>
        <span className="queue-sub">
          {date(item.created_at)} · cible {item.target_id ? String(item.target_id).slice(0, 8) : '—'} ·{' '}
          {item.justification ?? 'sans justification'}
        </span>
      </div>
    </div>
  );
}
