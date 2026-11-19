import React, { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowRight,
  Download,
  RefreshCw,
  ShieldAlert,
  Smartphone,
  Wallet,
} from 'lucide-react';
import { db, fetchAll, rpc, csv } from '../backend.js';
import { useAuth } from '../auth.jsx';
import { canRead } from '../capabilities.js';
import { money, date } from '../format.js';
import { useRemote } from '../components/useRemote.js';
import {
  Badge,
  Button,
  Card,
  Empty,
  ErrorBanner,
  Loading,
  PageHead,
  StatCard,
  useToast,
} from '../components/ui.jsx';

const STATUSES = [
  { value: 'pending', label: 'En attente', tone: 'warn' },
  { value: 'unknown', label: 'À vérifier', tone: 'bad' },
  { value: 'success', label: 'Réussies', tone: 'good' },
  { value: 'failed', label: 'Échouées', tone: 'neutral' },
];

const OPERATORS = [
  { value: 'mpesa', label: 'M-Pesa' },
  { value: 'orange', label: 'Orange Money' },
  { value: 'airtel', label: 'Airtel Money' },
  { value: 'afrimoney', label: 'Afrimoney' },
];

function aggregate(rows) {
  const cdfRows = rows.filter((row) => row.currency === 'CDF');
  const byStatus = {};
  const byOperator = {};
  const byCurrency = {};
  STATUSES.forEach((status) => {
    byStatus[status.value] = { count: 0, amount: {} };
  });
  const legacyPending = rows.filter(
    (row) => row.currency !== 'CDF' && ['pending', 'unknown'].includes(row.status)
  ).length;
  cdfRows.forEach((row) => {
    const status = row.status ?? 'unknown';
    if (!byStatus[status]) byStatus[status] = { count: 0, amount: {} };
    byStatus[status].count += 1;
    byStatus[status].amount[row.currency] =
      (byStatus[status].amount[row.currency] ?? 0) + Number(row.amount ?? 0);
    const operator = row.operator ?? 'inconnu';
    byOperator[operator] = byOperator[operator] ?? { count: 0, amount: {} };
    byOperator[operator].count += 1;
    byOperator[operator].amount[row.currency] =
      (byOperator[operator].amount[row.currency] ?? 0) + Number(row.amount ?? 0);
    byCurrency[row.currency] = byCurrency[row.currency] ?? {
      success: 0,
      pending: 0,
      unknown: 0,
      failed: 0,
    };
    byCurrency[row.currency][status] = (byCurrency[row.currency][status] ?? 0) + Number(row.amount ?? 0);
  });
  return { byStatus, byOperator, byCurrency, legacyPending };
}

