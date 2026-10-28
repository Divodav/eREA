import React from 'react';
import { labels } from '../backend.js';

export function ErrorBanner({ message, onRetry }) {
  if (!message) return null;
  return (
    <div role="alert" className="error">
      {message}
      {onRetry && (
        <button className="quiet" onClick={onRetry}>
          Réessayer
        </button>
      )}
    </div>
  );
}

export function Badge({ value }) {
  const isGood = ['success', 'approved', 'completed', 'resolved', 'published'].includes(value);
  const isBad = ['failed', 'rejected', 'cancelled', 'hidden', 'suspended'].includes(value);
  const isWarning = ['in_progress', 'pending', 'accepted', 'reported', 'draft'].includes(value);
  const isPulse = ['in_progress', 'live'].includes(value);
  const cls = isGood ? 'good' : isBad ? 'bad' : isWarning ? 'warning' : '';

  return (
    <span className={`badge ${cls}`.trim()}>
      {isPulse && <span className="badge-pulse" />}
      {labels[value] ?? value ?? '—'}
    </span>
  );
}

export function Empty({ message = 'Aucun résultat pour le moment.' }) {
  return (
    <div className="empty">
      <span className="empty-icon">○</span>
      <h3>Aucun résultat</h3>
      <p>{message}</p>
    </div>
  );
}

export function Loading() {
  return (
    <div role="status" aria-label="Chargement" className="loading">
      Chargement…
    </div>
  );
}
