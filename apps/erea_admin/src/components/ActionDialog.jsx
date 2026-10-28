import React, { useEffect, useState } from 'react';
import { labels, rpc } from '../backend.js';
import { ErrorBanner } from './Feedback.jsx';

export function ActionDialog({
  title,
  onClose,
  onSubmit,
  fields = [],
  initial = {},
  reasonRequired = true,
  warning,
}) {
  const [data, setData] = useState(initial);
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  async function submit(e) {
    e.preventDefault();
    setBusy(true);
    setError('');
    try {
      await onSubmit(data, reason);
      onClose();
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  }

  useEffect(() => {
    const listener = (e) => {
      if (e.key === 'Escape' && !busy) onClose();
    };
    document.addEventListener('keydown', listener);
    return () => document.removeEventListener('keydown', listener);
  }, [busy, onClose]);

  return (
    <div className="modal-backdrop">
      <section
        role="dialog"
        aria-modal="true"
        aria-labelledby="dialog-title"
        className="modal"
      >
        <div className="modal-heading">
          <h2 id="dialog-title">{title}</h2>
          <button
            type="button"
            className="quiet"
            aria-label="Fermer"
            disabled={busy}
            onClick={onClose}
          >
            ×
          </button>
        </div>
        {warning && <p className="warning">{warning}</p>}
        <ErrorBanner message={error} />
        <form onSubmit={submit}>
          {fields.map((f) => (
            <label key={f.key}>
              {f.label}
              {f.options ? (
                <select
                  value={data[f.key] ?? ''}
                  onChange={(e) =>
                    setData({ ...data, [f.key]: e.target.value })
                  }
                  required
                >
                  <option value="" disabled>
                    Choisir
                  </option>
                  {f.options.map((o) => (
                    <option key={o.value ?? o} value={o.value ?? o}>
                      {o.label ?? labels[o] ?? o}
                    </option>
                  ))}
                </select>
              ) : (
                <input
                  autoFocus={f === fields[0]}
                  type={f.type ?? 'text'}
                  step={f.type === 'number' ? '0.01' : undefined}
                  value={data[f.key] ?? ''}
                  onChange={(e) =>
                    setData({ ...data, [f.key]: e.target.value })
                  }
                  required
                />
              )}
            </label>
          ))}
          {reasonRequired && (
            <label>
              Justification
              <textarea
                minLength={3}
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                required
              />
            </label>
          )}
          <div className="modal-actions">
            <button
              className="secondary"
              type="button"
              onClick={onClose}
              disabled={busy}
            >
              Annuler
            </button>
            <button disabled={busy}>
              {busy ? 'Enregistrement…' : 'Confirmer'}
            </button>
          </div>
        </form>
      </section>
    </div>
  );
}

export const action = (type, target, data, reason) =>
  rpc('admin_action', {
    p_action: type,
    p_target: target,
    p_data: data,
    p_reason: reason,
  });
