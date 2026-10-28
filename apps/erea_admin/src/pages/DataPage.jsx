import React, { useState, useEffect } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { db, can, labels, edge } from '../backend.js';
import { useAuth } from '../auth.jsx';
import {
  useRemote,
  Panel,
  DataTable,
  Export,
  Empty,
  Loading,
  ErrorBanner,
  PageHead,
  ActionDialog,
} from '../components.jsx';
import { catalog } from '../catalog.js';

export function DataPage({ kind }) {
  const config = catalog[kind];
  const navigate = useNavigate();
  const { role } = useAuth();
  const [params] = useSearchParams();
  const incomingSearch = params.get('search') ?? '';

  const [page, setPage] = useState(0);
  const [search, setSearch] = useState(incomingSearch);
  const [status, setStatus] = useState('');
  const [dialog, setDialog] = useState(null);
  const [from, setFrom] = useState('');
  const [until, setUntil] = useState('');
  const [currency, setCurrency] = useState('');

  useEffect(() => {
    setSearch(incomingSearch);
    setPage(0);
  }, [incomingSearch]);

  const remote = useRemote(async () => {
    let q = db.from(config.table).select('*', { count: 'exact' });
    for (const [key, value] of Object.entries(config.equals ?? {})) {
      q = q.eq(key, value);
    }
    if (status) q = q.eq('status', status);
    if (config.negative) q = q.lt('balance', 0);
    if (search && config.search) q = q.ilike(config.search, `%${search}%`);

    const orderField =
      config.table === 'pro_profiles' || config.table === 'wallet_accounts'
        ? 'updated_at'
        : 'created_at';

    if (from) q = q.gte(orderField, from + 'T00:00:00+01:00');
    if (until) q = q.lte(orderField, until + 'T23:59:59.999+01:00');
    if (currency) q = q.eq('currency', currency);

    if (search && config.names && !config.search) {
      const { data: matches, error } = await db
        .from('profiles')
        .select('id')
        .ilike('full_name', `%${search}%`)
        .limit(1000);
      if (error) throw error;
      if (!matches.length) return { rows: [], count: 0 };
      q = q.in(config.nameField ?? 'id', matches.map((p) => p.id));
    }

    if (search && kind === 'orders') {
      if (/^[0-9a-f-]{36}$/i.test(search)) q = q.eq('id', search);
      else return { rows: [], count: 0 };
    }

    const { data, count, error } = await q
      .order(orderField, { ascending: false })
      .range(page * 25, page * 25 + 24);
    if (error) throw error;

    let rows = data;
    if (config.names && data.length) {
      const ids = data.map((r) => r[config.nameField ?? 'id']);
      const { data: profiles, error } = await db
        .from('profiles')
        .select('id,full_name')
        .in('id', ids);
      if (error) throw error;
      const names = new Map(profiles.map((p) => [p.id, p.full_name]));
      rows = data.map((r) => ({
        ...r,
        full_name: names.get(r[config.nameField ?? 'id']) ?? 'Compte',
      }));
    }

    return { rows, count };
  }, [kind, page, search, status, from, until, currency]);

  const rows = remote.data?.rows ?? [];

  return (
    <>
      <PageHead title={config.title}>
        <Export rows={rows} columns={config.columns} />
        {kind === 'admins' && can(role, 'super_admin') && (
          <button onClick={() => setDialog('invite')}>
            Inviter un administrateur
          </button>
        )}
      </PageHead>

      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      <Panel>
        <div className="filters">
          <label>
            Rechercher
            <input
              placeholder={
                kind === 'orders'
                  ? 'Référence complète'
                  : config.names
                  ? 'Nom du professionnel'
                  : config.search === 'action'
                  ? 'Action'
                  : config.search === 'reference'
                  ? 'Référence'
                  : config.search === 'description'
                  ? 'Description'
                  : config.search === 'comment'
                  ? 'Commentaire'
                  : 'Nom du client'
              }
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                setPage(0);
              }}
            />
          </label>

          {config.status && (
            <label>
              Statut
              <select
                value={status}
                onChange={(e) => {
                  setStatus(e.target.value);
                  setPage(0);
                }}
              >
                <option value="">Tous</option>
                {config.status.map((s) => (
                  <option key={s} value={s}>
                    {labels[s]}
                  </option>
                ))}
              </select>
            </label>
          )}

          <label>
            Du
            <input
              type="date"
              value={from}
              onChange={(e) => {
                setFrom(e.target.value);
                setPage(0);
              }}
            />
          </label>

          <label>
            Au
            <input
              type="date"
              min={from}
              value={until}
              onChange={(e) => {
                setUntil(e.target.value);
                setPage(0);
              }}
            />
          </label>

          {['orders', 'transactions', 'recharges', 'debts'].includes(kind) && (
            <label>
              Devise
              <select
                value={currency}
                onChange={(e) => {
                  setCurrency(e.target.value);
                  setPage(0);
                }}
              >
                <option value="">Toutes</option>
                <option>USD</option>
                <option>CDF</option>
              </select>
            </label>
          )}

          <button className="secondary" onClick={remote.reload}>
            Actualiser
          </button>
        </div>

        {remote.loading && !remote.data ? (
          <Loading />
        ) : rows.length ? (
          <DataTable
            rows={rows}
            columns={config.columns}
            onRow={
              config.detail
                ? (r) => navigate(`/${config.detail}/${r[config.idField ?? 'id']}`)
                : undefined
            }
          />
        ) : (
          <Empty />
        )}

        <div className="pagination">
          <button
            className="secondary"
            disabled={page === 0}
            onClick={() => setPage((p) => p - 1)}
          >
            Précédent
          </button>
          <span>
            Page {page + 1} · {remote.data?.count ?? 0} résultat(s)
          </span>
          <button
            className="secondary"
            disabled={(page + 1) * 25 >= (remote.data?.count ?? 0)}
            onClick={() => setPage((p) => p + 1)}
          >
            Suivant
          </button>
        </div>
      </Panel>

      {dialog === 'invite' && (
        <ActionDialog
          title="Inviter un administrateur"
          onClose={() => setDialog(null)}
          fields={[
            { key: 'email', label: 'Email', type: 'email' },
            {
              key: 'admin_role',
              label: 'Rôle',
              options: ['super_admin', 'support', 'finance', 'read_only'],
            },
          ]}
          initial={{ admin_role: 'support' }}
          onSubmit={(data, reason) =>
            edge('admin-invite', { ...data, reason })
          }
        />
      )}
    </>
  );
}
