import React from 'react';
import { date, labels, money, csv } from '../backend.js';
import { Badge } from './Feedback.jsx';

export function PageHead({ title, subtitle, children }) {
  return (
    <header className="page-head">
      <div>
        <p className="eyebrow">eREA · OPÉRATIONS</p>
        <h1>{title}</h1>
        {subtitle && <p>{subtitle}</p>}
      </div>
      <div className="head-actions">{children}</div>
    </header>
  );
}

export function Panel({ title, children }) {
  return (
    <section className="panel">
      {title && <h2>{title}</h2>}
      {children}
    </section>
  );
}

export function Value({ label, value }) {
  return (
    <div className="value-row">
      <span>{label}</span>
      <strong>{value ?? '—'}</strong>
    </div>
  );
}

export function cell(value, column, row = {}) {
  if (column.format === 'money') return money(value, row.currency);
  if (column.key === 'currency' || column.key === 'active_currency') {
    return value === 'CDF' ? 'CDF' : 'À rapprocher';
  }
  if (column.format === 'date') return date(value);
  if (column.format === 'status') return <Badge value={value} />;
  if (typeof value === 'boolean') return value ? 'Oui' : 'Non';
  if (Array.isArray(value)) return value.map((v) => labels[v] ?? v).join(', ');
  return labels[value] ?? value ?? '—';
}

export function Export({ rows, columns }) {
  return (
    <button className="secondary" onClick={() => csv(rows, columns)}>
      Exporter CSV
    </button>
  );
}
