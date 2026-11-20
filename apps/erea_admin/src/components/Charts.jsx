import React from 'react';
import { labels } from '../backend.js';
import { Empty } from './ui.jsx';

/** Histogramme simple, sans dépendance externe. */
export function BarsChart({ rows = [], height = 150, emptyLabel = 'Aucune donnée sur la période.' }) {
  const hasActivity = rows.some((row) => Number(row.total ?? 0) > 0);
  if (!rows.length || !hasActivity) {
    return <Empty title="Pas encore d’activité" message={emptyLabel} />;
  }

  const max = Math.max(1, ...rows.map((row) => Number(row.total ?? 0)));
  return (
    <div className="chart-shell">
      <div
        className="chart"
        style={height ? { height } : undefined}
        role="img"
        aria-label="Prestations par jour"
      >
        {rows.map((row) => {
          const total = Number(row.total ?? 0);
          const completed = Number(row.completed ?? 0);
          return (
            <div className="chart-col" key={row.day} title={`${row.day} · ${total} demandes · ${completed} terminées`}>
              <span className="chart-value">{total || ''}</span>
              <div className="chart-bar-wrap">
                <div
                  className="chart-bar"
                  style={{ height: `${Math.max(3, (total / max) * 100)}%` }}
                >
                  <div
                    className="chart-bar-done"
                    style={{ height: total ? `${(completed / total) * 100}%` : '0%' }}
                  />
                </div>
              </div>
              <span className="chart-x">{String(row.day ?? '').slice(5)}</span>
            </div>
          );
        })}
      </div>
      <div className="chart-legend">
        <span>
          <i className="legend-total" /> Demandes
        </span>
        <span>
          <i className="legend-done" /> Terminées
        </span>
      </div>
    </div>
  );
}

export function ServiceMix({ rows = [] }) {
  if (!rows.length) return <Empty title="Aucune commande" message="La répartition apparaîtra après les premières commandes." />;
  const total = rows.reduce((sum, row) => sum + Number(row.total ?? 0), 0) || 1;
  const max = Math.max(...rows.map((row) => Number(row.total ?? 0)));
  return (
    <ul className="mix-list">
      {rows.map((row) => (
        <li key={row.service_type}>
          <div className="mix-head">
            <span>{labels[row.service_type] ?? row.service_type}</span>
            <span className="tnum">
              {row.total}
              <small> · {Math.round((Number(row.total) / total) * 100)} %</small>
            </span>
          </div>
          <div className="mix-track">
            <span style={{ width: `${Math.max(4, (Number(row.total) / max) * 100)}%` }} />
          </div>
        </li>
      ))}
    </ul>
  );
}

/** Synthèse financière exclusivement en CDF. */
export function FinanceSplit({ rows = [] }) {
  const cdfRows = rows.filter((row) => row.currency === 'CDF');
  if (!cdfRows.length) {
    return (
      <Empty
        title="Aucun mouvement financier"
        message="Les commissions, recharges et pénalités s’afficheront ici dès les premières transactions de la période."
      />
    );
  }
  return (
    <div className="finance-split">
      {cdfRows.map((row) => (
        <div key={row.currency} className="finance-card">
          <div className="finance-head">
            <span className="badge gold" style={{ textTransform: 'uppercase' }}>
              CDF
            </span>
          </div>
          <dl>
            <div>
              <dt>Commissions</dt>
              <dd className="tnum">{formatAmount(row.commissions)}</dd>
            </div>
            <div>
              <dt>Recharges</dt>
              <dd className="tnum">{formatAmount(row.recharges)}</dd>
            </div>
            <div>
              <dt>Pénalités</dt>
              <dd className="tnum">{formatAmount(row.penalties)}</dd>
            </div>
          </dl>
        </div>
      ))}
    </div>
  );
}

function formatAmount(value) {
  const amount = new Intl.NumberFormat('fr-CD', {
    maximumFractionDigits: 0,
  }).format(Number(value ?? 0));
  return `${amount} CDF`;
}
