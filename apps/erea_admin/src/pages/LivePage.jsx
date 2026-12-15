import React, { useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { ExternalLink, MapPin, RefreshCw, ShieldAlert } from 'lucide-react';
import { db } from '../backend.js';
import { masksPii } from '../capabilities.js';
import { useAuth } from '../auth.jsx';
import { date, maskCoord, maskName, relativeTime } from '../format.js';
import { useRemote } from '../components/useRemote.js';
import { DEFAULT_PRESENCE_MS, isStale } from '../presence.js';
import { profileTableFor } from '../profile-source.js';
import {
  Badge,
  Button,
  Card,
  Empty,
  ErrorBanner,
  Loading,
  PageHead,
  Segmented,
  StatCard,
} from '../components/ui.jsx';

const KINSHASA = { minLat: -4.52, maxLat: -4.24, minLng: 15.14, maxLng: 15.46 };

function positionOf(row) {
  const lat = Number(row.current_lat);
  const lng = Number(row.current_lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) return null;
  return {
    x: Math.min(96, Math.max(4, ((lng - KINSHASA.minLng) / (KINSHASA.maxLng - KINSHASA.minLng)) * 100)),
    y: Math.min(94, Math.max(6, ((KINSHASA.maxLat - lat) / (KINSHASA.maxLat - KINSHASA.minLat)) * 100)),
  };
}

function CoverageMap({ pros, onOpen, masked, presenceMs }) {
  return (
    <div className="map-frame">
      <svg viewBox="0 0 100 68" role="img" aria-label="Positions approximatives des professionnels à Kinshasa">
        <defs>
          <pattern id="grid" width="10" height="10" patternUnits="userSpaceOnUse">
            <path d="M 10 0 L 0 0 0 10" fill="none" stroke="rgba(255,255,255,0.05)" strokeWidth="0.3" />
          </pattern>
        </defs>
        <rect width="100" height="68" fill="url(#grid)" />
        <path
          d="M0 44 C14 40 20 48 30 46 C42 44 48 38 58 40 C68 42 74 36 84 38 C92 40 96 36 100 38"
          fill="none"
          stroke="rgba(96,165,250,0.25)"
          strokeWidth="0.8"
        />
        <text x="3" y="8" fill="rgba(255,255,255,0.28)" fontSize="2.1">
          KINSHASA · positions approximatives
        </text>
        {pros.map((pro) => {
          const position = positionOf(pro);
          if (!position) return null;
          const live = pro.is_live;
          const serving = pro.is_in_service;
          const stale = isStale(pro.heartbeat_at, presenceMs);
          const color = stale ? '#737a87' : serving ? '#fbbf24' : live ? '#34d399' : '#4d5461';
          return (
            <g key={pro.id} className="map-pin" onClick={() => onOpen(pro.id)} role="button" tabIndex={0} style={{ cursor: 'pointer' }}>
              <circle cx={position.x} cy={position.y * 0.68} r="4.4" fill="rgba(255,255,255,0)" />
              <circle cx={position.x} cy={position.y * 0.68} r={stale ? 1.1 : 1.7} fill={color} opacity="0.9">
                <title>
                  {masked ? 'Professionnel' : pro.full_name} ·{' '}
                  {serving
                    ? `en prestation · ${live ? 'en ligne' : 'hors ligne'}`
                    : live
                    ? 'en ligne'
                    : 'hors ligne'}
                </title>
              </circle>
              {!stale && live ? (
                <circle cx={position.x} cy={position.y * 0.68} r="3.4" fill={color} opacity="0.12">
                  <title>Zone de disponibilité</title>
                </circle>
              ) : null}
            </g>
          );
        })}
      </svg>
      <div className="map-legend" style={{ padding: '8px 12px 10px' }}>
        <span>
          <i style={{ background: '#34d399' }} /> En ligne
        </span>
        <span>
          <i style={{ background: '#fbbf24' }} /> En prestation
        </span>
        <span>
          <i style={{ background: '#737a87' }} /> Position ancienne
        </span>
        <span style={{ marginLeft: 'auto' }}>Cliquer sur un point ouvre le dossier</span>
      </div>
    </div>
  );
}

export function Live() {
  const { role } = useAuth();
  const navigate = useNavigate();
  const [status, setStatus] = useState('live');
  const [freshness, setFreshness] = useState('all');
  const [search, setSearch] = useState('');
  const masked = masksPii(role);

  const remote = useRemote(
    async () => {
      const { data, error } = await db
        .from('pro_profiles')
        .select(
          'id,is_live,is_in_service,current_lat,current_lng,heartbeat_at,verification_status,system_score,active_currency,updated_at'
        )
        .order('heartbeat_at', { ascending: false, nullsFirst: false })
        .limit(400);
      if (error) throw error;
      const { data: settings } = await db.from('app_settings').select('presence_seconds').limit(1).maybeSingle();
      const presenceSeconds = Number(settings?.presence_seconds);
      const presenceMs = Number.isFinite(presenceSeconds) && presenceSeconds > 0
        ? presenceSeconds * 1000
        : DEFAULT_PRESENCE_MS;
      const ids = (data ?? []).map((row) => row.id);
      let names = new Map();
      if (ids.length) {
        const { data: profiles, error: profileError } = await db
          .from(profileTableFor(role))
          .select('id,full_name,phone_number')
          .in('id', ids);
        if (profileError) throw profileError;
        names = new Map((profiles ?? []).map((row) => [row.id, row]));
      }
      const rows = (data ?? []).map((row) => ({
        ...row,
        full_name: names.get(row.id)?.full_name ?? 'Professionnel',
        phone_number: names.get(row.id)?.phone_number ?? null,
      }));
      return { rows, presenceMs };
    },
    [role],
    { pollMs: 30000, realtime: ['pro_profiles'] }
  );

  const rows = remote.data?.rows ?? [];
  const presenceMs = remote.data?.presenceMs ?? DEFAULT_PRESENCE_MS;

  const filtered = useMemo(() => {
    const term = search.trim().toLowerCase();
    return rows.filter((row) => {
      if (status === 'live' && !row.is_live) return false;
      if (status === 'serving' && !row.is_in_service) return false;
      if (status === 'offline' && (row.is_live || row.is_in_service)) return false;
      const stale = isStale(row.heartbeat_at, presenceMs);
      if (freshness === 'fresh' && stale) return false;
      if (freshness === 'stale' && !stale) return false;
      if (term) {
        const name = masked ? row.id : row.full_name;
        if (!String(name).toLowerCase().includes(term) && !String(row.id).includes(term)) return false;
      }
      return true;
    });
  }, [rows, status, freshness, search, masked, presenceMs]);

  const positioned = filtered.filter((row) => positionOf(row));
  const staleCount = rows.filter(
    (row) => row.is_live && isStale(row.heartbeat_at, presenceMs)
  ).length;

  return (
    <>
      <PageHead
        title="Couverture en direct"
        subtitle="Disponibilité des artisans et fraîcheur de leur dernière position. Les coordonnées restent approximatives et l’accès est journalisé côté serveur."
        actions={
          <Button
            icon={RefreshCw}
            onClick={remote.reload}
            loading={remote.loading && Boolean(remote.data)}
          >
            Actualiser
          </Button>
        }
      />

      <ErrorBanner message={remote.error} onRetry={remote.reload} />

      <div className="stats">
        <StatCard
          label="En ligne"
          value={rows.filter((row) => row.is_live).length}
          meta="inclut les pros en prestation"
          icon={MapPin}
        />
        <StatCard
          label="Disponibles"
          value={rows.filter((row) => row.is_live && !row.is_in_service).length}
          meta="peuvent recevoir une demande"
        />
        <StatCard label="En prestation" value={rows.filter((row) => row.is_in_service).length} meta="missions en cours" />
        <StatCard
          label="Positions anciennes"
          value={staleCount}
          meta={`+ de ${Math.round(presenceMs / 1000)} s sans signal`}
          icon={ShieldAlert}
        />
      </div>

      <div className="grid grid-side">
        <Card title="Carte de couverture" subtitle="Positions approximatives des professionnels actifs.">
          {positioned.length ? (
            <CoverageMap
              pros={positioned}
              masked={masked}
              presenceMs={presenceMs}
              onOpen={(id) => navigate(`/pros/${id}`)}
            />
          ) : (
            <Empty
              title="Aucune position à afficher"
              message="Aucun professionnel filtré ne partage de position actuellement."
            />
          )}
        </Card>

        <Card
          title="Journal des positions"
          subtitle={`${filtered.length} professionnel${filtered.length > 1 ? 's' : ''} correspondant aux filtres.`}
          flush
        >
          <div className="toolbar live-filters">
            <div className="filter">
              <span>Statut</span>
              <Segmented
                label="Statut"
                value={status}
                onChange={setStatus}
                options={[
                  { value: 'live', label: 'En ligne' },
                  { value: 'serving', label: 'Prestation' },
                  { value: 'offline', label: 'Hors ligne' },
                  { value: 'all', label: 'Tous' },
                ]}
              />
            </div>
            <div className="filter">
              <span>Fraîcheur</span>
              <Segmented
                label="Fraîcheur de la position"
                value={freshness}
                onChange={setFreshness}
                options={[
                  { value: 'all', label: 'Toutes' },
                  { value: 'fresh', label: '< 2 min' },
                  { value: 'stale', label: 'Anciennes' },
                ]}
              />
            </div>
            <div className="filter search" style={{ gridColumn: '1 / -1' }}>
              <span>Rechercher</span>
              <input
                className="input"
                placeholder="Nom ou identifiant"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
              />
            </div>
          </div>

          {remote.loading && !remote.data ? (
            <Loading />
          ) : filtered.length === 0 ? (
            <Empty title="Aucun professionnel" message="Modifiez les filtres pour élargir la recherche." />
          ) : (
            <div className="table-wrap">
              <table className="data">
                <thead>
                  <tr>
                    <th>Artisan</th>
                    <th>Statut</th>
                    <th>Dernière position</th>
                    <th>Coordonnées</th>
                    <th />
                  </tr>
                </thead>
                <tbody>
                  {filtered.slice(0, 100).map((row) => {
                    const stale = isStale(row.heartbeat_at, presenceMs);
                    return (
                      <tr key={row.id}>
                        <td>
                          <Link to={`/pros/${row.id}`} className="cell-main">
                            {masked ? maskName(row.full_name) : row.full_name}
                          </Link>
                          <span className="cell-sub">
                            {row.verification_status === 'approved' ? 'Identité validée' : 'Identité à vérifier'} ·{' '}
                            score {row.system_score ?? '—'}
                          </span>
                        </td>
                        <td>
                          {row.is_in_service ? (
                            <Badge tone={row.is_live ? 'warn' : 'neutral'}>
                              {row.is_live ? 'En prestation · en ligne' : 'En prestation · hors ligne'}
                            </Badge>
                          ) : row.is_live ? (
                            <Badge tone="good" pulse>
                              En ligne
                            </Badge>
                          ) : (
                            <Badge tone="neutral" dot={false}>
                              Hors ligne
                            </Badge>
                          )}
                        </td>
                        <td>
                          <span className={`sla ${stale ? 'breach' : 'ok'}`.trim()}>
                            <span className="dot" aria-hidden="true" />
                            {row.heartbeat_at ? relativeTime(row.heartbeat_at) : 'Jamais'}
                          </span>
                          <span className="cell-sub tnum">{row.heartbeat_at ? date(row.heartbeat_at) : '—'}</span>
                        </td>
                        <td className="mono tnum">
                          {row.current_lat == null
                            ? '—'
                            : `${maskCoord(row.current_lat)} / ${maskCoord(row.current_lng)}`}
                        </td>
                        <td style={{ textAlign: 'right' }}>
                          <Link to={`/pros/${row.id}`} className="btn btn-ghost btn-sm">
                            Dossier
                            <ExternalLink size={12} aria-hidden="true" />
                          </Link>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
          {filtered.length > 100 ? (
            <div className="card-foot">
              Affichage limité aux 100 positions les plus récentes. Affinez les filtres pour
              réduire le périmètre.
            </div>
          ) : null}
        </Card>
      </div>

      <div className="callout" style={{ marginTop: 16 }}>
        <ShieldAlert size={14} aria-hidden="true" />
        <span>
          Les coordonnées sont arrondies à deux décimales environ 1 km, et jamais exposées
          au rôle Lecture seule. Le suivi détaillé d’une commande reste dans le dossier de
          la commande, où chaque consultation est journalisée.
        </span>
      </div>
    </>
  );
}
