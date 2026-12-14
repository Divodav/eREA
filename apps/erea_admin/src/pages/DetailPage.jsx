import React, { useEffect, useMemo, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import {
  AlertTriangle,
  ArrowLeft,
  BadgeCheck,
  Banknote,
  Check,
  CheckCircle2,
  CircleAlert,
  Clock3,
  ExternalLink,
  FileText,
  History,
  Image as ImageIcon,
  MessageSquare,
  RefreshCw,
  ShieldAlert,
  ShieldCheck,
  Star,
  UserRound,
  Wallet,
  X,
} from 'lucide-react';
import { db, edge, labels, rpc, actionLabels } from '../backend.js';
import { canAct, canRead, masksPii } from '../capabilities.js';
import { useAuth } from '../auth.jsx';
import {
  date,
  formatPhone,
  maskCoord,
  maskName,
  maskPhone,
  money,
  relativeTime,
  sanitizeCurrencyHistory,
  slaInfo,
  timeOnly,
} from '../format.js';
import { useRemote } from '../components/useRemote.js';
import {
  Badge,
  Button,
  Card,
  Empty,
  ErrorBanner,
  KeyValue,
  Loading,
  Modal,
  PageHead,
  ScoreBadge,
  Stars,
  StatusBadge,
  cell,
  useToast,
} from '../components/ui.jsx';
import { ActionDialog, KYC_REASONS, ROLE_OPTIONS, action } from '../components/ActionDialog.jsx';
import { profileTableFor } from '../profile-source.js';

const KYC_DOCUMENTS = [
  { kind: 'front', label: 'Pièce d’identité — recto' },
  { kind: 'back', label: 'Pièce d’identité — verso' },
  { kind: 'selfie', label: 'Selfie de vérification' },
];

const PROFILE_SELECT = 'id,full_name,phone_number,role,is_suspended,suspension_reason,created_at';
const PRO_SELECT =
  'id,verification_status,verification_reason,document_type,is_live,is_in_service,active_currency,current_lat,current_lng,heartbeat_at,system_score,updated_at';
const ORDER_SELECT =
  'id,created_at,status,service_type,travel_option,currency,estimated_price,base_price,travel_price,night_surcharge,distance_km,commission_rate,commission_amount,penalty_amount,client_id,pro_id,cancel_reason,accepted_at,completed_at,cancelled_at,search_expires_at';
const REVIEW_SELECT = 'id,created_at,rating,comment,tags,status,client_id,pro_id,order_id';
const DISPUTE_SELECT =
  'id,created_at,status,reason,description,attachments,assigned_to,resolution,resolved_at,order_id,author_id';
const RECHARGE_SELECT =
  'id,created_at,updated_at,status,reference,flexpaie_reference,amount,currency,operator,phone,pro_id,message,initiated_at';

async function one(table, select, filters) {
  let query = db.from(table).select(select);
  Object.entries(filters).forEach(([key, value]) => {
    query = query.eq(key, value);
  });
  const { data, error } = await query.limit(1).maybeSingle();
  if (error) throw error;
  return data ?? null;
}

async function many(table, select, filters, { orderBy = 'created_at', ascending = false, limit = 12 } = {}) {
  let query = db.from(table).select(select);
  Object.entries(filters).forEach(([key, value]) => {
    query = query.eq(key, value);
  });
  const { data, error } = await query.order(orderBy, { ascending }).limit(limit);
  if (error) throw error;
  return data ?? [];
}

async function actorNames(rows, role) {
  const ids = [...new Set(rows.map((row) => row.actor_id).filter(Boolean))];
  if (!ids.length) return rows;
  const { data, error } = await db.from(profileTableFor(role)).select('id,full_name').in('id', ids);
  if (error) throw error;
  const names = new Map((data ?? []).map((row) => [row.id, row.full_name]));
  return rows.map((row) => ({ ...row, actor_name: names.get(row.actor_id) ?? null }));
}

async function auditTrail(role, targetId) {
  if (!canRead(role, 'audit') || !targetId) return [];
  const rows = await many(
    'admin_audit_log',
    'id,created_at,actor_id,action,justification',
    { target_id: targetId },
    { limit: 8 }
  );
  return actorNames(rows, role);
}

async function loadDetail(kind, id, role) {
  if (kind === 'clients') {
    const [profile, orders, reviews, audit] = await Promise.all([
      one(profileTableFor(role), PROFILE_SELECT, { id }),
      many('orders', ORDER_SELECT, { client_id: id }, { limit: 10 }),
      many('reviews', REVIEW_SELECT, { client_id: id }, { limit: 10 }),
      auditTrail(role, id),
    ]);
    if (!profile) throw Error('Ce compte client est introuvable.');
    return { row: profile, profile, orders, reviews, audit };
  }

  if (kind === 'pros' || kind === 'kyc') {
    const [pro, profile] = await Promise.all([
      one('pro_profiles', PRO_SELECT, { id }),
      one(profileTableFor(role), PROFILE_SELECT, { id }),
    ]);
    if (!pro) throw Error('Ce dossier professionnel est introuvable.');
    const [services, salon, orders, reviews, documents, wallets, audit] = await Promise.all([
      many('pro_services', 'id,service_type,currency,base_price,is_active', { pro_id: id }, { orderBy: 'service_type', limit: 20 }),
      one('salons', 'id,pro_id,name,address,lat,lng,share_opening,is_active', { pro_id: id }),
      many('orders', ORDER_SELECT, { pro_id: id }, { limit: 10 }),
      many('reviews', REVIEW_SELECT, { pro_id: id }, { limit: 10 }),
      canRead(role, 'documents')
        ? many('pro_documents', 'id,pro_id,kind,object_path,created_at', { pro_id: id }, { limit: 6 })
        : Promise.resolve([]),
      canRead(role, 'finance')
        ? many('wallet_accounts', 'pro_id,currency,balance,updated_at', { pro_id: id }, { orderBy: 'updated_at', limit: 4 })
        : Promise.resolve([]),
      auditTrail(role, id),
    ]);
    return { row: pro, pro, profile, documents, services, salon, orders, reviews, wallets, audit };
  }

  if (kind === 'orders') {
    const [order, events, location, dispute, audit] = await Promise.all([
      one('orders', ORDER_SELECT, { id }),
      many('order_events', 'id,order_id,status,actor_id,detail,created_at', { order_id: id }, { ascending: true, limit: 50 }),
      one('order_locations', 'order_id,address,landmark,origin_lat,origin_lng,pro_updated_at,client_updated_at', { order_id: id }),
      one('disputes', DISPUTE_SELECT, { order_id: id }),
      auditTrail(role, id),
    ]);
    if (!order) throw Error('Cette commande est introuvable.');
    const [client, pro] = await Promise.all([
      order.client_id ? one(profileTableFor(role), PROFILE_SELECT, { id: order.client_id }) : null,
      order.pro_id ? one(profileTableFor(role), PROFILE_SELECT, { id: order.pro_id }) : null,
    ]);
    return { row: order, order, client, pro, events, location, dispute, audit };
  }

  if (kind === 'disputes') {
    const [dispute, rawMessages, audit] = await Promise.all([
      one('disputes', DISPUTE_SELECT, { id }),
      many('dispute_messages', 'id,dispute_id,author_id,body,is_internal,created_at', { dispute_id: id }, { ascending: true, limit: 60 }),
      auditTrail(role, id),
    ]);
    if (!dispute) throw Error('Ce litige est introuvable.');
    const order = await one(
      'orders',
      ORDER_SELECT,
      { id: dispute.order_id },
    );
    const [client, pro, author] = await Promise.all([
      order?.client_id ? one(profileTableFor(role), PROFILE_SELECT, { id: order.client_id }) : null,
      order?.pro_id ? one(profileTableFor(role), PROFILE_SELECT, { id: order.pro_id }) : null,
      dispute.author_id ? one(profileTableFor(role), PROFILE_SELECT, { id: dispute.author_id }) : null,
    ]);
    const authorIds = [...new Set(rawMessages.map((message) => message.author_id).filter(Boolean))];
    let messageNames = new Map();
    if (authorIds.length) {
      const { data, error } = await db.from(profileTableFor(role)).select('id,full_name').in('id', authorIds);
      if (error) throw error;
      messageNames = new Map((data ?? []).map((row) => [row.id, row.full_name]));
    }
    const messages = rawMessages.map((message) => ({
      ...message,
      author_name: messageNames.get(message.author_id) ?? null,
    }));
    return { row: dispute, dispute, order, messages, client, pro, author, audit };
  }

  if (kind === 'recharges') {
    const [recharge, events] = await Promise.all([
      one('recharge_requests', RECHARGE_SELECT, { id }),
      many('payment_events', 'id,recharge_id,event_key,payload,created_at', { recharge_id: id }, { limit: 10 }),
    ]);
    if (!recharge) throw Error('Cette recharge est introuvable.');
    const pro = recharge.pro_id
      ? await one(profileTableFor(role), PROFILE_SELECT, { id: recharge.pro_id })
      : null;
    return { row: recharge, recharge, pro, events };
  }

  if (kind === 'reviews') {
    const review = await one('reviews', REVIEW_SELECT, { id });
    if (!review) throw Error('Cet avis est introuvable.');
    const [client, pro, order] = await Promise.all([
      review.client_id ? one(profileTableFor(role), PROFILE_SELECT, { id: review.client_id }) : null,
      review.pro_id ? one(profileTableFor(role), PROFILE_SELECT, { id: review.pro_id }) : null,
      review.order_id ? one('orders', ORDER_SELECT, { id: review.order_id }) : null,
    ]);
    return { row: review, review, client, pro, order };
  }

  if (kind === 'admins') {
    const [membership, profile] = await Promise.all([
      one('admin_memberships', 'user_id,admin_role,is_active,created_at', { user_id: id }),
      one(profileTableFor(role), PROFILE_SELECT, { id }),
    ]);
    if (!membership) throw Error('Cette adhésion administrateur est introuvable.');
    return { row: membership, membership, profile };
  }

  throw Error('Type de dossier inconnu.');
}

function useDocumentViewer() {
  const [viewer, setViewer] = useState(null);
  const [error, setError] = useState('');

  async function open(payload, title) {
    setError('');
    try {
      const result = await edge('admin-document-url', payload);
      setViewer({ url: result.url, title, expiresAt: Date.now() + 120000 });
    } catch (exception) {
      setError(exception.message);
    }
  }

  return { viewer, setViewer, open, error };
}

function DocumentViewer({ viewer, onClose }) {
  const [now, setNow] = useState(Date.now());
  const [loaded, setLoaded] = useState(false);
  const isPdf = viewer.url?.toLowerCase().includes('.pdf');

  useEffect(() => {
    setLoaded(false);
    const timer = window.setInterval(() => setNow(Date.now()), 1000);
    return () => window.clearInterval(timer);
  }, [viewer.url]);

  const remaining = Math.max(0, Math.ceil((viewer.expiresAt - now) / 1000));
  const expired = remaining <= 0;
  const pct = Math.min(100, Math.round((remaining / 120) * 100));
  const countdownColor = remaining > 60 ? 'var(--green)' : remaining > 20 ? 'var(--amber)' : 'var(--red)';

  return (
    <Modal
      title={viewer.title}
      subtitle="Accès confidentiel et journalisé — lien signé à usage unique, 120 s."
      onClose={onClose}
      wide
      footer={
        <>
          {!expired && (
            <a
              href={viewer.url}
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-ghost btn-sm"
              style={{ marginRight: 'auto' }}
            >
              <ExternalLink size={13} aria-hidden="true" />
              Ouvrir dans un onglet
            </a>
          )}
          <Button variant="secondary" onClick={onClose}>Fermer</Button>
        </>
      }
    >
      {/* Barre de décompte */}
      <div style={{ marginBottom: 14 }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 5 }}>
          <span className="muted" style={{ fontSize: 12, display: 'flex', alignItems: 'center', gap: 6 }}>
            <ShieldAlert size={12} aria-hidden="true" />
            {expired
              ? 'Lien expiré — refermez et rouvrez la pièce.'
              : `Lien signé valide encore ${remaining} s`}
          </span>
          {!expired && (
            <span style={{ fontSize: 12, fontVariantNumeric: 'tabular-nums', color: countdownColor, fontWeight: 600 }}>
              {remaining}s
            </span>
          )}
        </div>
        <div className="progress" style={{ height: 4 }}>
          <div
            className="progress-bar"
            style={{
              width: `${expired ? 0 : pct}%`,
              background: countdownColor,
              transition: 'width 1s linear, background 1s',
            }}
          />
        </div>
      </div>

      {expired ? (
        <Empty
          title="Accès expiré"
          message="Pour des raisons de sécurité, le lien signé n'est plus valide. Fermez et rouvrez la pièce."
        />
      ) : isPdf ? (
        <iframe
          src={viewer.url}
          title={viewer.title}
          style={{
            display: 'block',
            width: '100%',
            height: '65vh',
            border: '1px solid var(--line)',
            borderRadius: 10,
            background: '#fff',
          }}
        />
      ) : (
        <div style={{ position: 'relative', minHeight: 120 }}>
          {!loaded && (
            <div style={{
              position: 'absolute', inset: 0, display: 'flex', alignItems: 'center',
              justifyContent: 'center', borderRadius: 10,
            }}>
              <RefreshCw size={22} style={{ animation: 'spin 1s linear infinite', color: 'var(--gold)' }} aria-hidden="true" />
            </div>
          )}
          <img
            src={viewer.url}
            alt={viewer.title}
            onLoad={() => setLoaded(true)}
            style={{
              display: 'block',
              width: '100%',
              maxHeight: '65vh',
              objectFit: 'contain',
              borderRadius: 10,
              border: '1px solid var(--line)',
              background: '#000',
              opacity: loaded ? 1 : 0,
              transition: 'opacity 0.3s',
            }}
          />
        </div>
      )}
    </Modal>
  );
}

