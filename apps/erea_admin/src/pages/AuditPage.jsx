import React, { useCallback, useMemo, useState } from 'react';
import { Download, Eye, History, RefreshCw, ShieldAlert } from 'lucide-react';
import { actionLabels, db, fetchAll, csv } from '../backend.js';
import { useAuth } from '../auth.jsx';
import { canRead } from '../capabilities.js';
import { date, relativeTime, sanitizeCurrencyHistory } from '../format.js';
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
  Pagination,
  Select,
  cell,
  useToast,
} from '../components/ui.jsx';

const PAGE_SIZE = 25;

const COLUMNS = [
  { key: 'created_at', label: 'Date', format: 'date' },
  { key: 'actor_id', label: 'Opérateur' },
  { key: 'action', label: 'Action', format: 'action' },
  { key: 'target_id', label: 'Cible' },
  { key: 'justification', label: 'Justification', format: 'truncate' },
];

export function Audit() {
  const { role } = useAuth();
  const { push } = useToast();
  const [action, setAction] = useState('');
  const [from, setFrom] = useState('');
  const [until, setUntil] = useState('');
  const [page, setPage] = useState(0);
  const [selected, setSelected] = useState(null);
  const [exporting, setExporting] = useState(false);

  const allowed = canRead(role, 'audit');

  const load = useCallback(
    async (rangeFrom, rangeTo, withCount = true) => {
      let query = db
        .from('admin_audit_log')
        .select('id,created_at,actor_id,action,target_id,justification,details', withCount ? { count: 'exact' } : {});
      if (action) query = query.eq('action', action);
      if (from) query = query.gte('created_at', `${from}T00:00:00+01:00`);
      if (until) query = query.lte('created_at', `${until}T23:59:59.999+01:00`);
      query = query.order('created_at', { ascending: false });
      if (rangeFrom !== undefined) query = query.range(rangeFrom, rangeTo);
      const { data, error, count } = await query;
      if (error) throw error;

      const ids = [...new Set((data ?? []).map((row) => row.actor_id).filter(Boolean))];
      let names = new Map();
      if (ids.length) {
        const { data: profiles, error: profileError } = await db
          .from('profiles')
          .select('id,full_name')
          .in('id', ids);
        if (profileError) throw profileError;
        names = new Map((profiles ?? []).map((row) => [row.id, row.full_name]));
      }
      return {
        rows: (data ?? []).map((row) => ({ ...row, actor_name: names.get(row.actor_id) ?? null })),
        count: count ?? 0,
      };
    },
    [action, from, until]
  );

  const remote = useRemote(
    async () => load(page * PAGE_SIZE, page * PAGE_SIZE + PAGE_SIZE - 1),
    [page, action, from, until],
    { pollMs: 0 }
  );

  const rows = remote.data?.rows ?? [];
  const total = remote.data?.count ?? 0;

  const grouped = useMemo(() => {
    const map = new Map();
    Object.entries(actionLabels).forEach(([key, label]) => map.set(key, label));
    return [...map.entries()];
  }, []);

  if (!allowed) {
    return (
      <>
        <PageHead title="Journal d’audit" subtitle="Accès restreint." />
        <Empty
          title="Accès refusé"
          message="Le journal d’audit est réservé aux rôles Super administrateur et Lecture seule."
        />
      </>
    );
  }

  async function exportAll() {
    setExporting(true);
    try {
      const all = await fetchAll(async (rangeFrom, rangeTo) => {
        let query = db
          .from('admin_audit_log')
          .select('id,created_at,actor_id,action,target_id,justification,details');
        if (action) query = query.eq('action', action);
        if (from) query = query.gte('created_at', `${from}T00:00:00+01:00`);
        if (until) query = query.lte('created_at', `${until}T23:59:59.999+01:00`);
        return query.order('created_at', { ascending: false }).range(rangeFrom, rangeTo);
      });
      csv(
        all.map((row) => ({ ...row, details: JSON.stringify(sanitizeCurrencyHistory(row.details ?? {})) })),
        [
          { key: 'id', label: 'Identifiant' },
          { key: 'created_at', label: 'Horodatage' },
          { key: 'actor_id', label: 'Acteur' },
          { key: 'action', label: 'Action' },
          { key: 'target_id', label: 'Cible' },
          { key: 'justification', label: 'Justification' },
          { key: 'details', label: 'Détails' },
        ],
        `erea-audit-${new Date().toISOString().slice(0, 10)}.csv`
      );
      push({ title: 'Export d’audit généré', message: `${all.length} événement(s).` });
    } catch (error) {
      push({ title: 'Export impossible', message: error.message, tone: 'bad' });
    } finally {
      setExporting(false);
    }
  }

  return (
    <>
      <PageHead
        title="Journal d’audit"
        subtitle="Trace immuable des actions administratives : acteur, cible, justification et état avant/après."
        meta={<Badge tone="gold" dot={false}>Immuable</Badge>}
        actions={
          <>
            <Button icon={RefreshCw} onClick={remote.reload} loading={remote.loading && Boolean(remote.data)}>
              Actualiser
            </Button>
            <Button icon={Download} onClick={exportAll} loading={exporting}>
              Exporter
            </Button>
          </>
        }
      />

      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      <Card flush>
        <div className="toolbar">
          <div className="filter">
            <span>Action</span>
            <Select
              value={action}
              onChange={(event) => {
                setAction(event.target.value);
                setPage(0);
              }}
              placeholder="Toutes les actions"
              options={grouped.map(([value, label]) => ({ value, label }))}
            />
          </div>
          <div className="filter" style={{ maxWidth: 170 }}>
            <span>Du</span>
            <input
              className="input"
              type="date"
              value={from}
              onChange={(event) => {
                setFrom(event.target.value);
                setPage(0);
              }}
            />
          </div>
          <div className="filter" style={{ maxWidth: 170 }}>
            <span>Au</span>
            <input
              className="input"
              type="date"
              min={from || undefined}
              value={until}
              onChange={(event) => {
                setUntil(event.target.value);
                setPage(0);
              }}
            />
          </div>
          <span className="spacer" />
          <span className="muted" style={{ fontSize: 11 }}>
            {total} événement{total > 1 ? 's' : ''}
          </span>
        </div>

        {remote.loading && !remote.data ? (
          <Loading />
        ) : rows.length === 0 ? (
          <Empty
            title="Aucun événement"
            message="Aucune action ne correspond à ces filtres sur la période."
            icon={History}
          />
        ) : (
          <div className="table-wrap">
            <table className="data">
              <thead>
                <tr>
                  {COLUMNS.map((column) => (
                    <th key={column.key}>{column.label}</th>
                  ))}
                  <th style={{ width: 60 }} />
                </tr>
              </thead>
              <tbody>
                {rows.map((row) => (
                  <tr key={row.id} className="clickable" onClick={() => setSelected(row)}>
                    <td title={date(row.created_at)}>
                      <span className="cell-main tnum">{relativeTime(row.created_at)}</span>
                      <span className="cell-sub">{date(row.created_at)}</span>
                    </td>
                    <td>
                      <span className="cell-main">{row.actor_name ?? 'Système'}</span>
                      {row.actor_id ? (
                        <span className="cell-sub mono">{String(row.actor_id).slice(0, 8)}…</span>
                      ) : null}
                    </td>
                    <td>
                      <span className="cell-main">{actionLabels[row.action] ?? row.action}</span>
                      <span className="cell-sub mono">{row.action}</span>
                    </td>
                    <td className="mono">{row.target_id ? `${String(row.target_id).slice(0, 8)}…` : '—'}</td>
                    <td>
                      <span className="clamp-2" title={sanitizeCurrencyHistory(row.justification ?? '')}>
                        {sanitizeCurrencyHistory(row.justification) || '—'}
                      </span>
                    </td>
                    <td style={{ textAlign: 'right' }}>
                      <button
                        type="button"
                        className="btn btn-ghost btn-sm"
                        onClick={(event) => {
                          event.stopPropagation();
                          setSelected(row);
                        }}
                      >
                        <Eye size={13} aria-hidden="true" />
                        Détail
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}

        <Pagination page={page} pageSize={PAGE_SIZE} total={total} onPage={setPage} />
      </Card>

      <div className="callout" style={{ marginTop: 14 }}>
        <ShieldAlert size={14} aria-hidden="true" />
        <span>
          Ce journal ne peut être ni modifié ni supprimé (trigger d’immuabilité en base).
          Les jetons, mots de passe, clés et URL signées n’y sont jamais consignés.
        </span>
      </div>

      {selected ? (
        <Modal
          title={actionLabels[selected.action] ?? selected.action}
          subtitle={`${selected.actor_name ?? 'Système'} · ${date(selected.created_at)}`}
          onClose={() => setSelected(null)}
          wide
          footer={
            <Button variant="secondary" onClick={() => setSelected(null)}>
              Fermer
            </Button>
          }
        >
          <div className="kv">
            <div className="kv-row">
              <span className="kv-label">Identifiant</span>
              <span className="kv-value mono">{selected.id}</span>
            </div>
            <div className="kv-row">
              <span className="kv-label">Acteur</span>
              <span className="kv-value mono">{selected.actor_id ?? 'Système'}</span>
            </div>
            <div className="kv-row">
              <span className="kv-label">Cible</span>
              <span className="kv-value mono">{selected.target_id ?? '—'}</span>
            </div>
            <div className="kv-row">
              <span className="kv-label">Justification</span>
              <span className="kv-value">{selected.justification || '—'}</span>
            </div>
          </div>
          <div className="field">
            <span className="field-label">Détails avant / après</span>
            <pre
              className="mono"
              style={{
                margin: 0,
                padding: 12,
                borderRadius: 10,
                border: '1px solid var(--line)',
                background: 'rgba(0,0,0,0.35)',
                maxHeight: 320,
                overflow: 'auto',
                fontSize: 11,
                color: 'var(--text-2)',
              }}
            >
              {JSON.stringify(sanitizeCurrencyHistory(selected.details), null, 2)}
            </pre>
          </div>
        </Modal>
      ) : null}
    </>
  );
}
