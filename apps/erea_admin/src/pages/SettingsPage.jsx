import React, { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  AlertTriangle,
  Clock3,
  History,
  RotateCcw,
  Save,
  Settings as SettingsIcon,
  ShieldCheck,
  Wallet,
  Zap,
} from 'lucide-react';
import { db } from '../backend.js';
import { canEditSettings, canRead } from '../capabilities.js';
import { useAuth } from '../auth.jsx';
import { actionLabels } from '../backend.js';
import { date, sanitizeCurrencyHistory } from '../format.js';
import { useRemote } from '../components/useRemote.js';
import {
  Badge,
  Button,
  Card,
  Empty,
  ErrorBanner,
  Loading,
  Modal,
  PageHead,
  useToast,
} from '../components/ui.jsx';
import { action } from '../components/ActionDialog.jsx';
import { ServiceTariffsCard } from '../components/ServiceTariffsCard.jsx';

const GROUPS = [
  {
    id: 'promo',
    title: 'Promotion de lancement',
    icon: Zap,
    description: 'Contrôle la dérogation temporaire au seuil wallet pour les professionnels validés.',
    fields: [
      {
        key: 'promo_live_enabled',
        label: 'Autoriser le mode Live sans solde minimum',
        type: 'boolean',
        hint: 'Activée, cette promotion permet aux professionnels validés de recevoir des commandes sous le seuil de 5 000 CDF, dans la limite de la dette maximale ci-dessous. Désactivée, le seuil s’applique.',
      },
      {
        key: 'promo_debt_limit_cdf',
        label: 'Dette maximale pendant la promotion',
        unit: 'CDF',
        type: 'number',
        step: 500,
        min: 0,
        max: 10000000,
        hint: 'Au-delà de cette dette de commissions, le professionnel ne reçoit plus de demandes, même pendant la promotion. 0 = aucun solde négatif accepté.',
      },
    ],
  },
  {
    id: 'pricing',
    title: 'Tarification',
    icon: Wallet,
    description: 'Ces valeurs s’appliquent aux nouvelles commandes. Les commandes déjà créées conservent leur instantané.',
    fields: [
      {
        key: 'commission_rate',
        label: 'Commission eREA',
        unit: '0 à 1',
        type: 'number',
        step: 0.01,
        min: 0,
        max: 1,
        hint: '0,20 correspond à 20 %. Chaque nouveau devis conserve son taux; mettre à jour les informations publiques avant toute modification.',
      },
      { key: 'minimum_cdf', label: 'Seuil wallet minimum Live', unit: 'CDF', type: 'number', step: 1, min: 5000, max: 5000, locked: true, hint: 'Seuil fixe : 5 000 CDF. Il ne peut pas être modifié depuis la console.' },
      { key: 'km_cdf', label: 'Tarif kilométrique', unit: 'CDF/km', type: 'number', step: 1, min: 0 },
      { key: 'penalty_cdf', label: 'Pénalité annulation', unit: 'CDF', type: 'number', step: 1, min: 0 },
    ],
  },
  {
    id: 'night',
    title: 'Majoration de nuit',
    icon: Clock3,
    description: 'Utilisée pour sécuriser les déplacements entre 22 h et 06 h, heure de Kinshasa.',
    fields: [
      { key: 'night_multiplier', label: 'Multiplicateur', unit: '×', type: 'number', step: 0.01, min: 1, max: 5 },
      { key: 'night_start', label: 'Début de nuit', unit: 'heure', type: 'number', step: 1, min: 0, max: 23 },
      { key: 'night_end', label: 'Fin de nuit', unit: 'heure', type: 'number', step: 1, min: 0, max: 23 },
    ],
  },
  {
    id: 'dispatch',
    title: 'Recherche et présence',
    icon: SettingsIcon,
    description: 'Bornes du moteur de dispatch. Une valeur trop basse dégrade le taux d’acceptation.',
    fields: [
      { key: 'radius_km', label: 'Rayon de recherche', unit: 'km', type: 'number', step: 0.1, min: 1, max: 50 },
      { key: 'offer_seconds', label: 'Durée d’une offre', unit: 'secondes', type: 'number', step: 1, min: 15, max: 120 },
      { key: 'search_seconds', label: 'Durée de recherche', unit: 'secondes', type: 'number', step: 1, min: 30, max: 600 },
      { key: 'grace_seconds', label: 'Délai de grâce annulation', unit: 'secondes', type: 'number', step: 1, min: 0, max: 600 },
      { key: 'presence_seconds', label: 'Expiration de présence', unit: 'secondes', type: 'number', step: 1, min: 30, max: 300 },
    ],
  },
  {
    id: 'support',
    title: 'Support et maintenance',
    icon: ShieldCheck,
    description: 'Affiché aux utilisateurs dans l’application. Le message de maintenance doit rester court et daté.',
    fields: [
      { key: 'support_phone', label: 'Téléphone support', unit: '+243…', type: 'text', hint: 'Format attendu : +243 suivi de 9 chiffres.' },
      {
        key: 'maintenance_message',
        label: 'Message de maintenance',
        type: 'textarea',
        hint: 'Laisser vide pour désactiver le bandeau de maintenance.',
      },
    ],
  },
];
const ALL_FIELDS = GROUPS.flatMap((group) => group.fields);
const SETTINGS_SELECT = ['id', ...ALL_FIELDS.map((field) => field.key)].join(',');