export function Finance() {
  const { role } = useAuth();
  const { push } = useToast();
  const [exporting, setExporting] = useState(false);
  const [days, setDays] = useState(30);

  const remote = useRemote(
    async () => {
      const summary = await rpc('admin_dashboard', { p_days: days });
      const since = new Date(Date.now() - days * 86400000).toISOString();
      const recharges = await fetchAll(
        (from, to) =>
          db
            .from('recharge_requests')
            .select('id,status,operator,currency,amount,created_at')
            .gte('created_at', since)
            .order('created_at', { ascending: false })
            .range(from, to),
        { pageSize: 500, max: 5000 }
      );
      return { summary, recharges };
    },
    [days],
    { pollMs: 60000 }
  );

  const data = remote.data;
  const stats = useMemo(() => (data ? aggregate(data.recharges) : null), [data]);

  if (!canRead(role, 'finance')) {
    return (
      <>
        <PageHead title="Finance" subtitle="Accès restreint." />
        <Empty
          title="Accès refusé"
          message="La synthèse financière est réservée aux rôles Finance, Super administrateur et Lecture seule."
        />
      </>
    );
  }

  async function exportClosing() {
    if (!data) return;
    setExporting(true);
    try {
      const rows = (data.summary.finance ?? []).filter((row) => row.currency === 'CDF').map((row) => ({
        devise: 'CDF',
        commissions: row.commissions,
        recharges: row.recharges,
        penalites: row.penalties,
        en_attente: stats?.byStatus.pending?.amount?.[row.currency] ?? 0,
        a_verifier: stats?.byStatus.unknown?.amount?.[row.currency] ?? 0,
        periode_jours: days,
      }));
      csv(
        rows,
        [
          { key: 'devise', label: 'Devise' },
          { key: 'commissions', label: 'Commissions' },
          { key: 'recharges', label: 'Recharges créditées' },
          { key: 'penalites', label: 'Pénalités' },
          { key: 'en_attente', label: 'Recharges en attente' },
          { key: 'a_verifier', label: 'Recharges à vérifier' },
          { key: 'periode_jours', label: 'Période (jours)' },
        ],
        `erea-cloture-${new Date().toISOString().slice(0, 10)}.csv`
      );
      push({ title: 'Clôture exportée', message: `${rows.length} ligne(s) CDF exportée(s).` });
    } catch (error) {
      push({ title: 'Export impossible', message: error.message, tone: 'bad' });
    } finally {
      setExporting(false);
    }
  }

  return (
    <>
      <PageHead
        title="Synthèse finance"
        subtitle="Suivi des montants en CDF, rapprochement Flexpaie et clôture journalière."
        actions={
          <>
            <select
              className="select"
              style={{ width: 140 }}
              value={days}
              onChange={(event) => setDays(Number(event.target.value))}
              aria-label="Période"
            >
              <option value={7}>7 jours</option>
              <option value={30}>30 jours</option>
              <option value={90}>90 jours</option>
            </select>
            <Button icon={RefreshCw} onClick={remote.reload} loading={remote.loading && Boolean(data)}>
              Actualiser
            </Button>
            <Button icon={Download} onClick={exportClosing} loading={exporting} disabled={!data}>
              Clôture CSV
            </Button>
          </>
        }
      />

      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      {!data ? (
        <Loading />
      ) : (
        <>
          <div className="stats">
            {(data.summary.finance ?? []).filter((row) => row.currency === 'CDF').map((row) => (
              <StatCard
                key="CDF"
                label="Commissions · CDF"
                value={money(row.commissions)}
                meta={`recharges créditées ${money(row.recharges)}`}
                icon={Wallet}
              />
            ))}
            <StatCard
              label="Recharges à vérifier"
              value={stats.byStatus.unknown.count}
              meta="statut unknown à traiter en priorité"
              icon={ShieldAlert}
            />
            <StatCard
              label="En attente"
              value={stats.byStatus.pending.count}
              meta="initiées, sans confirmation"
              icon={Smartphone}
            />
            {stats.legacyPending > 0 ? (
              <StatCard
                label="Opérations antérieures à rapprocher"
                value={stats.legacyPending}
                meta="Le montant est conservé jusqu’à vérification."
                icon={ShieldAlert}
              />
            ) : null}
          </div>

          <div className="grid grid-2">
            <Card
              title="File de rapprochement"
              subtitle="Répartition des recharges sur la période sélectionnée."
              actions={
                <Link to="/recharges?status=unknown" className="btn btn-ghost btn-sm">
                  Voir les dossiers
                  <ArrowRight size={13} aria-hidden="true" />
                </Link>
              }
            >
              <div className="stack" style={{ gap: 10 }}>
                {STATUSES.map((status) => {
                  const entry = stats.byStatus[status.value] ?? { count: 0, amount: {} };
                  return (
                    <Link
                      key={status.value}
                      to={`/recharges?status=${status.value}`}
                      className="queue-row"
                      style={{ border: '1px solid var(--line)', borderRadius: 10, padding: '10px 12px' }}
                    >
                      <Badge tone={status.tone}>{status.label}</Badge>
                      <span className="queue-main">
                        <span className="queue-sub">
                          {Object.entries(entry.amount)
                            .map(([currency, amount]) => money(amount, currency))
                            .join(' · ') || 'Aucun montant'}
                        </span>
                      </span>
                      <span className="queue-count">{entry.count}</span>
                      <ArrowRight size={13} aria-hidden="true" style={{ color: 'var(--text-4)' }} />
                    </Link>
                  );
                })}
              </div>
            </Card>

            <Card title="Par opérateur" subtitle="Volume et montants des recharges reçues.">
              <div className="table-wrap">
                <table className="data">
                  <thead>
                    <tr>
                      <th>Opérateur</th>
                      <th className="num">Recharges</th>
                      <th>Montants</th>
                    </tr>
                  </thead>
                  <tbody>
                    {OPERATORS.map((operator) => {
                      const entry = stats.byOperator[operator.value] ?? { count: 0, amount: {} };
                      return (
                        <tr key={operator.value}>
                          <td>{operator.label}</td>
                          <td className="num tnum">{entry.count}</td>
                          <td className="tnum">
                            {Object.entries(entry.amount)
                              .map(([currency, amount]) => money(amount, currency))
                              .join(' · ') || '—'}
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </Card>
          </div>

          <Card
            title="Clôture en CDF"
            subtitle="Rapprochement des totaux ledger et des recharges reçues en CDF sur la période."
            actions={
              <span className="muted" style={{ fontSize: 11 }}>
                Généré le {date(new Date().toISOString())}
              </span>
            }
            flush
          >
            <div className="table-wrap">
              <table className="data">
                <thead>
                  <tr>
                    <th>Devise</th>
                    <th className="num">Commissions</th>
                    <th className="num">Recharges ledger</th>
                    <th className="num">Pénalités</th>
                    <th className="num">Confirmées Flexpaie</th>
                    <th className="num">En attente</th>
                    <th className="num">À vérifier</th>
                  </tr>
                </thead>
                <tbody>
                  {(data.summary.finance ?? []).filter((row) => row.currency === 'CDF').map((row) => {
                    const currency = stats.byCurrency[row.currency] ?? {
                      success: 0,
                      pending: 0,
                      unknown: 0,
                    };
                    return (
                      <tr key={row.currency}>
                        <td>
                          <Badge tone="gold" dot={false}>CDF</Badge>
                        </td>
                        <td className="num tnum">{money(row.commissions)}</td>
                        <td className="num tnum">{money(row.recharges)}</td>
                        <td className="num tnum">{money(row.penalties)}</td>
                        <td className="num tnum">{money(currency.success)}</td>
                        <td className="num tnum">{money(currency.pending)}</td>
                        <td className="num tnum" style={{ color: currency.unknown ? 'var(--red)' : undefined }}>
                          {money(currency.unknown)}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
            <div className="card-foot">
              <span>
                L’écart avec le relevé Flexpaie n’est calculable qu’après import du relevé
                opérateur : les montants ci-dessus proviennent du ledger eREA.
              </span>
            </div>
          </Card>

          <div className="grid grid-3" style={{ marginTop: 16 }}>
            <Card title="Raccourcis" icon={Wallet}>
              <div className="stack" style={{ gap: 8 }}>
                <Link to="/transactions" className="btn btn-secondary btn-block">
                  Mouvements du wallet
                </Link>
                <Link to="/recharges" className="btn btn-secondary btn-block">
                  Recharges Flexpaie
                </Link>
                <Link to="/debts" className="btn btn-secondary btn-block">
                  Commissions à régulariser
                </Link>
              </div>
            </Card>
            <Card title="Règle de paiement" icon={ShieldAlert}>
              <p className="muted" style={{ fontSize: 11.5, lineHeight: 1.6 }}>
                Le wallet sert à prépayer la commission. Aucun retrait automatisé des gains
                du professionnel n’est exposé dans cette version : le modèle de paiement
                sortant reste à définir avant toute action de ce type.
              </p>
            </Card>
            <Card title="Rapprochement" icon={Smartphone}>
              <p className="muted" style={{ fontSize: 11.5, lineHeight: 1.6 }}>
                Un paiement « à vérifier » doit être réinterrogé auprès de Flexpaie depuis
                le dossier de recharge avant toute correction manuelle. Les corrections
                manuelles exigent une référence de dossier et une clé d’idempotence.
              </p>
            </Card>
          </div>
        </>
      )}
    </>
  );
}
