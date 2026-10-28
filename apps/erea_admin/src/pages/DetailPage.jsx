import React, { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { db, rpc, edge, money, date, labels, can } from '../backend.js';
import { useAuth } from '../auth.jsx';
import {
  useRemote,
  Panel,
  Value,
  DataTable,
  Loading,
  ErrorBanner,
  PageHead,
  ActionDialog,
  action,
  cell,
} from '../components.jsx';
import { catalog, fieldNames } from '../catalog.js';

async function query(table, filters = {}, limit = 100) {
  let q = db.from(table).select('*');
  for (const [key, value] of Object.entries(filters)) q = q.eq(key, value);
  const { data, error } = await q.limit(limit);
  if (error) throw error;
  return data;
}

function Fields({ row }) {
  return (
    <dl>
      {Object.entries(fieldNames)
        .filter(([key]) => row?.[key] != null)
        .map(([key, label]) => (
          <Value
            key={key}
            label={label}
            value={cell(
              row[key],
              {
                format: key.endsWith('_at')
                  ? 'date'
                  : ['status', 'verification_status', 'role', 'admin_role'].includes(key)
                  ? 'status'
                  : undefined,
              },
              row
            )}
          />
        ))}
    </dl>
  );
}

export function DetailPage({ kind }) {
  const { id } = useParams();
  const { role } = useAuth();
  const config = catalog[kind];
  const [dialog, setDialog] = useState(null);
  const [document, setDocument] = useState(null);
  const [actionError, setActionError] = useState('');

  const remote = useRemote(async () => {
    const field = kind === 'admins' ? 'user_id' : 'id';
    const rows = await query(config.table, { [field]: id }, 1);
    if (!rows[0]) throw Error('Ce dossier est introuvable.');
    const row = rows[0];
    const extra = {};

    if (['pros', 'kyc'].includes(kind)) {
      extra.profile = (await query('profiles', { id }, 1))[0];
      extra.documents = await query('pro_documents', { pro_id: id });
      extra.services = await query('pro_services', { pro_id: id });
      extra.wallets = await query('wallet_accounts', { pro_id: id });
      extra.orders = await query('orders', { pro_id: id });
      extra.salon = (await query('salons', { pro_id: id }, 1))[0];
      extra.reviews = await query('reviews', { pro_id: id });
    }
    if (kind === 'clients') extra.orders = await query('orders', { client_id: id });
    if (kind === 'orders') {
      extra.location = (await query('order_locations', { order_id: id }, 1))[0];
      extra.events = await query('order_events', { order_id: id });
      extra.client = (await query('profiles', { id: row.client_id }, 1))[0];
      if (row.pro_id) extra.profile = (await query('profiles', { id: row.pro_id }, 1))[0];
    }
    if (kind === 'disputes') extra.messages = await query('dispute_messages', { dispute_id: id });
    if (kind === 'recharges') extra.events = await query('payment_events', { recharge_id: id });
    return { row, ...extra };
  }, [kind, id]);

  const d = remote.data;
  const row = d?.row;
  const support = can(role, 'support');
  const finance = can(role, 'finance');
  const submit = (data, reason) => action(dialog, id, data, reason).then(remote.reload);

  return (
    <>
      <PageHead
        title={d?.profile?.full_name ?? (kind === 'clients' ? row?.full_name : config.title)}
        subtitle={id}
      >
        <Link to={'/' + kind}>← Retour</Link>
      </PageHead>

      <ErrorBanner message={remote.error} onRetry={remote.reload} />
      <ErrorBanner message={actionError} onRetry={() => setActionError('')} />

      {!d ? (
        <Loading />
      ) : (
        <>
          <div className="head-actions">
            {['pros', 'clients'].includes(kind) && support && (
              <button
                className="secondary"
                onClick={() =>
                  setDialog((d.profile ?? row).is_suspended ? 'reactivate' : 'suspend')
                }
              >
                {(d.profile ?? row).is_suspended ? 'Réactiver' : 'Suspendre'}
              </button>
            )}
            {['pros', 'kyc'].includes(kind) && row.verification_status === 'pending' && support && (
              <>
                <button onClick={() => setDialog('approve_kyc')}>Valider l’identité</button>
                <button className="secondary" onClick={() => setDialog('reject_kyc')}>
                  Refuser
                </button>
              </>
            )}
            {kind === 'pros' && finance && (
              <button onClick={() => setDialog('adjust_wallet')}>Ajuster le wallet</button>
            )}
            {kind === 'disputes' && support && ['open', 'in_progress'].includes(row.status) && (
              <>
                <button
                  className="secondary"
                  onClick={() =>
                    action('assign_dispute', id, {}, null)
                      .then(remote.reload)
                      .catch((e) => setActionError(e.message))
                  }
                >
                  M’assigner
                </button>
                <button onClick={() => setDialog('resolve_dispute')}>Clôturer le litige</button>
                <button className="secondary" onClick={() => setDialog('note')}>
                  Ajouter une note
                </button>
              </>
            )}
            {kind === 'reviews' && support && (
              <button onClick={() => setDialog('moderate_review')}>Modérer cet avis</button>
            )}
            {kind === 'recharges' && finance && row.status !== 'success' && (
              <button
                onClick={() =>
                  edge('reconcile-recharge', { id })
                    .then(remote.reload)
                    .catch((e) => setActionError(e.message))
                }
              >
                Re-vérifier Flexpaie
              </button>
            )}
            {kind === 'admins' && can(role, 'super_admin') && (
              <button onClick={() => setDialog('membership')}>Modifier le rôle</button>
            )}
          </div>

          <div className="grid-two">
            <Panel title="Informations">
              <Fields row={{ ...row, ...d.profile }} />
            </Panel>
            <Panel title={kind === 'orders' ? 'Prix et trajet' : 'Données associées'}>
              {d.wallets?.map((w) => (
                <Value
                  key={w.currency}
                  label={'Wallet · ' + w.currency}
                  value={money(w.balance, w.currency)}
                />
              ))}
              {d.services?.map((s) => (
                <Value
                  key={s.id}
                  label={labels[s.service_type]}
                  value={money(s.base_price, s.currency)}
                />
              ))}
              {d.salon && <Fields row={d.salon} />}
              {d.location && (
                <>
                  <Value label="Adresse" value={d.location.address} />
                  <Value label="Repère" value={d.location.landmark} />
                  <a
                    target="_blank"
                    rel="noreferrer"
                    href={`https://www.google.com/maps/search/?api=1&query=${d.location.origin_lat},${d.location.origin_lng}`}
                  >
                    Ouvrir la carte du trajet
                  </a>
                </>
              )}
              {d.client && (
                <Value
                  label="Client"
                  value={<Link to={'/clients/' + d.client.id}>{d.client.full_name}</Link>}
                />
              )}
              {d.events
                ?.filter((e) => e.status)
                .map((e) => (
                  <Value
                    key={e.id}
                    label={labels[e.status] ?? e.status}
                    value={date(e.created_at)}
                  />
                ))}
            </Panel>
          </div>

          {d.documents && (
            <Panel title="Documents confidentiels">
              {d.documents.map((doc) => (
                <button
                  className="secondary"
                  key={doc.id}
                  onClick={async () => {
                    try {
                      const result = await edge('admin-document-url', { document_id: doc.id });
                      setDocument({ ...result, kind: doc.kind });
                    } catch (e) {
                      setActionError(e.message);
                    }
                  }}
                >
                  {doc.kind === 'front' ? 'Recto' : doc.kind === 'back' ? 'Verso' : 'Selfie'} · Consulter
                </button>
              ))}
            </Panel>
          )}

          {d.orders && (
            <Panel title="Historique des commandes">
              <DataTable
                rows={d.orders}
                columns={catalog.orders.columns}
                onRow={(o) => window.location.assign('/orders/' + o.id)}
              />
            </Panel>
          )}

          {d.messages && (
            <Panel title="Discussion et notes internes">
              {d.messages.map((m) => (
                <article key={m.id} className="note">
                  <small>
                    {date(m.created_at)} · {m.is_internal ? 'Note interne' : 'Message'}
                  </small>
                  <p>{m.body}</p>
                </article>
              ))}
            </Panel>
          )}

          {kind === 'disputes' && row.attachments?.length > 0 && (
            <Panel title="Pièces jointes confidentielles">
              {row.attachments.map((_, index) => (
                <button
                  className="secondary"
                  key={index}
                  onClick={async () => {
                    try {
                      const result = await edge('admin-document-url', {
                        dispute_id: id,
                        attachment_index: index,
                      });
                      setDocument({ ...result, kind: 'dispute' });
                    } catch (e) {
                      setActionError(e.message);
                    }
                  }}
                >
                  Pièce jointe {index + 1} · Consulter
                </button>
              ))}
            </Panel>
          )}

          {d.reviews && (
            <Panel title="Avis du client">
              <DataTable rows={d.reviews} columns={catalog.reviews.columns} />
            </Panel>
          )}

          {kind === 'recharges' && (
            <Panel title="Contrôles du paiement">
              <p>
                {d.events?.length ?? 0} événement(s) vérifié(s) enregistré(s). Le solde est crédité uniquement après confirmation auprès de Flexpaie.
              </p>
            </Panel>
          )}
        </>
      )}

      {dialog && (
        <ActionDialog
          title={
            {
              approve_kyc: 'Valider l’identité',
              reject_kyc: 'Refuser le dossier',
              adjust_wallet: 'Ajuster le wallet',
              resolve_dispute: 'Clôturer le litige',
              note: 'Ajouter une note interne',
              membership: 'Modifier les droits',
              moderate_review: 'Modérer l’avis',
              suspend: 'Suspendre le compte',
              reactivate: 'Réactiver le compte',
            }[dialog]
          }
          onClose={() => setDialog(null)}
          reasonRequired={dialog !== 'approve_kyc'}
          warning={
            dialog === 'adjust_wallet'
              ? 'Vérifiez le montant et le signe : positif pour créditer, négatif pour débiter.'
              : ''
          }
          fields={
            dialog === 'adjust_wallet'
              ? [
                  { key: 'amount', label: 'Montant signé', type: 'number' },
                  { key: 'currency', label: 'Devise', options: ['USD', 'CDF'] },
                ]
              : dialog === 'resolve_dispute'
              ? [
                  {
                    key: 'decision',
                    label: 'Décision',
                    options: [
                      { value: 'resolve', label: 'Résoudre' },
                      { value: 'reject', label: 'Rejeter' },
                    ],
                  },
                ]
              : dialog === 'membership'
              ? [
                  {
                    key: 'admin_role',
                    label: 'Rôle',
                    options: ['super_admin', 'support', 'finance', 'read_only'],
                  },
                  {
                    key: 'is_active',
                    label: 'Accès',
                    options: [
                      { value: 'true', label: 'Actif' },
                      { value: 'false', label: 'Désactivé' },
                    ],
                  },
                ]
              : dialog === 'moderate_review'
              ? [{ key: 'status', label: 'Publication', options: ['published', 'hidden'] }]
              : []
          }
          initial={
            dialog === 'adjust_wallet'
              ? { currency: 'USD', idempotency_key: crypto.randomUUID() }
              : dialog === 'membership'
              ? { admin_role: row?.admin_role, is_active: String(row?.is_active) }
              : dialog === 'moderate_review'
              ? { status: row?.status === 'hidden' ? 'published' : 'hidden' }
              : { decision: 'resolve' }
          }
          onSubmit={
            dialog === 'note'
              ? (_, reason) =>
                  rpc('add_dispute_message', {
                    p_dispute: id,
                    p_body: reason,
                    p_internal: true,
                  }).then(remote.reload)
              : (data, reason) =>
                  submit(
                    {
                      ...data,
                      ...(dialog === 'membership' ? { is_active: data.is_active === 'true' } : {}),
                    },
                    reason
                  )
          }
        />
      )}

      {document && (
        <div className="modal-backdrop">
          <section role="dialog" aria-modal="true" className="modal">
            <button className="quiet" onClick={() => setDocument(null)} aria-label="Fermer">
              ×
            </button>
            <h2>{document.kind === 'dispute' ? 'Pièce jointe du litige' : 'Document d’identité'}</h2>
            <p>Accès confidentiel, journalisé. Le lien expire après 120 secondes.</p>
            <img
              className="document"
              alt={document.kind === 'dispute' ? 'Pièce jointe confidentielle' : 'Pièce d’identité confidentielle'}
              src={document.url}
            />
          </section>
        </div>
      )}
    </>
  );
}