function normalize(key, value) {
  const field = ALL_FIELDS.find((item) => item.key === key);
  if (!field) return value;
  if (field.type === 'boolean') return Boolean(value);
  if (field.type === 'number') {
    if (value === '' || value === null) return NaN;
    return Number(value);
  }
  return value === '' ? null : value;
}

function validate(values) {
  const errors = {};
  ALL_FIELDS.forEach((field) => {
    const value = values[field.key];
    if (field.type === 'boolean') return;
    if (field.type === 'number') {
      const numeric = Number(value);
      if (!Number.isFinite(numeric)) {
        errors[field.key] = 'Valeur numérique requise.';
        return;
      }
      if (field.min !== undefined && numeric < field.min) errors[field.key] = `Minimum ${field.min}.`;
      if (field.max !== undefined && numeric > field.max) errors[field.key] = `Maximum ${field.max}.`;
    }
    if (field.key === 'support_phone' && value && !/^\+243[0-9]{9}$/.test(value)) {
      errors[field.key] = 'Format +243XXXXXXXXX attendu.';
    }
    if (field.key === 'maintenance_message' && value && value.length > 300) {
      errors[field.key] = '300 caractères maximum.';
    }
  });
  if (values.night_start === values.night_end) {
    errors.night_start = 'Le début et la fin de nuit doivent différer.';
  }
  return errors;
}

