import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import { rpc, money, labels } from '../backend.js';
import {
  useRemote,
  Panel,
  Value,
  Empty,
  Loading,
  ErrorBanner,
  PageHead,
} from '../components.jsx';

function Chart({ rows }) {
  if (!rows.length) {
    return (
      <Empty message="L’évolution de l’activité apparaîtra après les premières commandes." />
    );
  }
  const max = Math.max(1, ...rows.map((r) => r.total));
  return (
    <div
      className="bar-chart"
      role="img"
      aria-label="Nombre de prestations par jour"
    >
      {rows.map((r) => (
        <div key={r.day}>
          <span>{r.total}</span>
          <div
            style={{ height: Math.max(4, (r.total / max) * 150) }}
            title={`${r.day} : ${r.total}`}
          />
          <small>{r.day.slice(5)}</small>
        </div>
      ))}
    </div>
  );
}

export function Dashboard() {
  const [days, setDays] = useState(7);
  const remote = useRemote(
    () => rpc('admin_dashboard', { p_days: days }),
    [days]
  );
  const d = remote.data;

  return (
    <>
      <PageHead
        title="Tableau de bord"
        subtitle="L’activité à Kinshasa, en temps réel"
      >
        <select
          aria-label="Période"
          value={days}
          onChange={(e) => setDays(Number(e.target.value))}
        >
          <option value={1}>Aujourd’hui</option>
          <option value={7}>7 jours</option>
          <option value={30}>30 jours</option>
        </select>
      </PageHead>

      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      {!d ? (
        <Loading />
      ) : (
        <>
          <div className="kpis">
            {[
              ['Prestations terminées', d.completed, '/orders', 'Voir les commandes →'],
              ['Pros Live', `${d.live} / ${d.pros}`, '/live', 'Carte de couverture →'],
              ['Identités à valider', d.pending_kyc, '/kyc', 'Traiter les dossiers KYC →'],
              ['Litiges ouverts', d.open_disputes, '/disputes', 'Ouvrir le centre de litiges →'],
            ].map(([label, value, href, actionLabel]) => (
              <Link key={label} to={href} className="kpi-link">
                <Panel>
                  <span>{label}</span>
                  <strong className="kpi">{value}</strong>
                  <small className="kpi-sub">{actionLabel}</small>
                </Panel>
              </Link>
            ))}
          </div>

          <div className="grid-two">
            <Panel title="Prestations par jour">
              <Chart rows={d.daily ?? []} />
            </Panel>
            <Panel title="Répartition par service">
              {(d.services ?? []).length ? (
                d.services.map((s) => (
                  <Value
                    key={s.service_type}
                    label={labels[s.service_type]}
                    value={s.total}
                  />
                ))
              ) : (
                <Empty />
              )}
              <Link to="/live">Consulter la couverture des professionnels →</Link>
            </Panel>
          </div>

          <Panel title="Commissions et recharges">
            {(d.finance ?? []).map((f) => (
              <div key={f.currency} className="finance-row">
                <Value
                  label={'Commissions · ' + f.currency}
                  value={money(f.commissions, f.currency)}
                />
                <Value
                  label="Recharges"
                  value={money(f.recharges, f.currency)}
                />
                <Value
                  label="Pénalités"
                  value={money(f.penalties, f.currency)}
                />
              </div>
            ))}
          </Panel>
        </>
      )}
    </>
  );
}
