import React, { useState } from 'react';
import { db, can } from '../backend.js';
import { useAuth } from '../auth.jsx';
import {
  useRemote,
  Panel,
  Loading,
  ErrorBanner,
  PageHead,
  ActionDialog,
  action,
} from '../components.jsx';

async function query(table, filters = {}, limit = 100) {
  let q = db.from(table).select('*');
  for (const [key, value] of Object.entries(filters)) q = q.eq(key, value);
  const { data, error } = await q.limit(limit);
  if (error) throw error;
  return data;
}

const settingsFields = [
  ['commission_rate', 'Commission (0,20 = 20 %)'],
  ['minimum_usd', 'Minimum wallet USD'],
  ['minimum_cdf', 'Minimum wallet CDF'],
  ['km_usd', 'Tarif/km USD'],
  ['km_cdf', 'Tarif/km CDF'],
  ['penalty_usd', 'Pénalité USD'],
  ['penalty_cdf', 'Pénalité CDF'],
  ['night_multiplier', 'Multiplicateur de nuit'],
  ['night_start', 'Début de nuit (heure)'],
  ['night_end', 'Fin de nuit (heure)'],
  ['radius_km', 'Rayon de recherche (km)'],
  ['offer_seconds', 'Durée d’une demande (secondes)'],
  ['search_seconds', 'Durée de recherche (secondes)'],
  ['grace_seconds', 'Grâce d’annulation Pro (secondes)'],
  ['presence_seconds', 'Expiration présence (secondes)'],
];

export function Settings() {
  const { role } = useAuth();
  const [draft, setDraft] = useState(null);
  const [dialog, setDialog] = useState(false);

  const remote = useRemote(async () => (await query('app_settings'))[0], []);
  const values = draft ?? remote.data;

  return (
    <>
      <PageHead
        title="Paramètres système"
        subtitle="Les changements concernent les nouvelles commandes"
      />
      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      {!values ? (
        <Loading />
      ) : (
        <Panel>
          <div className="settings-grid">
            {settingsFields.map(([key, label]) => (
              <label key={key}>
                {label}
                <input
                  type="number"
                  step="0.01"
                  value={values[key]}
                  disabled={!can(role, 'super_admin')}
                  onChange={(e) =>
                    setDraft({ ...values, [key]: Number(e.target.value) })
                  }
                />
              </label>
            ))}
            <label>
              Téléphone du support
              <input
                value={values.support_phone ?? ''}
                placeholder="+243…"
                disabled={!can(role, 'super_admin')}
                onChange={(e) =>
                  setDraft({ ...values, support_phone: e.target.value || null })
                }
              />
            </label>
            <label>
              Message de maintenance
              <textarea
                value={values.maintenance_message ?? ''}
                disabled={!can(role, 'super_admin')}
                onChange={(e) =>
                  setDraft({
                    ...values,
                    maintenance_message: e.target.value || null,
                  })
                }
              />
            </label>
          </div>

          {can(role, 'super_admin') && (
            <button onClick={() => setDialog(true)} disabled={!draft}>
              Enregistrer les paramètres
            </button>
          )}
        </Panel>
      )}

      {dialog && (
        <ActionDialog
          title="Confirmer les paramètres"
          onClose={() => setDialog(false)}
          warning="Le tarif des commandes déjà créées reste identique."
          onSubmit={(_, reason) => {
            const payload = Object.fromEntries([
              ...settingsFields.map((f) => [f[0], values[f[0]]]),
              ['support_phone', values.support_phone],
              ['maintenance_message', values.maintenance_message],
            ]);
            return action('settings', null, payload, reason).then(() => {
              setDraft(null);
              return remote.reload();
            });
          }}
        />
      )}
    </>
  );
}
