import React, { useState } from 'react';
import { AlertTriangle } from 'lucide-react';
import { labels, rpc } from '../backend.js';
import { Button, ErrorBanner, Field, Modal, Select, useToast } from './ui.jsx';

/**
 * Boîte de dialogue d'action sensible.
 * - champs contrôlés, justification obligatoire selon l'action ;
 * - double-clic neutralisé (bouton désactivé pendant l'envoi) ;
 * - erreur serveur affichée sans fermer la fenêtre.
 */
export function ActionDialog({
  title,
  subtitle,
  onClose,
  onSubmit,
  fields = [],
  initial = {},
  reasonRequired = true,
  reasonLabel = 'Justification',
  reasonHint = 'Visible dans le journal d’audit, avec votre identité et l’horodatage.',
  warning,
  submitLabel = 'Confirmer',
  danger = false,
  onDone,
}) {
  const { push } = useToast();
  const [data, setData] = useState(initial);
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  async function submit() {
    setBusy(true);
    setError('');
    try {
      await onSubmit(data, reason.trim());
      push({ title: `${title} — effectué`, message: 'L’action a été enregistrée et auditée.' });
      onDone?.();
      onClose();
    } catch (exception) {
      setError(exception.message ?? 'Action impossible.');
    } finally {
      setBusy(false);
    }
  }

  const ready = !reasonRequired || reason.trim().length >= 3;

  return (
    <Modal
      title={title}
      subtitle={subtitle}
      onClose={busy ? () => {} : onClose}
      footer={
        <>
          <Button variant="ghost" onClick={onClose} disabled={busy}>
            Annuler
          </Button>
          <Button
            variant={danger ? 'danger' : 'primary'}
            onClick={submit}
            loading={busy}
            disabled={!ready}
          >
            {submitLabel}
          </Button>
        </>
      }
    >
      <ErrorBanner message={error} />

      {warning ? (
        <div className="callout warn">
          <AlertTriangle size={14} aria-hidden="true" />
          <span>{warning}</span>
        </div>
      ) : null}

      <div className="modal-form">
        {fields.map((field) => (
          <Field key={field.key} label={field.label} hint={field.hint} htmlFor={`field-${field.key}`}>
            {field.options ? (
              <Select
                id={`field-${field.key}`}
                value={data[field.key] ?? ''}
                onChange={(event) => setData({ ...data, [field.key]: event.target.value })}
                options={field.options}
                required
              />
            ) : field.type === 'textarea' ? (
              <textarea
                id={`field-${field.key}`}
                className="textarea"
                value={data[field.key] ?? ''}
                onChange={(event) => setData({ ...data, [field.key]: event.target.value })}
                required
              />
            ) : (
              <input
                id={`field-${field.key}`}
                className="input"
                type={field.type ?? 'text'}
                step={field.type === 'number' ? '0.01' : undefined}
                min={field.min}
                max={field.max}
                autoFocus={field === fields[0]}
                value={data[field.key] ?? ''}
                onChange={(event) => setData({ ...data, [field.key]: event.target.value })}
                required
              />
            )}
          </Field>
        ))}

        {reasonRequired ? (
          <Field label={reasonLabel} hint={reasonHint} htmlFor="action-reason">
            <textarea
              id="action-reason"
              className="textarea"
              minLength={3}
              value={reason}
              onChange={(event) => setReason(event.target.value)}
              required
              autoFocus={!fields.length}
              placeholder="Décrivez le motif de façon compréhensible pour un auditeur."
            />
          </Field>
        ) : null}
      </div>
    </Modal>
  );
}

export const action = (type, target, data, reason) =>
  rpc('admin_action', {
    p_action: type,
    p_target: target,
    p_data: data,
    p_reason: reason,
  });

export const ROLE_OPTIONS = [
  { value: 'super_admin', label: labels.super_admin },
  { value: 'support', label: labels.support },
  { value: 'finance', label: labels.finance },
  { value: 'read_only', label: labels.read_only },
];

export const KYC_REASONS = [
  { value: 'Document illisible ou tronqué', label: 'Document illisible ou tronqué' },
  { value: 'Pièce d’identité expirée', label: 'Pièce d’identité expirée' },
  { value: 'Selfie non conforme', label: 'Selfie non conforme' },
  { value: 'Informations incohérentes', label: 'Informations incohérentes' },
  { value: 'Doublon de compte', label: 'Doublon de compte' },
  { value: 'Autre motif', label: 'Autre motif (préciser en justification)' },
];
