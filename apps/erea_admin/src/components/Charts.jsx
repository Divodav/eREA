import React from 'react';
import { labels } from '../backend.js';
import { buildTimeline } from '../chartTimeline.js';
import { Empty } from './ui.jsx';

/** Histogramme simple, sans dépendance externe. */
export function BarsChart({
  rows = [],
  days = 7,
  height = 150,
  emptyLabel = 'Aucune donnée sur la période.',
}) {
  const timeline = buildTimeline(rows, days);
  const hasActivity = timeline.some((row) => row.total > 0);
  if (!rows.length || !hasActivity) {
    return <Empty title="Pas encore d’activité" message={emptyLabel} />;
  }

  const max = Math.max(1, ...timeline.map((row) => row.total));
  const activeDays = timeline.filter((row) => row.total > 0).length;
  // Sur 30 jours, on n'affiche qu'une date sur trois pour rester lisible.
  const dense = timeline.length > 14;
  // Peu de colonnes : on élargit la barre pour ne pas la laisser isolée.
  const barWidth = timeline.length <= 3 ? 56 : 26;
  return (
    <div className="chart-shell">
      <div
        className="chart"
        style={height ? { height } : undefined}
        role="img"
        aria-label={`Prestations par jour sur ${timeline.length} jours`}
      >
        {timeline.map((row, index) => {
          const isZero = row.total <= 0;
          const showLabel = !dense || index % 3 === 0 || index === timeline.length - 1;
          return (
            <div
              className={`chart-col ${isZero ? 'is-zero' : ''}`.trim()}
              key={row.day}
              title={`${row.day} · ${row.total} demandes · ${row.completed} terminées`}
            >
              <span className="chart-value">{row.total || ''}</span>
              <div className="chart-bar-wrap">
                <div
                  className="chart-bar"
                  style={{
                    height: `${Math.max(2, (row.total / max) * 100)}%`,
                    width: barWidth,
                  }}
                >
                  <div
                    className="chart-bar-done"
                    style={{
                      height: row.total ? `${(row.completed / row.total) * 100}%` : '0%',
                    }}
                  />
                </div>
              </div>
              <span className="chart-x">{showLabel ? String(row.day ?? '').slice(5) : ''}</span>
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
        <span className="chart-note">
          {activeDays} jour{activeDays > 1 ? 's' : ''} d’activité sur {timeline.length}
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
