import React from 'react';
import { Link } from 'react-router-dom';
import { rpc, money } from '../backend.js';
import {
  useRemote,
  Panel,
  Value,
  ErrorBanner,
  PageHead,
} from '../components.jsx';

export function Finance() {
  const remote = useRemote(() => rpc('admin_dashboard', { p_days: 30 }), []);

  return (
    <>
      <PageHead title="Finance" subtitle="Suivez chaque devise séparément" />
      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      <div className="grid-two">
        {(remote.data?.finance ?? []).map((f) => (
          <Panel key={f.currency} title={f.currency}>
            <Value
              label="Commissions"
              value={money(f.commissions, f.currency)}
            />
            <Value label="Recharges" value={money(f.recharges, f.currency)} />
            <Value label="Pénalités" value={money(f.penalties, f.currency)} />
          </Panel>
        ))}
      </div>

      <Panel title="Suivi financier">
        <div className="quick-links">
          <Link to="/transactions">Mouvements du wallet →</Link>
          <Link to="/recharges">Recharges Flexpaie →</Link>
          <Link to="/debts">Commissions à régulariser →</Link>
        </div>
      </Panel>
    </>
  );
}
