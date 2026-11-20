import React, { useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  ArrowRight,
  ChevronRight,
  ClipboardList,
  MapPin,
  MessageSquare,
  RefreshCw,
  ShieldCheck,
  Smartphone,
  Star,
  Users,
} from 'lucide-react';
import { rpc } from '../backend.js';
import { canRead, ROLE_SHORT } from '../capabilities.js';
import { slaInfo, timeOnly } from '../format.js';
import { useAuth } from '../auth.jsx';
import { loadQueues } from '../queues.js';
import { useRemote } from '../components/useRemote.js';
import {
  Badge,
  Button,
  Card,
  ErrorBanner,
  Loading,
  PageHead,
  Segmented,
  StatCard,
} from '../components/ui.jsx';
import { BarsChart, FinanceSplit, ServiceMix } from '../components/Charts.jsx';

const QUEUE_ICONS = {
  kyc: ShieldCheck,
  orders_pending: ClipboardList,
  disputes: MessageSquare,
  recharges: Smartphone,
  reviews: Star,
  suspended: Users,
  stale_live: MapPin,
};

function QueuePreview({ queues, loading, role }) {
  if (loading && !queues.length) {
    return <Loading label="Évaluation des files…" />;
  }
  if (!queues.length) {
    return (
      <p className="muted" style={{ fontSize: 12 }}>
        Aucune file n’est accessible avec le rôle {ROLE_SHORT[role] ?? role}.
      </p>
    );
  }
  return (
    <div className="queue-list" style={{ margin: '0 -18px -18px' }}>
      {queues.map((queue) => {
        const Icon = QUEUE_ICONS[queue.id] ?? ClipboardList;
        const oldest = queue.items[0];
        const sla = oldest ? slaInfo(oldest.createdAt, queue.sla) : null;
        const late = sla?.state === 'breach';
        return (
          <Link
            key={queue.id}
            to={`/queues?q=${queue.id}`}
            className="queue-row"
            aria-label={`Ouvrir la file ${queue.label}`}
          >
            <span className={`queue-glyph ${late ? 'gold' : ''}`.trim()}>
              <Icon size={15} aria-hidden="true" />
            </span>
            <div className="queue-main">
              <span className="queue-title">{queue.label}</span>
              <span className="queue-sub">
                {queue.error
                  ? queue.error
                  : queue.count === 0
                    ? 'Aucun dossier en attente'
                    : `Plus ancien dossier : ${sla?.label ?? '—'}`}
              </span>
            </div>
            {sla && queue.count > 0 ? (
              <span
                className={`sla ${sla.state}`.trim()}
                title="Ancienneté du plus vieux dossier"
              >
                <span className="dot" aria-hidden="true" />
                {sla.state === 'breach'
                  ? 'En retard'
                  : sla.state === 'warn'
                    ? 'À surveiller'
                    : 'Dans les délais'}
              </span>
            ) : null}
            <span className={`queue-count ${late ? 'alert' : ''}`.trim()}>{queue.count}</span>
            <ChevronRight size={14} aria-hidden="true" style={{ color: 'var(--text-4)' }} />
          </Link>
        );
      })}
    </div>
  );
}

