import React, { useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import {
  ArrowRight,
  CheckCircle2,
  ClipboardList,
  MapPin,
  MessageSquare,
  RefreshCw,
  ShieldCheck,
  Smartphone,
  Star,
  Users,
} from 'lucide-react';
import { useAuth } from '../auth.jsx';
import { loadQueues } from '../queues.js';
import { slaInfo } from '../format.js';
import { useRemote } from '../components/useRemote.js';
import {
  Badge,
  Button,
  Card,
  Empty,
  ErrorBanner,
  Loading,
  PageHead,
  Segmented,
  StatCard,
  Tabs,
} from '../components/ui.jsx';

const ICONS = {
  kyc: ShieldCheck,
  orders_pending: ClipboardList,
  disputes: MessageSquare,
  recharges: Smartphone,
  reviews: Star,
  suspended: Users,
  stale_live: MapPin,
};

export function Queues() {
  const { role } = useAuth();
  const [params, setParams] = useSearchParams();
  const [slaFilter, setSlaFilter] = useState('all');
  const active = params.get('q') ?? 'all';

  const remote = useRemote(() => loadQueues(role, { limit: 25 }), [role], { pollMs: 45000 });
  const queues = remote.data ?? [];

  const visible = useMemo(() => {
    return queues
      .filter((queue) => (active === 'all' ? true : queue.id === active))
      .map((queue) => ({
        ...queue,
        items: queue.items.filter((item) => {
          if (slaFilter === 'all') return true;
          const state = slaInfo(item.createdAt, queue.sla).state;
          return state === slaFilter;
        }),
      }));
  }, [queues, active, slaFilter]);

  const totals = useMemo(() => {
    let total = 0;
    let late = 0;
    let warn = 0;
    queues.forEach((queue) => {
      total += queue.count ?? 0;
      queue.items.forEach((item) => {
        const state = slaInfo(item.createdAt, queue.sla).state;
        if (state === 'breach') late += 1;
        if (state === 'warn') warn += 1;
      });
    });
    return { total, late, warn };
  }, [queues]);

  return (
    <>
      <PageHead
        title="Files prioritaires"
        subtitle="Tous les dossiers à traiter, classés par délai cible. Les seuils sont définis par l’équipe métier."
        actions={
          <Button
            icon={RefreshCw}
            onClick={remote.reload}
            loading={remote.loading && Boolean(remote.data)}
          >
            Actualiser
          </Button>
        }
      />

      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      <div className="stats">
        <StatCard label="Dossiers en file" value={totals.total} meta="toutes files autorisées" />
        <StatCard
          label="En retard"
          value={totals.late}
          meta="ont dépassé le délai cible"
          icon={ShieldCheck}
        />
        <StatCard label="À surveiller" value={totals.warn} meta="à 75 % du délai cible" />
        <StatCard
          label="Files accessibles"
          value={queues.length}
          meta={`rôle ${role}`}
          icon={ClipboardList}
        />
      </div>

      <Card flush>
        <div style={{ padding: '10px 14px 0' }}>
          <Tabs
            value={active}
            onChange={(value) => {
              const next = new URLSearchParams(params);
              if (value === 'all') next.delete('q');
              else next.set('q', value);
              setParams(next, { replace: true });
            }}
            tabs={[
              { value: 'all', label: 'Toutes', count: totals.total },
              ...queues.map((queue) => ({
                value: queue.id,
                label: queue.label,
                count: queue.count,
              })),
            ]}
          />
        </div>

        <div className="toolbar">
          <div className="filter" style={{ maxWidth: 320 }}>
            <span>Filtrer par ancienneté</span>
            <Segmented
              label="Filtrer par ancienneté"
              value={slaFilter}
              onChange={setSlaFilter}
              options={[
                { value: 'all', label: 'Tous' },
                { value: 'warn', label: 'À surveiller' },
                { value: 'breach', label: 'En retard' },
              ]}
            />
          </div>
          <span className="spacer" />
          <span className="muted" style={{ fontSize: 11 }}>
            Le délai est calculé depuis la création ou la dernière mise à jour du dossier.
          </span>
        </div>

        {remote.loading && !remote.data ? (
          <Loading />
        ) : visible.length === 0 ? (
          <Empty
            title="Aucune file accessible"
            message="Votre rôle ne donne accès à aucune file de traitement."
          />
        ) : (
          visible.map((queue) => {
            const Icon = ICONS[queue.id] ?? ClipboardList;
            return (
              <section key={queue.id} style={{ borderTop: '1px solid var(--line)' }}>
                <header
                  className="card-head"
                  style={{ borderBottom: '1px solid var(--line-soft)', background: 'rgba(255,255,255,0.015)' }}
                >
                  <div>
                    <h2 className="card-title">
                      <Icon size={15} aria-hidden="true" />
                      {queue.label}
                      <Badge tone={queue.count ? 'warn' : 'neutral'}>{queue.count}</Badge>
                    </h2>
                    <p className="card-sub">{queue.description}</p>
                  </div>
                  <Link to={`/${queue.section}`} className="btn btn-ghost btn-sm">
                    Ouvrir la liste
                    <ArrowRight size={13} aria-hidden="true" />
                  </Link>
                </header>

                {queue.error ? (
                  <p className="muted" style={{ padding: '14px 18px', fontSize: 12 }}>
                    Lecture impossible : {queue.error}
                  </p>
                ) : queue.items.length === 0 ? (
                  <div className="queue-row" style={{ opacity: 0.8 }}>
                    <span className="queue-glyph">
                      <CheckCircle2 size={15} aria-hidden="true" />
                    </span>
                    <div className="queue-main">
                      <span className="queue-title">Aucun dossier en attente</span>
                      <span className="queue-sub">
                        {queue.count > 0
                          ? `Aucun dossier ne correspond au filtre « ${
                              slaFilter === 'warn' ? 'À surveiller' : 'En retard'
                            } » sur cette file.`
                          : 'Cette file est à jour.'}
                      </span>
                    </div>
                    <Badge tone={queue.count > 0 ? 'neutral' : 'good'}>
                      {queue.count > 0 ? 'Filtré' : 'À jour'}
                    </Badge>
                  </div>
                ) : (
                  <div className="queue-list">
                    {queue.items.map((item) => {
                      const sla = slaInfo(item.createdAt, queue.sla);
                      return (
                        <Link key={item.id} to={queue.href(item.id)} className="queue-row">
                          <span className={`sla ${sla.state}`.trim()} title="Ancienneté">
                            <span className="dot" aria-hidden="true" />
                          </span>
                          <div className="queue-main">
                            <span className="queue-title">{item.title}</span>
                            <span className="queue-sub">
                              {item.subtitle} · <span className="mono">{String(item.id).slice(0, 8)}</span>
                            </span>
                          </div>
                          <Badge value={item.badge} />
                          <span className={`sla ${sla.state}`.trim()}>
                            <span className="dot" aria-hidden="true" />
                            {sla.label}
                          </span>
                          <ArrowRight size={14} aria-hidden="true" style={{ color: 'var(--text-4)' }} />
                        </Link>
                      );
                    })}
                  </div>
                )}
              </section>
            );
          })
        )}
      </Card>

      <div className="callout" style={{ marginTop: 16 }}>
        <ShieldCheck size={14} aria-hidden="true" />
        <span>
          Les délais affichés (KYC 24 h, litiges 4 h, recharges 15 min, commandes 10 min)
          sont des valeurs d’exploitation à confirmer avec le responsable métier. Une fois
          validés, ils peuvent être ajustés dans <code>src/queues.js</code>.
        </span>
      </div>
    </>
  );
}
