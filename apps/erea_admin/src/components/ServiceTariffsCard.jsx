import React, { useState } from 'react';
import { Tag } from 'lucide-react';
import { db } from '../backend.js';
import { date, money } from '../format.js';
import { useRemote } from './useRemote.js';
import { ActionDialog, action } from './ActionDialog.jsx';
import { Button, Card, ErrorBanner, Loading } from './ui.jsx';
import { SERVICE_LABELS, TARIFF_MAX, TARIFF_MIN, tariffError } from '../tariffs.js';

/**
 * Tarif unique de chaque prestation, en CDF.
 * C'est le prix de la prestation pour tous les pros ; le client paie ce tarif
 * plus le déplacement au km et l'éventuelle majoration de nuit. Le serveur
 * refuse tout devis en dessous.
 */
export function ServiceTariffsCard({ editable }) {
  const [editing, setEditing] = useState(null);
  const tariffs = useRemote(
    async () => {
      const { data, error } = await db
        .from('service_tariffs')
        .select('service_type,price_cdf,is_active,updated_at');
      if (error) throw error;
      const order = Object.keys(SERVICE_LABELS);
      return (data ?? []).sort(
        (a, b) => order.indexOf(a.service_type) - order.indexOf(b.service_type)
      );
    },
    [],
    { pollMs: 0 }
  );

  return (
    <Card
      title="Tarifs des prestations"
      icon={Tag}
      subtitle="Prix unique de chaque prestation, identique pour tous les professionnels. Le client paie ce tarif, plus le déplacement et la majoration de nuit. Aucune commande ne peut passer en dessous."
    >
      <ErrorBanner message={tariffs.error} onRetry={tariffs.reload} />
      {!tariffs.data ? (
        <Loading label="Chargement des tarifs…" />
      ) : (
        <div className="diff">
          {tariffs.data.map((row) => (
            <div className="diff-row" key={row.service_type}>
              <span>{SERVICE_LABELS[row.service_type] ?? row.service_type}</span>
              <span className="tnum" style={{ fontWeight: 700 }}>
                {money(row.price_cdf)}
              </span>
              <span className="muted" style={{ fontSize: 12 }}>
                Mis à jour le {date(row.updated_at)}
              </span>
              {editable ? (
                <Button variant="ghost" onClick={() => setEditing(row)}>
                  Modifier
                </Button>
              ) : null}
            </div>
          ))}
        </div>
      )}

      {editing ? (
        <ActionDialog
          title={`Tarif · ${SERVICE_LABELS[editing.service_type] ?? editing.service_type}`}
          subtitle={`Tarif actuel : ${money(editing.price_cdf)}. Le nouveau tarif s’applique aux prochaines commandes ; les commandes en cours gardent leur prix.`}
          fields={[
            {
              key: 'price_cdf',
              label: 'Nouveau tarif (CDF)',
              type: 'number',
              min: TARIFF_MIN,
              max: TARIFF_MAX,
              validate: (value) => tariffError(value),
            },
          ]}
          initial={{ price_cdf: Number(editing.price_cdf) }}
          reasonHint="Ex. : nouveau tarif validé par la direction le 15/12."
          submitLabel="Publier le tarif"
          onClose={() => setEditing(null)}
          onDone={() => tariffs.reload()}
          onSubmit={(values, reason) =>
            action(
              'service_tariff',
              null,
              { service_type: editing.service_type, price_cdf: Number(values.price_cdf) },
              reason
            )
          }
        />
      ) : null}
    </Card>
  );
}