export function Dashboard() {
  const { role } = useAuth();
  const [days, setDays] = useState(7);
  const navigate = useNavigate();

  const summary = useRemote(() => rpc('admin_dashboard', { p_days: days }), [days], {
    pollMs: 60000,
  });
  const queues = useRemote(() => loadQueues(role, { limit: 3 }), [role], { pollMs: 60000 });

  const data = summary.data;
  const queueList = queues.data ?? [];

  const stats = useMemo(() => {
    if (!data) return [];
    const items = [
      {
        label: 'Prestations terminées',
        value: data.completed ?? 0,
        meta: `sur ${days === 1 ? 'la journée' : `${days} jours`}`,
        section: 'orders',
        to: '/orders?status=completed',
        icon: ClipboardList,
      },
      {
        label: 'Pros en ligne',
        value: `${data.live ?? 0}`,
        unit: `/ ${data.pros ?? 0}`,
        meta: (data.live ?? 0) > 0
          ? 'position actualisée < 2 min'
          : 'aucun pro en ligne pour l’instant',
        section: 'live',
        to: '/live',
        icon: MapPin,
      },
    ];
    if (canRead(role, 'kyc')) {
      items.push({
        label: 'Identités à valider',
        value: data.pending_kyc ?? 0,
        meta: 'délai cible 24 h',
        section: 'kyc',
        to: '/kyc',
        icon: ShieldCheck,
      });
    }
    if (canRead(role, 'disputes')) {
      items.push({
        label: 'Litiges ouverts',
        value: data.open_disputes ?? 0,
        meta: 'délai cible 4 h',
        section: 'disputes',
        to: '/disputes',
        icon: MessageSquare,
      });
    }
    if (canRead(role, 'recharges') && !canRead(role, 'kyc')) {
      const rechargeQueue = queueList.find((queue) => queue.id === 'recharges');
      items.push({
        label: 'Recharges à rapprocher',
        value: rechargeQueue?.count ?? 0,
        meta: 'délai cible 15 min',
        section: 'recharges',
        to: '/recharges?status=pending',
        icon: Smartphone,
      });
      items.push({
        label: 'Files en retard',
        value: queueList.filter((queue) => {
          const oldest = queue.items[0];
          return oldest && slaInfo(oldest.createdAt, queue.sla).state === 'breach';
        }).length,
        meta: 'au-delà du délai cible',
        section: 'queues',
        to: '/queues',
        icon: ClipboardList,
      });
    }
    return items.filter((item) => canRead(role, item.section));
  }, [data, days, queueList, role]);

  const lastUpdate = summary.updatedAt;
  const serviceTotal = (data?.services ?? []).reduce(
    (sum, row) => sum + (Number(row.total) || 0),
    0,
  );
  const lateQueues = queueList.filter((queue) => {
    const oldest = queue.items[0];
    return oldest && slaInfo(oldest.createdAt, queue.sla).state === 'breach';
  });

  return (
    <>
      <PageHead
        title="Tableau de bord"
        subtitle="Vue d’exploitation de Kinshasa : activité, files prioritaires et santé du réseau."
        meta={
          canRead(role, 'queues') ? (
            lateQueues.length ? (
              <Badge tone="bad">
                {lateQueues.length} file{lateQueues.length > 1 ? 's' : ''} en retard
              </Badge>
            ) : (
              <Badge tone="good">Files dans les délais</Badge>
            )
          ) : null
        }
        actions={
          <>
            <Segmented
              label="Période d’analyse"
              value={days}
              onChange={(value) => setDays(Number(value))}
              options={[
                { value: 1, label: 'Jour' },
                { value: 7, label: '7 jours' },
                { value: 30, label: '30 jours' },
              ]}
            />
            <Button
              icon={RefreshCw}
              onClick={() => {
                summary.reload();
                queues.reload();
              }}
              loading={summary.loading && Boolean(data)}
            >
              Actualiser
            </Button>
          </>
        }
      />

      <ErrorBanner message={summary.error} onRetry={summary.reload} />
      <ErrorBanner message={queues.error} onRetry={queues.reload} />

      {!data ? (
        <Loading />
      ) : (
        <>
          <div className="stats">
            {stats.map((stat) => (
              <StatCard
                key={stat.label}
                label={stat.label}
                value={stat.value}
                unit={stat.unit}
                meta={stat.meta}
                icon={stat.icon}
                onNavigate={() => navigate(stat.to)}
              />
            ))}
          </div>

          <div className="grid grid-main">
            <Card
              className="card-fill"
              title="Activité des prestations"
              subtitle="Demandes créées et commandes terminées par jour."
              actions={
                <span className="muted" style={{ fontSize: 11 }}>
                  Kinshasa · GMT+1
                </span>
              }
            >
              <BarsChart rows={data.daily ?? []} days={days} />
            </Card>

            {canRead(role, 'queues') && (
              <Card
                title="Files prioritaires"
                subtitle="Le plus ancien dossier de chaque file."
                actions={
                  <Link to="/queues" className="btn btn-ghost btn-sm">
                    Tout voir
                    <ArrowRight size={13} aria-hidden="true" />
                  </Link>
                }
                flush
              >
                <div style={{ padding: '0 18px 14px' }}>
                  <QueuePreview queues={queueList.slice(0, 4)} loading={queues.loading} role={role} />
                </div>
              </Card>
            )}
          </div>

          <div className="grid grid-2">
            <Card
              title="Répartition par service"
              subtitle="Volume de commandes sur la période."
              actions={
                <span className="muted" style={{ fontSize: 11 }}>
                  {serviceTotal} commande{serviceTotal > 1 ? 's' : ''}
                </span>
              }
            >
              <ServiceMix rows={data.services ?? []} />
            </Card>
            {canRead(role, 'finance') && (
              <Card
                title="Finance par devise"
                subtitle="Commissions, recharges et pénalités — jamais additionnées entre devises."
                actions={
                  <Link to="/finance" className="btn btn-ghost btn-sm">
                    Détail finance
                    <ArrowRight size={13} aria-hidden="true" />
                  </Link>
                }
              >
                <FinanceSplit rows={data.finance ?? []} />
              </Card>
            )}
          </div>

          <p className="muted" style={{ marginTop: 16, fontSize: 11 }}>
            Dernière actualisation : {lastUpdate ? timeOnly(lastUpdate) : '—'} ·{' '}
            {import.meta.env.VITE_APP_ENV === 'production'
              ? 'Données PROD'
              : 'Données de développement (projet DEV)'}
            , rafraîchies toutes les 60 s et à chaque retour sur l’onglet.
          </p>
        </>
      )}
    </>
  );
}
