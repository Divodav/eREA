import React, { useCallback, useMemo, useRef, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import {
  ArrowRight,
  Download,
  FilterX,
  RefreshCw,
  Search,
  ShieldAlert,
  UserPlus,
} from 'lucide-react';
import { db, fetchAll, edge } from '../backend.js';
import { actionLabels } from '../backend.js';
import { canAct, canRead, masksPii } from '../capabilities.js';
import { useAuth } from '../auth.jsx';
import { catalog } from '../catalog.js';
import { csv } from '../backend.js';
import { maskName, maskPhone, money } from '../format.js';
import { useRemote } from '../components/useRemote.js';
import {
  Badge,
  Button,
  Card,
  Empty,
  ErrorBanner,
  Field,
  Modal,
  PageHead,
  Pagination,
  Select,
  StatusBadge,
  cell,
  useToast,
} from '../components/ui.jsx';

const PAGE_SIZE = 25;
const EMPTY_FILTERS = {
  search: '',
  status: '',
  from: '',
  until: '',
  operator: '',
  transaction: '',
  verification: '',
  role: '',
  rating: '',
  suspended: '',
  live: '',
  action: '',
};

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const cleanTerm = (term) => term.replace(/[,()%_]/g, ' ').trim();

function initialFilters(params) {
  return Object.fromEntries(
    Object.entries(EMPTY_FILTERS).map(([key, fallback]) => [key, params.get(key) ?? fallback])
  );
}

export function DataPage({ kind }) {
  const config = catalog[kind];
  const navigate = useNavigate();
  const { role } = useAuth();
  const { push } = useToast();
  const [params, setParams] = useSearchParams();
  const [filters, setFilters] = useState(() => initialFilters(params));
  const [page, setPage] = useState(0);
  const [exporting, setExporting] = useState(false);
  const [invite, setInvite] = useState(null);
  const masked = masksPii(role);

  const update = useCallback(
    (key, value) => {
      setFilters((current) => {
        const next = { ...current, [key]: value };
        const nextParams = new URLSearchParams();
        Object.entries(next).forEach(([filterKey, filterValue]) => {
          if (filterValue) nextParams.set(filterKey, filterValue);
        });
        setParams(nextParams, { replace: true });
        return next;
      });
      setPage(0);
    },
    [setParams]
  );

  const reset = () => {
    setFilters(EMPTY_FILTERS);
    setParams(new URLSearchParams(), { replace: true });
    setPage(0);
  };

  const applyFilters = useCallback(
    async (query) => {
      let q = query;
      for (const [key, value] of Object.entries(config.equals ?? {})) {
        q = q.eq(key, value);
      }
      if (config.negative) q = q.lt('balance', 0);
      if (filters.status && config.status) q = q.eq('status', filters.status);
      if (filters.verification) q = q.eq('verification_status', filters.verification);
      // Keep historical rows visible for reconciliation. Legacy amounts are
      // masked as “À rapprocher” by the shared CDF formatter.
      if (filters.operator) q = q.eq('operator', filters.operator);
      if (filters.transaction) q = q.eq('transaction_type', filters.transaction);
      if (filters.role) q = q.eq('admin_role', filters.role);
      if (filters.rating) q = q.eq('rating', Number(filters.rating));
      if (filters.suspended) q = q.eq('is_suspended', filters.suspended === 'true');
      if (filters.live) q = q.eq('is_live', filters.live === 'true');
      if (filters.action) q = q.ilike('action', `%${filters.action}%`);

      const dateField = config.orderBy === 'updated_at' ? 'updated_at' : 'created_at';
      if (filters.from) q = q.gte(dateField, `${filters.from}T00:00:00+01:00`);
      if (filters.until) q = q.lte(dateField, `${filters.until}T23:59:59.999+01:00`);

      const raw = filters.search.trim();
      const term = cleanTerm(raw);
      if (term) {
        const isUuid = UUID.test(term);

        if (config.searchMode === 'uuid') {
          return isUuid ? { query: q.eq('id', term) } : { empty: true };
        }

        if (config.searchMode === 'profiles') {
          const looksLikeReference = /[0-9]/.test(term) && term.length >= 8;
          if (config.searchFields?.length && looksLikeReference) {
            const ors = config.searchFields.map((field) => `${field}.ilike.%${term}%`);
            if (isUuid) ors.push(`id.eq.${term}`);
            return { query: q.or(ors.join(',')) };
          }
          const { data, error } = await db
            .from('profiles')
            .select('id')
            .or(`full_name.ilike.%${term}%,phone_number.ilike.%${term}%`)
            .limit(200);
          if (error) throw error;
          let ids = (data ?? []).map((row) => row.id);
          if (isUuid) ids = [...new Set([...ids, term])];
          if (!ids.length) return { empty: true };
          return { query: q.in(config.nameField ?? 'id', ids) };
        }

        if (config.searchFields?.length) {
          const ors = config.searchFields.map((field) => `${field}.ilike.%${term}%`);
          if (isUuid) ors.push(`id.eq.${term}`);
          return { query: q.or(ors.join(',')) };
        }
        return { empty: true };
      }
      return { query: q };
    },
    [config, filters]
  );

  const enrich = useCallback(
    async (rows) => {
      if (!config.names || !rows.length) return rows;
      const ids = [...new Set(rows.map((row) => row[config.nameField ?? 'id']).filter(Boolean))];
      if (!ids.length) return rows;
      const { data, error } = await db.from('profiles').select('id,full_name').in('id', ids);
      if (error) throw error;
      const names = new Map((data ?? []).map((row) => [row.id, row.full_name]));
      return rows.map((row) => ({
        ...row,
        full_name: names.get(row[config.nameField ?? 'id']) ?? 'Compte',
      }));
    },
    [config]
  );

  const remote = useRemote(
    async () => {
      const prepared = await applyFilters(
        db.from(config.table).select(config.select, { count: 'exact' })
      );
      if (!prepared || prepared.empty) return { rows: [], count: 0 };
      const { data, error, count } = await prepared.query
        .order(config.orderBy, { ascending: config.orderAsc ?? false })
        .range(page * PAGE_SIZE, page * PAGE_SIZE + PAGE_SIZE - 1);
      if (error) throw error;
      return { rows: await enrich(data ?? []), count: count ?? 0 };
    },
    [kind, page, filters],
    { pollMs: 0 }
  );

  const rows = remote.data?.rows ?? [];
  const total = remote.data?.count ?? 0;

  async function runExport() {
    setExporting(true);
    try {
      const all = await fetchAll(async (from, to) => {
        const prepared = await applyFilters(db.from(config.table).select(config.select));
        if (!prepared || prepared.empty) return { data: [], error: null };
        return prepared.query
          .order(config.orderBy, { ascending: config.orderAsc ?? false })
          .range(from, to);
      });
      const enriched = await enrich(all);
      const idKey = config.idField ?? 'id';
      const columns = config.columns.map((column) => ({
        key: column.key,
        label: column.label,
      }));
      if (config.detail && !columns.some((column) => column.key === idKey)) {
        columns.push({ key: idKey, label: 'Identifiant' });
      }
      const exportRows = enriched.map((row) => {
        const output = { ...row };
        config.columns.forEach((column) => {
          if (column.format === 'money') {
            output[column.key] = money(row[column.key], row.currency);
          }
          if (column.key === 'currency' || column.key === 'active_currency') {
            output[column.key] = row[column.key] === 'CDF' ? 'CDF' : 'À rapprocher';
          }
          if (!column.mask) return;
          if (column.mask === 'name') output[column.key] = masked ? maskName(row[column.key]) : row[column.key];
          if (column.mask === 'phone') output[column.key] = masked ? maskPhone(row[column.key]) : row[column.key];
        });
        return output;
      });
      csv(exportRows, columns, `erea-${kind}-${new Date().toISOString().slice(0, 10)}.csv`);
      push({
        title: 'Export généré',
        message: `${exportRows.length} ligne(s) exportées avec les filtres actifs.`,
      });
    } catch (error) {
      push({ title: 'Export impossible', message: error.message, tone: 'bad' });
    } finally {
      setExporting(false);
    }
  }

  const hasFilters = useMemo(
    () => Object.values(filters).some((value) => value !== ''),
    [filters]
  );

  const filterCount = config.filters?.length ?? 0;

  return (
    <>
      <PageHead
        title={config.title}
        subtitle={config.subtitle}
        actions={
          <>
            <Button icon={RefreshCw} onClick={remote.reload} loading={remote.loading && Boolean(remote.data)}>
              Actualiser
            </Button>
            <Button
              icon={Download}
              onClick={runExport}
              loading={exporting}
              disabled={!rows.length}
              variant="secondary"
            >
              Exporter tout
            </Button>
            {kind === 'admins' && canAct(role, 'invite_admin') ? (
              <Button icon={UserPlus} variant="primary" onClick={() => setInvite({ open: true })}>
                Inviter un opérateur
              </Button>
            ) : null}
          </>
        }
      />

      {masksPii(role) ? (
        <div className="callout" style={{ marginBottom: 14 }}>
          <ShieldAlert size={14} aria-hidden="true" />
          <span>
            Rôle Lecture seule : les noms et téléphones sont masqués à l’écran et dans les
            exports. Les actions d’écriture ne sont pas proposées.
          </span>
        </div>
      ) : null}

      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      <Card flush>
        <div className="toolbar">
          {config.filters?.includes('search') ? (
            <div className="filter" style={{ flex: '2 1 260px' }}>
              <span>Recherche</span>
              <div style={{ position: 'relative' }}>
                <Search
                  size={14}
                  aria-hidden="true"
                  style={{ position: 'absolute', left: 10, top: 10, color: 'var(--text-3)' }}
                />
                <input
                  className="input"
                  style={{ paddingLeft: 30 }}
                  placeholder={
                    config.searchMode === 'uuid'
                      ? 'Référence UUID exacte'
                      : config.names
                        ? 'Nom, téléphone ou identifiant'
                        : 'Rechercher…'
                  }
                  value={filters.search}
                  onChange={(event) => update('search', event.target.value)}
                />
              </div>
            </div>
          ) : null}

          {config.status ? (
            <div className="filter">
              <span>Statut</span>
              <Select
                value={filters.status}
                onChange={(event) => update('status', event.target.value)}
                placeholder="Tous"
                options={config.status}
              />
            </div>
          ) : null}

          {config.filters?.includes('verification') ? (
            <div className="filter">
              <span>Vérification</span>
              <Select
                value={filters.verification}
                onChange={(event) => update('verification', event.target.value)}
                placeholder="Toutes"
                options={['draft', 'pending', 'approved', 'rejected']}
              />
            </div>
          ) : null}

          {config.filters?.includes('operator') ? (
            <div className="filter">
              <span>Opérateur</span>
              <Select
                value={filters.operator}
                onChange={(event) => update('operator', event.target.value)}
                placeholder="Tous"
                options={config.operators}
              />
            </div>
          ) : null}

          {config.filters?.includes('transaction') ? (
            <div className="filter">
              <span>Type</span>
              <Select
                value={filters.transaction}
                onChange={(event) => update('transaction', event.target.value)}
                placeholder="Tous"
                options={config.transactionTypes}
              />
            </div>
          ) : null}

          {config.filters?.includes('role') ? (
            <div className="filter">
              <span>Rôle</span>
              <Select
                value={filters.role}
                onChange={(event) => update('role', event.target.value)}
                placeholder="Tous"
                options={config.roles}
              />
            </div>
          ) : null}

          {config.filters?.includes('rating') ? (
            <div className="filter">
              <span>Note</span>
              <Select
                value={filters.rating}
                onChange={(event) => update('rating', event.target.value)}
                placeholder="Toutes"
                options={[
                  { value: '1', label: '1 étoile' },
                  { value: '2', label: '2 étoiles' },
                  { value: '3', label: '3 étoiles' },
                  { value: '4', label: '4 étoiles' },
                  { value: '5', label: '5 étoiles' },
                ]}
              />
            </div>
          ) : null}

          {config.filters?.includes('suspended') ? (
            <div className="filter">
              <span>Compte</span>
              <Select
                value={filters.suspended}
                onChange={(event) => update('suspended', event.target.value)}
                placeholder="Tous"
                options={[
                  { value: 'false', label: 'Actifs' },
                  { value: 'true', label: 'Suspendus' },
                ]}
              />
            </div>
          ) : null}

          {config.filters?.includes('live') ? (
            <div className="filter">
              <span>Disponibilité</span>
              <Select
                value={filters.live}
                onChange={(event) => update('live', event.target.value)}
                placeholder="Toutes"
                options={[
                  { value: 'true', label: 'En ligne' },
                  { value: 'false', label: 'Hors ligne' },
                ]}
              />
            </div>
          ) : null}

          {config.filters?.includes('date') ? (
            <>
              <div className="filter" style={{ maxWidth: 160 }}>
                <span>Du</span>
                <input
                  className="input"
                  type="date"
                  value={filters.from}
                  onChange={(event) => update('from', event.target.value)}
                />
              </div>
              <div className="filter" style={{ maxWidth: 160 }}>
                <span>Au</span>
                <input
                  className="input"
                  type="date"
                  min={filters.from || undefined}
                  value={filters.until}
                  onChange={(event) => update('until', event.target.value)}
                />
              </div>
            </>
          ) : null}

          <span className="spacer" />
          {hasFilters ? (
            <Button icon={FilterX} variant="ghost" onClick={reset}>
              Réinitialiser
            </Button>
          ) : null}
        </div>

        {remote.loading && !remote.data ? (
          <div style={{ padding: 18 }}>
            {Array.from({ length: 6 }).map((_, index) => (
              <div key={index} className="skeleton skeleton-line" style={{ height: 14, marginBottom: 14 }} />
            ))}
          </div>
        ) : rows.length === 0 ? (
          <Empty
            title="Aucun dossier"
            message={
              hasFilters
                ? 'Aucun résultat pour ces filtres. Élargissez la période ou la recherche.'
                : 'Cette liste est vide pour le moment.'
            }
            action={
              hasFilters ? (
                <Button variant="secondary" onClick={reset}>
                  Réinitialiser les filtres
                </Button>
              ) : null
            }
          />
        ) : (
          <div className="table-wrap">
            <table className="data">
              <thead>
                <tr>
                  {config.columns.map((column) => (
                    <th key={column.key}>{column.label}</th>
                  ))}
                  {config.detail ? <th style={{ width: 40 }} /> : null}
                </tr>
              </thead>
              <tbody>
                {rows.map((row) => {
                  const key = row.id ?? row.user_id ?? row.pro_id;
                  return (
                    <tr
                      key={key}
                      className={config.detail ? 'clickable' : ''}
                      onClick={() => config.detail && navigate(`/${config.detail}/${key}`)}
                    >
                      {config.columns.map((column, index) => (
                        <td key={column.key}>
                          {index === 0 && config.detail ? (
                            <Link
                              to={`/${config.detail}/${key}`}
                              className="row-link"
                              onClick={(event) => event.stopPropagation()}
                            >
                              {cell(row[column.key], column, row, role)}
                            </Link>
                          ) : (
                            cell(row[column.key], column, row, role)
                          )}
                        </td>
                      ))}
                      {config.detail ? (
                        <td style={{ textAlign: 'right' }}>
                          <ArrowRight size={14} aria-hidden="true" style={{ color: 'var(--text-4)' }} />
                        </td>
                      ) : null}
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}

        <Pagination page={page} pageSize={PAGE_SIZE} total={total} onPage={setPage} />
      </Card>

      <p className="muted" style={{ marginTop: 10, fontSize: 11 }}>
        {filterCount > 1
          ? 'Filtres combinables · la pagination et l’export s’appliquent au résultat filtré complet.'
          : 'La pagination et l’export s’appliquent au résultat filtré complet, pas seulement à la page affichée.'}
      </p>

      {invite ? <InviteDialog onClose={() => setInvite(null)} /> : null}
    </>
  );
}

function InviteDialog({ onClose }) {
  const { push } = useToast();
  const [email, setEmail] = useState('');
  const [adminRole, setAdminRole] = useState('support');
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [result, setResult] = useState(null);
  const formRef = useRef(null);

  async function submit(event) {
    event.preventDefault();
    if (!formRef.current?.reportValidity()) return;
    setBusy(true);
    setError('');
    try {
      const payload = await edge('admin-invite', {
        email: email.trim().toLowerCase(),
        admin_role: adminRole,
        reason: reason.trim(),
      });
      setResult(payload);
      push({
        title: 'Invitation traitée',
        message: `${email} · rôle ${adminRole}.`,
      });
    } catch (exception) {
      setError(exception.message);
    } finally {
      setBusy(false);
    }
  }

  if (result) {
    return (
      <Modal
        title="Invitation enregistrée"
        subtitle="Le compte doit encore être confirmé par l’opérateur invité."
        onClose={onClose}
        footer={
          <Button variant="primary" onClick={onClose}>
            Fermer
          </Button>
        }
      >
        <div className="callout">
          <ShieldAlert size={14} aria-hidden="true" />
          <span>
            Vérifiez dans la liste des administrateurs que le rôle apparaît bien. Si un
            email n’a pas été reçu, ne renvoyez pas l’invitation à l’aveugle : une
            interruption du parcours peut laisser un compte sans adhésion, à rattacher
            depuis la fiche de l’opérateur.
          </span>
        </div>
        <p className="muted" style={{ fontSize: 12 }}>
          Rôle attribué : <strong>{adminRole}</strong>. Justification enregistrée dans le
          journal d’audit.
        </p>
      </Modal>
    );
  }

  return (
    <Modal
      title="Inviter un administrateur"
      subtitle="Une invitation nominative, un rôle unique et une justification obligatoire."
      onClose={onClose}
      footer={
        <>
          <Button variant="ghost" onClick={onClose} disabled={busy}>
            Annuler
          </Button>
          <Button
            variant="primary"
            onClick={submit}
            loading={busy}
            disabled={!email || reason.trim().length < 3}
          >
            Envoyer l’invitation
          </Button>
        </>
      }
    >
      <ErrorBanner message={error} />
      <form ref={formRef} className="modal-form" onSubmit={submit}>
        <Field label="Email professionnel" hint="Le compte doit être nominatif, jamais partagé.">
          <input
            className="input"
            type="email"
            required
            autoFocus
            value={email}
            onChange={(event) => setEmail(event.target.value)}
            placeholder="prenom.nom@erea-app.com"
          />
        </Field>
        <Field label="Rôle">
          <Select
            value={adminRole}
            onChange={(event) => setAdminRole(event.target.value)}
            options={[
              { value: 'support', label: 'Support — dossiers clients, KYC, litiges' },
              { value: 'finance', label: 'Finance — wallet et rapprochements' },
              { value: 'read_only', label: 'Lecture seule — consultation' },
              { value: 'super_admin', label: 'Super admin — configuration' },
            ]}
          />
        </Field>
        <Field label="Justification" hint="Visible dans le journal d’audit.">
          <textarea
            className="textarea"
            required
            minLength={3}
            value={reason}
            onChange={(event) => setReason(event.target.value)}
            placeholder="Ex. : renfort support pour la période de fin d’année."
          />
        </Field>
      </form>
    </Modal>
  );
}