function Section({ title, icon: Icon, action, children }) {
  return (
    <Card
      title={title}
      icon={Icon}
      actions={action}
      flush={Boolean(action)}
    >
      <div style={{ padding: action ? 0 : undefined }}>{children}</div>
    </Card>
  );
}

function OrderList({ orders, role }) {
  if (!orders?.length) return <Empty title="Aucune commande" message="Aucune commande rattachée à ce compte." />;
  return (
    <div className="table-wrap">
      <table className="data">
        <thead>
          <tr>
            <th>Référence</th>
            <th>Date</th>
            <th>Service</th>
            <th>Montant</th>
            <th>Statut</th>
          </tr>
        </thead>
        <tbody>
          {orders.map((order) => (
            <tr key={order.id} className="clickable" onClick={() => window.location.assign(`/orders/${order.id}`)}>
              <td>
                <Link to={`/orders/${order.id}`} className="row-link mono" onClick={(event) => event.stopPropagation()}>
                  {String(order.id).slice(0, 8)}…
                </Link>
              </td>
              <td className="tnum">{date(order.created_at)}</td>
              <td>{labels[order.service_type] ?? order.service_type}</td>
              <td className="tnum">{money(order.estimated_price, order.currency)}</td>
              <td>
                <StatusBadge value={order.status} />
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function ReviewList({ reviews, role }) {
  if (!reviews?.length) return <p className="muted" style={{ fontSize: 12 }}>Aucun avis enregistré.</p>;
  return (
    <div className="stack" style={{ gap: 10 }}>
      {reviews.map((review) => (
        <div key={review.id} className="note">
          <div className="note-head">
            <span className="inline">
              <Stars rating={review.rating} />
              <span className="muted">· {date(review.created_at)}</span>
            </span>
            <StatusBadge value={review.status} />
          </div>
          <p>{review.comment || 'Sans commentaire.'}</p>
        </div>
      ))}
    </div>
  );
}

function KycChecklist({ documents, onOpen, canOpen }) {
  const present = KYC_DOCUMENTS.filter((doc) => documents.some((item) => item.kind === doc.kind));
  const pct = Math.round((present.length / 3) * 100);
  return (
    <div>
      {/* En-tête progression */}
      <div className="inline between" style={{ marginBottom: 8 }}>
        <span className="muted" style={{ fontSize: 12, fontWeight: 500 }}>
          {present.length} / 3 pièces reçues
        </span>
        <Badge tone={present.length === 3 ? 'good' : present.length > 0 ? 'warn' : 'bad'}>
          {present.length === 3 ? 'Dossier complet' : present.length === 0 ? 'Aucun document' : 'Dossier incomplet'}
        </Badge>
      </div>

      {/* Barre de progression */}
      <div className="progress" style={{ marginBottom: 16, height: 6 }}>
        <div
          className={`progress-bar ${present.length === 3 ? 'good' : 'warn'}`}
          style={{ width: `${pct}%`, transition: 'width 0.4s ease' }}
        />
      </div>

      {/* Liste des pièces */}
      <ul className="stack" style={{ listStyle: 'none', margin: 0, padding: 0, gap: 10 }}>
        {KYC_DOCUMENTS.map((doc) => {
          const found = documents.find((item) => item.kind === doc.kind);
          return (
            <li
              key={doc.kind}
              className="kyc-doc-row"
              style={{
                border: `1px solid ${found ? 'var(--line-strong)' : 'var(--line)'}`,
                borderRadius: 12,
                padding: '12px 14px',
                gap: 12,
                opacity: found ? 1 : 0.6,
                background: found ? 'rgba(255,255,255,0.025)' : 'transparent',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                transition: 'background 0.15s, border-color 0.15s',
              }}
            >
              <span className="inline" style={{ gap: 10, minWidth: 0 }}>
                {/* Icône statut */}
                <span
                  style={{
                    flexShrink: 0,
                    width: 32,
                    height: 32,
                    borderRadius: 8,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    background: found ? 'var(--green-soft)' : 'var(--amber-soft)',
                  }}
                >
                  {found ? (
                    <CheckCircle2 size={16} style={{ color: 'var(--green)' }} aria-hidden="true" />
                  ) : (
                    <CircleAlert size={16} style={{ color: 'var(--amber)' }} aria-hidden="true" />
                  )}
                </span>
                {/* Libellé */}
                <span style={{ minWidth: 0 }}>
                  <div style={{ fontSize: 14, fontWeight: 600, color: 'var(--text)' }}>{doc.label}</div>
                  <div style={{ fontSize: 12, color: 'var(--text-3)', marginTop: 1 }}>
                    {found ? `Déposé ${relativeTime(found.created_at)}` : 'Pièce manquante'}
                  </div>
                </span>
              </span>

              {/* Bouton consulter */}
              {found && canOpen ? (
                <button
                  className="kyc-view-btn"
                  onClick={() => onOpen({ document_id: found.id }, doc.label)}
                  title={`Consulter : ${doc.label}`}
                >
                  <ImageIcon size={13} aria-hidden="true" />
                  Consulter
                </button>
              ) : found ? (
                <span style={{ fontSize: 12, color: 'var(--text-4)' }}>Accès restreint</span>
              ) : null}
            </li>
          );
        })}
      </ul>

      {/* Message d'accès */}
      {canOpen && present.length === 0 && (
        <p className="muted" style={{ fontSize: 12, marginTop: 12, textAlign: 'center' }}>
          Aucun document déposé par le professionnel.
        </p>
      )}
    </div>
  );
}

function Timeline({ events, currentStatus }) {
  if (!events?.length) return <Empty title="Aucun événement" message="Le fil d’événements de cette commande est vide." />;
  return (
    <ol className="timeline">
      {events.map((event) => (
        <li
          key={event.id}
          className={`timeline-item ${event.status === currentStatus ? 'current' : 'done'}`}
        >
          <div className="timeline-title">
            <span>{labels[event.status] ?? event.status}</span>
            <span className="timeline-time">{date(event.created_at)}</span>
          </div>
          {event.detail ? <p className="timeline-note">{event.detail}</p> : null}
        </li>
      ))}
    </ol>
  );
}

export function DetailPage({ kind }) {
  const { id } = useParams();
  // Une instance par dossier : en passant d'un dossier à un autre de même
  // type, rien de l'ancien (données, dialogue ouvert, document) ne reste
  // affiché pendant que les actions visent déjà le nouvel identifiant.
  return <DetailView key={`${kind}:${id}`} kind={kind} id={id} />;
}

function DetailView({ kind, id }) {
  const { role } = useAuth();
  const { push } = useToast();
  const [dialog, setDialog] = useState(null);
  const [busyAction, setBusyAction] = useState('');
  const { viewer, setViewer, open, error: documentError } = useDocumentViewer();

  const remote = useRemote(() => loadDetail(kind, id, role), [kind, id, role], { pollMs: 0 });
  const data = remote.data;
  const row = data?.row;
  const masked = masksPii(role);

  const support = canAct(role, 'suspend');
  const finance = canAct(role, 'adjust_wallet');

  const title = useMemo(() => {
    if (!data) return 'Dossier';
    if (kind === 'orders') return `Commande ${String(row.id).slice(0, 8)}`;
    if (kind === 'disputes') return `Litige ${String(row.id).slice(0, 8)}`;
    if (kind === 'recharges') return `Recharge ${row.reference}`;
    if (kind === 'reviews') return 'Avis client';
    if (kind === 'admins') return masked ? 'Opérateur' : data.profile?.full_name || 'Opérateur';
    const name = data.profile?.full_name ?? data.pro?.full_name;
    return masked ? maskName(name || 'Compte') : name || 'Compte';
  }, [data, kind, masked, row]);

  async function run(actionName, payload, reason, fn) {
    setBusyAction(actionName);
    try {
      if (fn) await fn();
      else await action(actionName, payload.target ?? id, payload.data ?? {}, reason);
      await remote.reload();
      push({ title: 'Action enregistrée', message: 'Le dossier est à jour et l’action est auditée.' });
    } catch (exception) {
      push({ title: 'Action refusée', message: exception.message, tone: 'bad' });
      throw exception;
    } finally {
      setBusyAction('');
    }
  }

  if (!data && remote.loading) {
    return (
      <>
        <PageHead title="Chargement du dossier" subtitle={id} />
        <Loading />
      </>
    );
  }

  if (!data) {
    return (
      <>
        <PageHead
          title="Dossier introuvable"
          subtitle={id}
          breadcrumb={
            <Link to={`/${kind}`}>
              <ArrowLeft size={11} style={{ display: 'inline', marginRight: 4 }} />
              Retour à la liste
            </Link>
          }
        />
        <ErrorBanner message={remote.error} onRetry={remote.reload} />
        <Empty title="Aucun dossier" message="Ce dossier n’existe pas ou n’est pas accessible avec votre rôle." />
      </>
    );
  }

  const actions = [];

  if (['pros', 'kyc'].includes(kind) && row.verification_status === 'pending' && support) {
    const documentCount = data.documents?.length ?? 0;
    actions.push(
      <Button
        key="approve"
        icon={BadgeCheck}
        variant="primary"
        disabled={documentCount < 3}
        title={documentCount < 3 ? `${3 - documentCount} pièce(s) manquante(s) — les 3 sont requises.` : 'Valider le dossier KYC'}
        onClick={() =>
          setDialog({
            type: 'approve_kyc',
            title: 'Valider l’identité',
            subtitle: 'Le dossier sera marqué validé et le professionnel pourra recharger son wallet.',
            reasonRequired: false,
          })
        }
      >
        Valider l’identité
      </Button>
    );
    actions.push(
      <Button
        key="reject"
        icon={X}
        variant="danger"
        onClick={() =>
          setDialog({
            type: 'reject_kyc',
            title: 'Refuser le dossier KYC',
            subtitle: 'Un motif structuré est obligatoire pour guider le professionnel.',
            fields: [
              {
                key: 'motif',
                label: 'Motif du refus',
                options: KYC_REASONS,
              },
            ],
            initial: { motif: KYC_REASONS[0].value },
          })
        }
      >
        Refuser
      </Button>
    );
  }

  if (['pros', 'clients', 'kyc'].includes(kind) && support) {
    const profile = data.profile ?? row;
    actions.push(
      <Button
        key="suspend"
        icon={profile.is_suspended ? Check : AlertTriangle}
        variant={profile.is_suspended ? 'secondary' : 'danger'}
        onClick={() =>
          setDialog({
            type: profile.is_suspended ? 'reactivate' : 'suspend',
            title: profile.is_suspended ? 'Réactiver le compte' : 'Suspendre le compte',
            subtitle: profile.is_suspended
              ? 'Le compte retrouvera l’accès à l’application.'
              : 'Le compte perd immédiatement l’accès. Le motif est notifié au titulaire.',
            danger: !profile.is_suspended,
          })
        }
      >
        {profile.is_suspended ? 'Réactiver' : 'Suspendre'}
      </Button>
    );
  }

  if (kind === 'pros' && finance) {
    actions.push(
      <Button
        key="wallet"
        icon={Wallet}
        onClick={() =>
          setDialog({
            type: 'adjust_wallet',
            title: 'Ajuster le wallet',
            subtitle: 'Écriture immuable avec clé d’idempotence et justification.',
            warning:
              'Montant signé : positif pour créditer, négatif pour débiter. Vérifiez la devise et la référence du dossier.',
            fields: [
              {
                key: 'amount',
                label: 'Montant signé',
                type: 'number',
                min: -10000000,
                max: 10000000,
                step: 0.01,
                validate: (amount) => amount === 0 ? 'Le montant doit être différent de zéro.' : null,
              },
              { key: 'currency', label: 'Devise', options: ['CDF'] },
              {
                key: 'reference',
                label: 'Référence du dossier',
                hint: 'Ticket support, référence de recharge ou numéro de commande.',
              },
            ],
            initial: { currency: 'CDF', idempotency_key: crypto.randomUUID() },
          })
        }
      >
        Ajuster le wallet
      </Button>
    );
  }

  if (kind === 'disputes' && support) {
    actions.push(
      <Button
        key="note"
        icon={MessageSquare}
        onClick={() =>
          setDialog({
            type: 'note',
            title: 'Ajouter une note interne',
            subtitle: 'La note est visible uniquement par les opérateurs Support.',
            reasonLabel: 'Note interne',
            submitLabel: 'Enregistrer la note',
          })
        }
      >
        Note interne
      </Button>
    );
    if (['open', 'in_progress'].includes(row.status)) {
      actions.push(
        <Button
          key="assign"
          variant="secondary"
          loading={busyAction === 'assign_dispute'}
          onClick={async () => {
            if (busyAction) return;
            setBusyAction('assign_dispute');
            try {
              await action('assign_dispute', id, {}, null);
              await remote.reload();
              push({ title: 'Litige assigné', message: 'Le dossier vous est désormais attribué.' });
            } catch (exception) {
              push({ title: 'Assignation impossible', message: exception.message, tone: 'bad' });
            } finally {
              setBusyAction('');
            }
          }}
        >
          M’assigner
        </Button>
      );
      actions.push(
        <Button
          key="resolve"
          variant="primary"
          onClick={() =>
            setDialog({
              type: 'resolve_dispute',
              title: 'Clôturer le litige',
              subtitle: 'La décision et sa justification sont notifiées aux deux parties.',
              fields: [
                {
                  key: 'decision',
                  label: 'Décision',
                  options: [
                    { value: 'resolve', label: 'Résoudre (en faveur du demandeur)' },
                    { value: 'reject', label: 'Rejeter (demande non fondée)' },
                  ],
                },
              ],
              initial: { decision: 'resolve' },
            })
          }
        >
          Clôturer
        </Button>
      );
    }
  }

  if (kind === 'reviews' && canAct(role, 'moderate_review')) {
    actions.push(
      <Button
        key="moderate"
        icon={Star}
        onClick={() =>
          setDialog({
            type: 'moderate_review',
            title: 'Modérer l’avis',
            subtitle: 'La modération est tracée dans le journal d’audit.',
            fields: [
              {
                key: 'status',
                label: 'Publication',
                options: [
                  { value: 'published', label: 'Publier' },
                  { value: 'hidden', label: 'Masquer' },
                ],
              },
            ],
            initial: { status: row.status === 'hidden' ? 'published' : 'hidden' },
          })
        }
      >
        Modérer
      </Button>
    );
  }

  if (kind === 'recharges' && row.currency === 'CDF' && canAct(role, 'reconcile_recharge')) {
    actions.push(
      <Button
        key="reconcile"
        icon={RefreshCw}
        variant="primary"
        loading={busyAction === 'reconcile'}
        onClick={async () => {
          setBusyAction('reconcile');
          try {
            await edge('reconcile-recharge', { id });
            await remote.reload();
            push({ title: 'Vérification Flexpaie', message: 'Le statut a été réactualisé.' });
          } catch (exception) {
            push({ title: 'Vérification impossible', message: exception.message, tone: 'bad' });
          } finally {
            setBusyAction('');
          }
        }}
      >
        Re-vérifier Flexpaie
      </Button>
    );
  }

  if (
    kind === 'recharges' && row.currency === 'CDF' &&
    ['pending', 'unknown'].includes(row.status) && canAct(role, 'retry_recharge')
  ) {
    actions.push(
      <Button
        key="retry-recharge"
        icon={RefreshCw}
        variant="danger"
        onClick={() =>
          setDialog({
            type: 'authorize_recharge_retry',
            title: 'Autoriser une nouvelle tentative',
            subtitle: 'La tentative actuelle sera clôturée et le professionnel pourra en créer une nouvelle.',
            warning:
              'À confirmer uniquement après avoir vérifié dans Flexpaie ou auprès de l’opérateur que le paiement précédent a échoué ou n’a pas été débité. Ne validez pas si son résultat reste incertain.',
            fields: [
              {
                key: 'confirmation',
                label: 'Résultat de la vérification',
                options: [
                  { value: 'provider_failed', label: 'Flexpaie confirme l’échec' },
                  { value: 'not_charged', label: 'Aucun débit constaté auprès de l’opérateur' },
                ],
              },
            ],
            initial: { confirmation: '' },
            reasonLabel: 'Référence ou détail de vérification',
            reasonHint:
              'Indiquez le résultat observé dans Flexpaie ou auprès de l’opérateur, ainsi que la référence contrôlée.',
            submitLabel: 'Clôturer et autoriser la reprise',
            danger: true,
          })
        }
      >
        Autoriser la reprise
      </Button>
    );
  }

  if (kind === 'admins' && canAct(role, 'membership')) {
    actions.push(
      <Button
        key="membership"
        onClick={() =>
          setDialog({
            type: 'membership',
            title: 'Modifier les droits',
            subtitle: 'Le changement prend effet immédiatement et révoque le mode Live.',
            fields: [
              { key: 'admin_role', label: 'Rôle', options: ROLE_OPTIONS },
              {
                key: 'is_active',
                label: 'Accès',
                options: [
                  { value: 'true', label: 'Actif' },
                  { value: 'false', label: 'Désactivé' },
                ],
              },
            ],
            initial: {
              admin_role: row.admin_role,
              is_active: String(row.is_active),
            },
          })
        }
      >
        Modifier le rôle
      </Button>
    );
  }

  const breadcrumbLabel = {
    clients: 'Clients',
    pros: 'Professionnels',
    kyc: 'Validations KYC',
    orders: 'Commandes',
    disputes: 'Litiges',
    recharges: 'Recharges',
    reviews: 'Avis',
    admins: 'Administrateurs',
  }[kind];

  const sla =
    kind === 'disputes'
      ? slaInfo(row.created_at, 4 * 3600)
      : kind === 'kyc'
        ? slaInfo(row.updated_at, 24 * 3600)
        : kind === 'recharges'
          ? slaInfo(row.created_at, 15 * 60)
          : null;

  return (
    <>
      <PageHead
        breadcrumb={
          <>
            <Link to={`/${kind}`}>{breadcrumbLabel}</Link>
            <span>/</span>
            <span>Dossier</span>
          </>
        }
        title={title}
        subtitle={
          <span className="inline" style={{ gap: 8, flexWrap: 'wrap' }}>
            <span className="mono">{id}</span>
            {sla ? (
              <span className={`sla ${sla.state}`.trim()}>
                <span className="dot" aria-hidden="true" />
                {sla.state === 'breach' ? 'Délai dépassé' : `Délai ${sla.label}`}
              </span>
            ) : null}
          </span>
        }
        meta={
          ['orders', 'disputes', 'recharges'].includes(kind) ? (
            <StatusBadge value={row.status} />
          ) : null
        }
        actions={
          <Button variant="ghost" icon={ArrowLeft} onClick={() => window.history.back()}>
            Retour
          </Button>
        }
      />

      <ErrorBanner message={remote.error} onRetry={remote.reload} />
      <ErrorBanner message={documentError} />

      {actions.length ? (
        <div className="dossier-actions">{actions}</div>
      ) : null}

      {kind === 'clients' ? (
        <div className="grid grid-side">
          <Card title="Compte client" icon={UserRound}>
            <KeyValue
              rows={[
                { label: 'Nom', value: masked ? maskName(row.full_name) : row.full_name },
                { label: 'Téléphone', value: masked ? maskPhone(row.phone_number) : formatPhone(row.phone_number) },
                { label: 'Créé le', value: date(row.created_at) },
                { label: 'Statut', value: <StatusBadge value={row.is_suspended ? 'suspended' : 'active'} /> },
                row.is_suspended ? { label: 'Motif de suspension', value: row.suspension_reason } : null,
                { label: 'Identifiant', value: <span className="mono">{row.id}</span> },
              ]}
            />
          </Card>
          <div className="stack">
            <Card title="Commandes récentes" icon={FileText} flush>
              <OrderList orders={data.orders} role={role} />
            </Card>
            <Card title="Avis laissés" icon={Star}>
              <ReviewList reviews={data.reviews} role={role} />
            </Card>
            <AuditHistory rows={data.audit} masked={masked} />
          </div>
        </div>
      ) : null}

      {['pros', 'kyc'].includes(kind) ? (
        <>
        {/* Bandeau statut KYC */}
        <div className={`kyc-status-banner ${row.verification_status}`}>
          {row.verification_status === 'pending' && <AlertTriangle size={16} aria-hidden="true" />}
          {row.verification_status === 'approved' && <BadgeCheck size={16} aria-hidden="true" />}
          {row.verification_status === 'rejected' && <X size={16} aria-hidden="true" />}
          <span>{row.verification_status === 'pending' ? 'Dossier en attente de validation' : row.verification_status === 'approved' ? 'Dossier validé — ce professionnel peut recharger son wallet' : 'Dossier refusé — motif communiqué au professionnel'}</span>
        </div>
        <div className="grid grid-side">
          <div className="stack">
            <Card title="Identité et vérification" icon={ShieldCheck}>
              <KeyValue
                rows={[
                  { label: 'Nom', value: masked ? maskName(data.profile?.full_name) : data.profile?.full_name },
                  {
                    label: 'Téléphone',
                    value: masked ? maskPhone(data.profile?.phone_number) : formatPhone(data.profile?.phone_number),
                  },
                  { label: 'Inscription', value: date(data.profile?.created_at) },
                  { label: 'Statut KYC', value: <StatusBadge value={row.verification_status} /> },
                  { label: 'Type de pièce', value: labels[row.document_type] ?? row.document_type ?? 'Non renseigné' },
                  { label: 'Motif de la dernière décision', value: row.verification_reason },
                  { label: 'Compte', value: <StatusBadge value={data.profile?.is_suspended ? 'suspended' : 'active'} /> },
                ]}
              />
              {row.verification_status === 'rejected' && row.verification_reason ? (
                <div className="callout warn" style={{ marginTop: 12 }}>
                  <AlertTriangle size={14} aria-hidden="true" />
                  <span>Motif communiqué au professionnel : {row.verification_reason}</span>
                </div>
              ) : null}
            </Card>

            <Card
              title="Dossier KYC"
              icon={FileText}
              subtitle={row.verification_status === 'pending' ? `${data.documents?.length ?? 0}/3 pièces — validation possible uniquement lorsque les trois sont présentes.` : undefined}
            >
              {canRead(role, 'documents') ? (
                <KycChecklist
                  documents={data.documents ?? []}
                  canOpen={canRead(role, 'documents')}
                  onOpen={open}
                />
              ) : (
                <Empty
                  title="Documents non accessibles"
                  message="La consultation des pièces KYC est réservée aux rôles Support et Super administrateur."
                />
              )}
            </Card>

            <Card title="Disponibilité et scores" icon={Clock3}>
              <KeyValue
                rows={[
                  { label: 'Mode Live', value: <StatusBadge value={row.is_live ? 'live' : 'inactive'} /> },
                  { label: 'En prestation', value: row.is_in_service ? 'Oui' : 'Non' },
                  { label: 'Score système', value: <ScoreBadge value={row.system_score} /> },
                  { label: 'Devise active', value: row.active_currency === 'CDF' ? 'CDF' : 'À rapprocher' },
                  {
                    label: 'Dernière position',
                    value: row.heartbeat_at ? `${relativeTime(row.heartbeat_at)} · ${date(row.heartbeat_at)}` : 'Jamais',
                  },
                  {
                    label: 'Coordonnées',
                    value:
                      row.current_lat == null
                        ? 'Non partagées'
                        : `${maskCoord(row.current_lat)} / ${maskCoord(row.current_lng)}`,
                  },
                ]}
              />
            </Card>

            <Card title="Commandes récentes" icon={FileText} flush>
              <OrderList orders={data.orders} role={role} />
            </Card>

            <Card title="Avis reçus" icon={Star}>
              <ReviewList reviews={data.reviews} role={role} />
            </Card>
          </div>

          <div className="stack">
            {finance ? (
              <Card title="Wallet" icon={Wallet}>
                {data.wallets?.some((wallet) => wallet.currency === 'CDF') ? (
                  <div className="stack" style={{ gap: 10 }}>
                    {data.wallets.filter((wallet) => wallet.currency === 'CDF').map((wallet) => (
                      <div
                        key={wallet.currency}
                        className="inline between"
                        style={{
                          border: '1px solid var(--line)',
                          borderRadius: 10,
                          padding: '10px 12px',
                        }}
                      >
                        <span className="inline" style={{ gap: 8 }}>
                          <Badge tone="gold" dot={false}>
                            CDF
                          </Badge>
                          <span className="muted" style={{ fontSize: 12 }}>
                            {relativeTime(wallet.updated_at)}
                          </span>
                        </span>
                        <strong className="tnum" style={{ fontSize: 14 }}>
                          {money(wallet.balance, wallet.currency)}
                        </strong>
                      </div>
                    ))}
                  </div>
                ) : (
                  <Empty title="Wallet CDF indisponible" message="Aucun solde CDF n’est disponible pour ce professionnel." />
                )}
                {data.wallets?.some((wallet) => wallet.currency !== 'CDF') ? (
                  <p className="muted" style={{ fontSize: 12, marginTop: 10 }}>
                    Un solde antérieur est conservé et doit être rapproché manuellement.
                  </p>
                ) : null}
              </Card>
            ) : null}

            <Card title="Services et tarifs" icon={Banknote}>
              {data.services?.some((service) => service.currency === 'CDF') ? (
                <div className="stack" style={{ gap: 8 }}>
                  {data.services.filter((service) => service.currency === 'CDF').map((service) => (
                    <div key={service.id} className="inline between">
                      <span>
                        {labels[service.service_type] ?? service.service_type}
                        <span className="cell-sub">{service.is_active ? 'Actif' : 'Inactif'}</span>
                      </span>
                      <strong className="tnum">{money(service.base_price, service.currency)}</strong>
                    </div>
                  ))}
                </div>
              ) : (
                <p className="muted" style={{ fontSize: 12 }}>
                  Aucun tarif renseigné.
                </p>
              )}
              {data.services?.some((service) => service.currency !== 'CDF') ? (
                <p className="muted" style={{ fontSize: 12, marginTop: 10 }}>
                  Un ancien tarif est masqué jusqu’à son rapprochement.
                </p>
              ) : null}
            </Card>

            <Card title="Salon" icon={UserRound}>
              {data.salon ? (
                <KeyValue
                  rows={[
                    { label: 'Nom', value: data.salon.name },
                    { label: 'Adresse', value: data.salon.address },
                    { label: 'Coordonnées', value: `${maskCoord(data.salon.lat)} / ${maskCoord(data.salon.lng)}` },
                    { label: 'Horaires partagés', value: data.salon.share_opening ? 'Oui' : 'Non' },
                    { label: 'Actif', value: data.salon.is_active ? 'Oui' : 'Non' },
                  ]}
                />
              ) : (
                <p className="muted" style={{ fontSize: 12 }}>
                  Aucun salon déclaré. Le professionnel intervient à domicile.
                </p>
              )}
            </Card>

            <Card title="Garde-fous" icon={ShieldAlert}>
              <p className="muted" style={{ fontSize: 12, lineHeight: 1.6 }}>
                Chaque décision est revalidée côté serveur (rôle, AAL2, état courant). Les
                documents ne sont consultables que via une URL signée de 120 s et chaque
                accès est journalisé. Le dossier ne peut pas être modifié directement
                depuis l’interface.
              </p>
            </Card>
            <AuditHistory rows={data.audit} masked={masked} />
          </div>
        </div>
        </>
      ) : null}

      {kind === 'orders' ? (
        <div className="grid grid-side">
          <div className="stack">
            <Card title="Cycle de vie" icon={Clock3}>
              <Timeline events={data.events} currentStatus={row.status} />
            </Card>

            <Card
              title="Actions administratives"
              icon={ShieldAlert}
            >
              <div className="callout warn">
                <AlertTriangle size={14} aria-hidden="true" />
                <span>
                  Aucune action d’écriture n’est exposée sur une commande : annuler,
                  réassigner ou débloquer une course exige une RPC métier atomique qui
                  n’est pas encore déployée (plan §Phase 3.4). La console reste en
                  consultation pour préserver l’intégrité du dispatch.
                </span>
              </div>
              <div className="stack" style={{ marginTop: 12 }}>
                <KeyValue
                  rows={[
                    { label: 'Client', value: data.client ? <Link to={`/clients/${data.client.id}`}>{masked ? maskName(data.client.full_name) : data.client.full_name}</Link> : '—' },
                    { label: 'Professionnel', value: data.pro ? <Link to={`/pros/${data.pro.id}`}>{masked ? maskName(data.pro.full_name) : data.pro.full_name}</Link> : 'Non assigné' },
                    { label: 'Litige associé', value: data.dispute ? <Link to={`/disputes/${data.dispute.id}`}>Ouvrir le litige</Link> : 'Aucun' },
                    { label: 'Motif d’annulation', value: row.cancel_reason },
                  ]}
                />
              </div>
            </Card>
            <AuditHistory rows={data.audit} masked={masked} />
          </div>

          <div className="stack">
            <Card title="Montants" icon={Banknote}>
              <KeyValue
                rows={[
                  { label: 'Prix de base', value: money(row.base_price, row.currency) },
                  { label: 'Déplacement', value: money(row.travel_price, row.currency) },
                  { label: 'Majoration de nuit', value: money(row.night_surcharge, row.currency) },
                  { label: 'Total estimé', value: <strong>{money(row.estimated_price, row.currency)}</strong> },
                  { label: 'Commission eREA', value: `${money(row.commission_amount, row.currency)} (${(Number(row.commission_rate) * 100).toFixed(0)} %)` },
                  { label: 'Pénalité', value: money(row.penalty_amount, row.currency) },
                  { label: 'Distance', value: `${row.distance_km} km` },
                ]}
              />
            </Card>

            <Card title="Adresse de prestation" icon={FileText}>
              {data.location ? (
                <>
                  <KeyValue
                    rows={[
                      { label: 'Adresse', value: data.location.address },
                      { label: 'Repère', value: data.location.landmark },
                      {
                        label: 'Coordonnées',
                        value: `${maskCoord(data.location.origin_lat)} / ${maskCoord(data.location.origin_lng)}`,
                      },
                    ]}
                  />
                  <div className="callout" style={{ marginTop: 10 }}>
                    <ShieldAlert size={14} aria-hidden="true" />
                    <span>
                      Les coordonnées précises restent floutées pour tous les rôles ; seul
                      l’arrondi est affiché dans la console.
                    </span>
                  </div>
                </>
              ) : (
                <p className="muted" style={{ fontSize: 12 }}>
                  Aucune adresse enregistrée pour cette commande.
                </p>
              )}
            </Card>

            <Card title="Horodatage" icon={Clock3}>
              <KeyValue
                rows={[
                  { label: 'Créée', value: date(row.created_at) },
                  { label: 'Acceptée', value: row.accepted_at ? date(row.accepted_at) : '—' },
                  { label: 'Terminée', value: row.completed_at ? date(row.completed_at) : '—' },
                  { label: 'Annulée', value: row.cancelled_at ? date(row.cancelled_at) : '—' },
                  { label: 'Recherche expire', value: date(row.search_expires_at) },
                ]}
              />
            </Card>
          </div>
        </div>
      ) : null}

      {kind === 'disputes' ? (
        <div className="grid grid-side">
          <div className="stack">
            <Card title="Dossier de litige" icon={MessageSquare}>
              <KeyValue
                rows={[
                  { label: 'Motif', value: row.reason },
                  { label: 'Statut', value: <StatusBadge value={row.status} /> },
                  { label: 'Ouvert le', value: date(row.created_at) },
                  { label: 'Assigné à', value: row.assigned_to ? <span className="mono">{String(row.assigned_to).slice(0, 8)}…</span> : 'Non assigné' },
                  { label: 'Commande', value: data.order ? <Link to={`/orders/${data.order.id}`}>{String(data.order.id).slice(0, 8)}…</Link> : '—' },
                  { label: 'Client', value: data.client ? <Link to={`/clients/${data.client.id}`}>{masked ? maskName(data.client.full_name) : data.client.full_name}</Link> : '—' },
                  { label: 'Professionnel', value: data.pro ? <Link to={`/pros/${data.pro.id}`}>{masked ? maskName(data.pro.full_name) : data.pro.full_name}</Link> : '—' },
                  { label: 'Auteur', value: data.author ? (masked ? maskName(data.author.full_name) : data.author.full_name) : '—' },
                  { label: 'Résolution', value: row.resolution },
                ]}
              />
              <div className="divider" />
              <p className="muted" style={{ fontSize: 12, whiteSpace: 'pre-wrap' }}>
                {row.description}
              </p>
            </Card>

            <Card title="Discussion et notes internes" icon={MessageSquare}>
              {data.messages?.length ? (
                <div className="stack">
                  {data.messages.map((message) => (
                    <article key={message.id} className={`note ${message.is_internal ? 'internal' : ''}`.trim()}>
                      <div className="note-head">
                        <span>
                          {message.is_internal ? 'Note interne' : 'Message'} ·{' '}
                          {date(message.created_at)}
                        </span>
                        <span className="mono">
                          {message.author_name
                            ? masked
                              ? maskName(message.author_name)
                              : message.author_name
                            : 'Opérateur'}
                        </span>
                      </div>
                      <p>{message.body}</p>
                    </article>
                  ))}
                </div>
              ) : (
                <Empty title="Aucun message" message="Le fil de discussion est vide." />
              )}
            </Card>
          </div>

          <div className="stack">
            <Card title="Pièces jointes" icon={FileText}>
              {row.attachments?.length ? (
                <div className="stack" style={{ gap: 8 }}>
                  {row.attachments.map((_, index) => (
                    <Button
                      key={index}
                      variant="secondary"
                      icon={ImageIcon}
                      onClick={() =>
                        open(
                          { dispute_id: id, attachment_index: index },
                          `Pièce jointe ${index + 1}`
                        )
                      }
                    >
                      Pièce jointe {index + 1} · consulter
                    </Button>
                  ))}
                </div>
              ) : (
                <p className="muted" style={{ fontSize: 12 }}>
                  Aucune pièce jointe.
                </p>
              )}
            </Card>

            <Card title="Commande liée" icon={FileText}>
              {data.order ? (
                <KeyValue
                  rows={[
                    { label: 'Référence', value: <Link to={`/orders/${data.order.id}`} className="mono">{String(data.order.id).slice(0, 12)}…</Link> },
                    { label: 'Service', value: labels[data.order.service_type] ?? data.order.service_type },
                    { label: 'Montant', value: money(data.order.estimated_price, data.order.currency) },
                    { label: 'Statut', value: <StatusBadge value={data.order.status} /> },
                  ]}
                />
              ) : (
                <p className="muted" style={{ fontSize: 12 }}>
                  Commande introuvable.
                </p>
              )}
            </Card>

            <Card title="Garde-fous" icon={ShieldAlert}>
              <p className="muted" style={{ fontSize: 12, lineHeight: 1.6 }}>
                La clôture exige une justification et notifie les deux parties. Les notes
                internes ne sont jamais visibles par les utilisateurs. Chaque action est
                revalidée côté serveur et journalisée.
              </p>
            </Card>
            <AuditHistory rows={data.audit} masked={masked} />
          </div>
        </div>
      ) : null}

      {kind === 'recharges' ? (
        <div className="grid grid-side">
          <div className="stack">
            <Card title="Recharge Mobile Money" icon={Wallet}>
              <KeyValue
                rows={[
                  { label: 'Statut', value: <StatusBadge value={row.status} /> },
                  { label: 'Référence eREA', value: <span className="mono">{row.reference}</span> },
                  { label: 'Référence Flexpaie', value: row.flexpaie_reference ? <span className="mono">{row.flexpaie_reference}</span> : 'Non reçue' },
                  { label: 'Montant', value: money(row.amount, row.currency) },
                  { label: 'Opérateur', value: labels[row.operator] ?? row.operator },
                  { label: 'Numéro payeur', value: masked ? maskPhone(row.phone) : formatPhone(row.phone) },
                  { label: 'Professionnel', value: data.pro ? <Link to={`/pros/${data.pro.id}`}>{masked ? maskName(data.pro.full_name) : data.pro.full_name}</Link> : '—' },
                  { label: 'Créée', value: date(row.created_at) },
                  { label: 'Dernière mise à jour', value: date(row.updated_at) },
                  { label: 'Message', value: row.currency === 'CDF' ? sanitizeCurrencyHistory(row.message) : 'Opération antérieure à rapprocher manuellement.' },
                ]}
              />
            </Card>

            {row.currency !== 'CDF' ? (
              <div className="callout warn">
                <ShieldAlert size={14} aria-hidden="true" />
                <span>Cette opération antérieure reste conservée. Vérifiez-la manuellement auprès du support avant toute action.</span>
              </div>
            ) : null}

            <Card title="Événements de paiement" icon={RefreshCw}>
              {data.events?.length ? (
                <div className="stack" style={{ gap: 10 }}>
                  {data.events.map((event) => (
                    <div key={event.id} className="note">
                      <div className="note-head">
                        <span className="mono">{sanitizeCurrencyHistory(event.event_key)}</span>
                        <span>{date(event.created_at)}</span>
                      </div>
                      <pre
                        className="mono"
                        style={{
                          margin: '6px 0 0',
                          padding: 8,
                          borderRadius: 8,
                          background: 'rgba(0,0,0,0.3)',
                          maxHeight: 140,
                          overflow: 'auto',
                          fontSize: 12,
                          color: 'var(--text-2)',
                        }}
                      >
                        {JSON.stringify(sanitizeCurrencyHistory(event.payload), null, 2)}
                      </pre>
                    </div>
                  ))}
                </div>
              ) : (
                <Empty title="Aucun événement" message="Aucun webhook Flexpaie n’a été reçu pour cette recharge." />
              )}
            </Card>
          </div>

          <div className="stack">
            <Card title="Règle de crédit" icon={ShieldCheck}>
              <div className="callout">
                <BadgeCheck size={14} aria-hidden="true" />
                <span>
                  Le wallet est crédité uniquement après confirmation du prestataire
                  Flexpaie. Un paiement « à vérifier » ne doit jamais être crédité
                  manuellement avant une nouvelle vérification.
                </span>
              </div>
              <p className="muted" style={{ fontSize: 12, marginTop: 10, lineHeight: 1.6 }}>
                La vérification réinterroge Flexpaie et met à jour le statut. Toute
                correction manuelle passe par l’ajustement de wallet, avec référence
                de dossier et clé d’idempotence.
              </p>
            </Card>
            <Card title="Traçabilité" icon={FileText}>
              <KeyValue
                rows={[
                  { label: 'Identifiant', value: <span className="mono">{row.id}</span> },
                  { label: 'Initiée', value: row.initiated_at ? date(row.initiated_at) : 'Jamais' },
                  { label: 'Opérateur', value: labels[row.operator] ?? row.operator },
                  { label: 'Devise', value: row.currency === 'CDF' ? 'CDF' : 'À rapprocher' },
                ]}
              />
            </Card>
          </div>
        </div>
      ) : null}

      {kind === 'reviews' ? (
        <div className="grid grid-side">
          <div className="stack">
            <Card title="Avis" icon={Star}>
              <div className="inline between" style={{ marginBottom: 10 }}>
                <Stars rating={row.rating} />
                <StatusBadge value={row.status} />
              </div>
              <p style={{ fontSize: 14, lineHeight: 1.7, color: 'var(--text-2)', whiteSpace: 'pre-wrap' }}>
                {row.comment || 'Sans commentaire.'}
              </p>
              <div className="divider" />
              <KeyValue
                rows={[
                  { label: 'Créé le', value: date(row.created_at) },
                  { label: 'Commande', value: data.order ? <Link to={`/orders/${data.order.id}`} className="mono">{String(data.order.id).slice(0, 12)}…</Link> : '—' },
                  { label: 'Client', value: data.client ? <Link to={`/clients/${data.client.id}`}>{masked ? maskName(data.client.full_name) : data.client.full_name}</Link> : '—' },
                  { label: 'Professionnel', value: data.pro ? <Link to={`/pros/${data.pro.id}`}>{masked ? maskName(data.pro.full_name) : data.pro.full_name}</Link> : '—' },
                ]}
              />
            </Card>
          </div>
          <div className="stack">
            <Card title="Modération" icon={ShieldAlert}>
              <p className="muted" style={{ fontSize: 12, lineHeight: 1.6 }}>
                Masquer un avis le retire immédiatement du profil public. Cette action est
                journalisée et le professionnel peut la contester auprès du support.
              </p>
            </Card>
            {data.order ? (
              <Card title="Commande liée" icon={FileText}>
                <KeyValue
                  rows={[
                    { label: 'Statut', value: <StatusBadge value={data.order.status} /> },
                    { label: 'Montant', value: money(data.order.estimated_price, data.order.currency) },
                    { label: 'Service', value: labels[data.order.service_type] ?? data.order.service_type },
                  ]}
                />
              </Card>
            ) : null}
          </div>
        </div>
      ) : null}

      {kind === 'admins' ? (
        <div className="grid grid-side">
          <div className="stack">
            <Card title="Opérateur" icon={UserRound}>
              <KeyValue
                rows={[
                  { label: 'Nom', value: masked ? maskName(data.profile?.full_name) : data.profile?.full_name },
                  { label: 'Téléphone', value: masked ? maskPhone(data.profile?.phone_number) : formatPhone(data.profile?.phone_number) },
                  { label: 'Rôle de compte', value: labels[data.profile?.role] ?? data.profile?.role },
                  { label: 'Compte créé', value: date(data.profile?.created_at) },
                  { label: 'Identifiant', value: <span className="mono">{row.user_id}</span> },
                ]}
              />
            </Card>
            <Card title="Droits administrateur" icon={ShieldCheck}>
              <KeyValue
                rows={[
                  { label: 'Rôle admin', value: <Badge tone="gold" dot={false}>{labels[row.admin_role] ?? row.admin_role}</Badge> },
                  { label: 'Actif', value: <StatusBadge value={row.is_active ? 'active' : 'inactive'} /> },
                  { label: 'Adhésion créée', value: date(row.created_at) },
                ]}
              />
              <div className="callout" style={{ marginTop: 12 }}>
                <ShieldAlert size={14} aria-hidden="true" />
                <span>
                  Un super administrateur ne peut pas modifier son propre rôle. La
                  désactivation révoque immédiatement les accès et le mode Live.
                </span>
              </div>
            </Card>
          </div>
          <div className="stack">
            <Card title="Périmètre du rôle" icon={FileText}>
              <RoleScope role={row.admin_role} />
            </Card>
            <AuditHistory rows={data.audit} masked={masked} />
          </div>
        </div>
      ) : null}

      {viewer ? <DocumentViewer viewer={viewer} onClose={() => setViewer(null)} /> : null}

      {dialog ? (
        <ActionDialog
          title={dialog.title}
          subtitle={dialog.subtitle}
          warning={dialog.warning}
          danger={dialog.danger}
          fields={dialog.fields}
          initial={dialog.initial}
          reasonRequired={dialog.reasonRequired !== false}
          reasonLabel={dialog.reasonLabel}
          reasonHint={dialog.reasonHint}
          submitLabel={dialog.submitLabel}
          onClose={() => setDialog(null)}
          onDone={() => setDialog(null)}
          onSubmit={async (values, reason) => {
            if (dialog.type === 'approve_kyc') {
              await action('approve_kyc', id, {}, reason || null);
              await remote.reload();
              return;
            }
            if (dialog.type === 'reject_kyc') {
              await action('reject_kyc', id, {}, `${values.motif}. ${reason}`.trim());
              await remote.reload();
              return;
            }
            if (dialog.type === 'suspend' || dialog.type === 'reactivate') {
              await action(dialog.type, id, {}, reason);
              await remote.reload();
              return;
            }
            if (dialog.type === 'adjust_wallet') {
              const amount = Number(values.amount);
              if (!amount) throw Error('Le montant doit être différent de zéro.');
              if (!String(values.reference ?? '').trim()) {
                throw Error('La référence du dossier est obligatoire pour un ajustement manuel.');
              }
              await action(
                'adjust_wallet',
                id,
                {
                  amount,
                  currency: values.currency,
                  idempotency_key: values.idempotency_key ?? crypto.randomUUID(),
                },
                `${reason} · Référence dossier : ${String(values.reference).trim()}`
              );
              await remote.reload();
              return;
            }
            if (dialog.type === 'note') {
              await rpc('add_dispute_message', {
                p_dispute: id,
                p_body: reason,
                p_internal: true,
              });
              await remote.reload();
              return;
            }
            if (dialog.type === 'resolve_dispute') {
              await action('resolve_dispute', id, { decision: values.decision }, reason);
              await remote.reload();
              return;
            }
            if (dialog.type === 'moderate_review') {
              await action('moderate_review', id, { status: values.status }, reason);
              await remote.reload();
              return;
            }
            if (dialog.type === 'authorize_recharge_retry') {
              await rpc('authorize_recharge_retry', {
                p_id: id,
                p_confirmation: values.confirmation,
                p_reason: reason,
              });
              await remote.reload();
              return;
            }
            if (dialog.type === 'membership') {
              await action(
                'membership',
                row.user_id,
                { admin_role: values.admin_role, is_active: values.is_active === 'true' },
                reason
              );
              await remote.reload();
              return;
            }
            throw Error('Action inconnue.');
          }}
        />
      ) : null}
    </>
  );
}

function AuditHistory({ rows, masked }) {
  if (!rows?.length) return null;
  return (
    <Card title="Historique des actions" icon={History}>
      <div className="stack" style={{ gap: 10 }}>
        {rows.map((entry) => (
          <div key={entry.id} className="note">
            <div className="note-head">
              <span>
                {actionLabels[entry.action] ?? entry.action} · {date(entry.created_at)}
              </span>
              <span>
                {entry.actor_name
                  ? masked
                    ? maskName(entry.actor_name)
                    : entry.actor_name
                  : 'Système'}
              </span>
            </div>
            <p>{entry.justification || 'Sans justification.'}</p>
          </div>
        ))}
      </div>
    </Card>
  );
}

function RoleScope({ role }) {
  const scopes = {
    super_admin: [
      'Configuration de la plateforme',
      'Gestion des opérateurs et des rôles',
      'Supervision des dossiers et de la finance',
    ],
    support: [
      'Comptes clients et professionnels',
      'Dossiers KYC et litiges',
      'Aucun accès aux wallets ni aux paramètres',
    ],
    finance: [
      'Wallets, recharges et rapprochements',
      'Ajustements manuels avec justification',
      'Aucun accès aux pièces KYC ni à la modération',
    ],
    read_only: [
      'Consultation des dossiers autorisés',
      'Données personnelles masquées',
      'Aucune action d’écriture',
    ],
  };
  return (
    <ul className="stack" style={{ listStyle: 'none', padding: 0, margin: 0, gap: 8 }}>
      {(scopes[role] ?? []).map((item) => (
        <li key={item} className="inline" style={{ gap: 8, fontSize: 12, color: 'var(--text-2)' }}>
          <Check size={13} style={{ color: 'var(--gold)' }} aria-hidden="true" />
          {item}
        </li>
      ))}
    </ul>
  );
}
