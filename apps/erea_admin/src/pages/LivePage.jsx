import React from 'react';
import { db } from '../backend.js';
import {
  useRemote,
  Panel,
  DataTable,
  Loading,
  ErrorBanner,
  PageHead,
} from '../components.jsx';
import { catalog } from '../catalog.js';

async function query(table, filters = {}, limit = 100) {
  let q = db.from(table).select('*');
  for (const [key, value] of Object.entries(filters)) q = q.eq(key, value);
  const { data, error } = await q.limit(limit);
  if (error) throw error;
  return data;
}

export function Live() {
  const remote = useRemote(async () => {
    const rows = await query('pro_profiles');
    const profiles = await query('profiles');
    const names = new Map(profiles.map((p) => [p.id, p.full_name]));
    return rows.map((r) => ({ ...r, full_name: names.get(r.id) }));
  }, []);

  return (
    <>
      <PageHead
        title="Couverture en direct"
        subtitle="Professionnels Live et en prestation"
      />
      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      <Panel>
        {remote.data ? (
          <DataTable
            rows={remote.data.filter((p) => p.is_live || p.is_in_service)}
            columns={catalog.pros.columns}
            onRow={(r) => window.location.assign('/pros/' + r.id)}
          />
        ) : (
          <Loading />
        )}
      </Panel>

      <Panel title="Positions actuelles">
        <div className="quick-links">
          {remote.data
            ?.filter((p) => p.current_lat != null && (p.is_live || p.is_in_service))
            .map((p) => (
              <a
                key={p.id}
                target="_blank"
                rel="noreferrer"
                href={`https://www.google.com/maps/search/?api=1&query=${p.current_lat},${p.current_lng}`}
              >
                {p.full_name} · Ouvrir dans Maps
              </a>
            ))}
        </div>
      </Panel>
    </>
  );
}