export function Settings() {
  const { role } = useAuth();
  const { push } = useToast();
  const editable = canEditSettings(role);
  const [draft, setDraft] = useState(null);
  const [confirming, setConfirming] = useState(false);
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [promoBusy, setPromoBusy] = useState(false);
  const [promoError, setPromoError] = useState('');

  const remote = useRemote(
    async () => {
      const { data, error: settingsError } = await db
        .from('app_settings')
        .select(SETTINGS_SELECT)
        .maybeSingle();
      if (settingsError) throw settingsError;
      return data;
    },
    [],
    { pollMs: 0 }
  );

  const server = remote.data;
  const values = draft ?? server;

  useEffect(() => {
    if (server && !draft) setDraft(null);
  }, [server, draft]);

  const errors = useMemo(() => (values ? validate(values) : {}), [values]);

  const changes = useMemo(() => {
    if (!server || !draft) return [];
    return ALL_FIELDS.filter((field) => String(server[field.key] ?? '') !== String(draft[field.key] ?? '')).map(
      (field) => ({
        key: field.key,
        label: field.label,
        before: server[field.key],
        after: draft[field.key],
      })
    );
  }, [server, draft]);

  const history = useRemote(
    async () => {
      if (!canRead(role, 'audit')) return [];
      const { data, error: historyError } = await db
        .from('admin_audit_log')
        .select('id,created_at,actor_id,action,justification,details')
        .eq('action', 'settings')
        .order('created_at', { ascending: false })
        .limit(12);
      if (historyError) throw historyError;
      return data ?? [];
    },
    [role],
    { pollMs: 0 }
  );

  async function save() {
    setBusy(true);
    setError('');
    try {
      const payload = {};
      changes.forEach((change) => {
        payload[change.key] = normalize(change.key, change.after);
      });
      await action('settings', null, payload, reason.trim());
      setDraft(null);
      setConfirming(false);
      setReason('');
      await remote.reload();
      await history.reload();
      push({ title: 'Paramètres publiés', message: `${changes.length} valeur(s) mise(s) à jour.` });
    } catch (exception) {
      setError(exception.message);
    } finally {
      setBusy(false);
    }
  }

  async function savePromo(enabled) {
    setPromoBusy(true);
    setPromoError('');
    try {
      const { error: rpcError } = await db.rpc('admin_action', {
        p_action: 'promo_live',
        p_target: null,
        p_data: { enabled },
        p_reason: enabled ? 'Activation période promotionnelle' : 'Désactivation période promotionnelle',
      });
      if (rpcError) throw rpcError;
      await remote.reload();
      push({ title: enabled ? 'Promo activée' : 'Promo désactivée', message: enabled ? 'Les pros peuvent passer en Live sans solde minimum.' : 'Le seuil minimum de wallet est rétabli.' });
    } catch (exception) {
      setPromoError(exception.message);
    } finally {
      setPromoBusy(false);
    }
  }

  return (
    <>
      <PageHead
        title="Paramètres système"
        subtitle="Configuration de la marketplace : promotion de lancement, tarifs, majoration de nuit, dispatch et support. Chaque publication est auditée."
        meta={<Badge tone={editable ? 'gold' : 'neutral'}>{editable ? 'Modifiable' : 'Lecture seule'}</Badge>}
        actions={
          <>
            <Button
              icon={RotateCcw}
              variant="ghost"
              disabled={!draft || !changes.length}
              onClick={() => setDraft(null)}
            >
              Rétablir les valeurs publiées
            </Button>
            <Button
              icon={Save}
              variant="primary"
              disabled={!editable || !changes.length || Object.keys(errors).length > 0}
              onClick={() => setConfirming(true)}
            >
              Publier les changements
              {changes.length ? ` (${changes.length})` : ''}
            </Button>
          </>
        }
      />

      <ErrorBanner message={remote.error} onRetry={remote.reload} />
      <ErrorBanner message={history.error} onRetry={history.reload} />

      {!values ? (
        <Loading />
      ) : (
        <div className="grid grid-side">
          <div className="stack">
            <ServiceTariffsCard editable={editable} />
            {GROUPS.map((group) => {
              const Icon = group.icon;
              return (
                <Card
                  key={group.id}
                  title={group.title}
                  icon={Icon}
                  subtitle={group.description}
                  actions={
                    editable ? null : (
                      <Badge tone="neutral" dot={false}>
                        Lecture seule
                      </Badge>
                    )
                  }
                >
                  <div className="settings-grid">
                    {group.fields.map((field) => {
                      const changed =
                        draft && String(server?.[field.key] ?? '') !== String(draft[field.key] ?? '');
                      const fieldError = errors[field.key];
                      return (
                        <div className="field" key={field.key}>
                          <label className="field-label" htmlFor={`setting-${field.key}`}>
                            {field.label}
                            {field.unit ? <span className="muted"> ({field.unit})</span> : null}
                            {changed ? (
                              <span className="badge gold" style={{ marginLeft: 6 }}>
                                modifié
                              </span>
                            ) : null}
                          </label>
                          {field.type === 'boolean' ? (
                            <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginTop: 4 }}>
                              <button
                                id={`setting-${field.key}`}
                                role="switch"
                                aria-checked={Boolean(values[field.key])}
                                disabled={!editable || promoBusy}
                                onClick={() => savePromo(!values[field.key])}
                                style={{
                                  width: 44, height: 24, borderRadius: 12, border: 'none',
                                  cursor: editable && !promoBusy ? 'pointer' : 'not-allowed',
                                  background: values[field.key] ? 'var(--gold, #F5A623)' : 'var(--border, #ccc)',
                                  position: 'relative', transition: 'background 0.2s', flexShrink: 0,
                                }}
                              >
                                <span style={{
                                  position: 'absolute', top: 2,
                                  left: values[field.key] ? 22 : 2,
                                  width: 20, height: 20, borderRadius: '50%', background: '#fff',
                                  transition: 'left 0.2s', display: 'block', boxShadow: '0 1px 3px rgba(0,0,0,.3)',
                                }} />
                              </button>
                              <span style={{ fontSize: 14, fontWeight: 600, color: values[field.key] ? 'var(--gold, #F5A623)' : 'var(--text-2, #888)' }}>
                                {values[field.key] ? 'Activé' : 'Désactivé'}
                              </span>
                              {promoBusy && <span style={{ fontSize: 12, color: 'var(--text-2)' }}>Enregistrement…</span>}
                              {promoError && <span className="field-error">{promoError}</span>}
                            </div>
                          ) : field.type === 'textarea' ? (
                            <textarea
                              id={`setting-${field.key}`}
                              className="textarea"
                              disabled={!editable || field.locked}
                              value={values[field.key] ?? ''}
                              onChange={(event) =>
                                setDraft({ ...values, [field.key]: event.target.value || null })
                              }
                            />
                          ) : (
                            <input
                              id={`setting-${field.key}`}
                              className="input"
                              type={field.type}
                              step={field.step}
                              min={field.min}
                              max={field.max}
                              disabled={!editable || field.locked}
                              value={values[field.key] ?? ''}
                              onChange={(event) =>
                                setDraft({
                                  ...values,
                                  [field.key]:
                                    field.type === 'number'
                                      ? event.target.value === ''
                                        ? ''
                                        : Number(event.target.value)
                                      : event.target.value,
                                })
                              }
                            />
                          )}
                          {fieldError ? (
                            <span className="field-error">{fieldError}</span>
                          ) : field.hint ? (
                            <span className="field-hint">
                              {field.hint}
                            </span>
                          ) : null}
                        </div>
                      );
                    })}
                  </div>
                </Card>
              );
            })}
          </div>

          <div className="stack">
            <Card title="Aperçu du changement" icon={AlertTriangle}>
              {!changes.length ? (
                <p className="muted" style={{ fontSize: 12 }}>
                  Aucune modification en attente. Les valeurs affichées sont celles
                  actuellement publiées.
                </p>
              ) : (
                <>
                  <div className="diff">
                    {changes.map((change) => (
                      <div className="diff-row changed" key={change.key}>
                        <span>{change.label}</span>
                        <span className="diff-before tnum">{String(change.before ?? '—')}</span>
                        <span className="diff-after tnum">{String(change.after ?? '—')}</span>
                      </div>
                    ))}
                  </div>
                  <div className="callout warn" style={{ marginTop: 10 }}>
                    <AlertTriangle size={14} aria-hidden="true" />
                    <span>
                      Les commandes déjà créées conservent leurs tarifs. Les nouvelles
                      commandes utiliseront ces valeurs dès la publication.
                    </span>
                  </div>
                </>
              )}
            </Card>

            <Card
              title="Historique des publications"
              icon={History}
              subtitle="Journal immuable, accessible au rôle Super administrateur."
            >
              {!canRead(role, 'audit') ? (
                <p className="muted" style={{ fontSize: 12 }}>
                  Votre rôle ne permet pas de consulter l’historique d’audit.
                </p>
              ) : history.loading && !history.data ? (
                <Loading label="Chargement de l’historique…" />
              ) : !history.data?.length ? (
                <Empty title="Aucune publication" message="Aucune modification de paramètres n’a encore été enregistrée." />
              ) : (
                <div className="stack" style={{ gap: 10 }}>
                  {history.data.map((entry) => {
                    const details = sanitizeCurrencyHistory(entry.details ?? {});
                    const changedKeys = Object.keys(details.after ?? {});
                    return (
                      <div key={entry.id} className="note">
                        <div className="note-head">
                          <span>
                            {actionLabels[entry.action] ?? entry.action} · {date(entry.created_at)}
                          </span>
                          <span className="mono">{String(entry.actor_id ?? '').slice(0, 8)}…</span>
                        </div>
                        <p style={{ fontSize: 12 }}>
                          {sanitizeCurrencyHistory(entry.justification) || 'Sans justification.'}
                        </p>
                        {changedKeys.length ? (
                          <p className="muted" style={{ fontSize: 12, marginTop: 4 }}>
                            Valeurs publiées :{' '}
                            {changedKeys
                              .slice(0, 6)
                              .map((key) => `${key}=${String(details.after[key])}`)
                              .join(' · ')}
                            {changedKeys.length > 6 ? '…' : ''}
                          </p>
                        ) : null}
                      </div>
                    );
                  })}
                </div>
              )}
            </Card>

            <Card title="Procédure" icon={ShieldCheck}>
              <ol className="stack" style={{ margin: 0, paddingLeft: 18, gap: 6, fontSize: 12, color: 'var(--text-2)' }}>
                <li>Vérifier l’aperçu avant/après et les bornes métier.</li>
                <li>Publier avec une justification compréhensible par un auditeur.</li>
                <li>Contrôler le résultat sur une commande de recette.</li>
                <li>Restaurer les valeurs précédentes en cas d’écart inattendu.</li>
              </ol>
              <p className="muted" style={{ fontSize: 12, marginTop: 10 }}>
                Une restauration crée une nouvelle entrée d’audit ; l’historique n’est jamais
                réécrit.
              </p>
            </Card>
          </div>
        </div>
      )}

      {confirming ? (
        <Modal
          title="Publier les paramètres"
          subtitle={`${changes.length} valeur(s) vont être appliquées aux nouvelles commandes.`}
          onClose={() => !busy && setConfirming(false)}
          footer={
            <>
              <Button variant="ghost" onClick={() => setConfirming(false)} disabled={busy}>
                Annuler
              </Button>
              <Button
                variant="primary"
                onClick={save}
                loading={busy}
                disabled={reason.trim().length < 3 || Object.keys(errors).length > 0}
              >
                Confirmer la publication
              </Button>
            </>
          }
        >
          <ErrorBanner message={error} />
          <div className="diff">
            {changes.map((change) => (
              <div className="diff-row" key={change.key}>
                <span>{change.label}</span>
                <span className="diff-before tnum">{String(change.before ?? '—')}</span>
                <span className="diff-after tnum">{String(change.after ?? '—')}</span>
              </div>
            ))}
          </div>
          <div className="field">
            <label className="field-label" htmlFor="settings-reason">
              Justification de la publication
            </label>
            <textarea
              id="settings-reason"
              className="textarea"
              value={reason}
              minLength={3}
              onChange={(event) => setReason(event.target.value)}
              placeholder="Ex. : revalorisation du tarif kilométrique validée par la direction le 12/11."
            />
            <span className="field-hint">
              Cette justification apparaît dans le journal d’audit avec votre identité.
            </span>
          </div>
        </Modal>
      ) : null}
    </>
  );
}
