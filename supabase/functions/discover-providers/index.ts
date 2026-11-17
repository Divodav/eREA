import { admin, HttpError, json, rpc, serve, user } from '../_shared/server.ts';

/**
 * Recherche anonymisée des professionnels éligibles autour d'un point.
 *
 * Réutilise strictement `quote_candidates` (KYC, Live, heartbeat, wallet,
 * devise, rayon) et ne renvoie jamais l'identité ni la position exacte d'un pro.
 * Les marqueurs sont arrondis à ~1 km pour la carte.
 */
serve(async req => {
  const { id } = await user(req);
  const input = await json(req);

  if (!['coiffure_homme', 'nails', 'makeup'].includes(input.service_type)) {
    throw new HttpError(400, 'Service invalide.');
  }
  if (!['USD', 'CDF'].includes(input.currency)) {
    throw new HttpError(400, 'Devise invalide.');
  }

  const lat = Number(input.lat);
  const lng = Number(input.lng);
  if (!Number.isFinite(lat) || lat < -5 || lat > -3 || !Number.isFinite(lng) || lng < 14 || lng > 17) {
    throw new HttpError(400, 'Position hors de Kinshasa.');
  }

  const candidates = await rpc('quote_candidates', {
    p_client: id,
    p_service: input.service_type,
    p_travel: 'pro_moves',
    p_currency: input.currency,
    p_lat: lat,
    p_lng: lng,
    p_salon: null,
  });

  const markers = (Array.isArray(candidates) ? candidates : []).map((candidate: Record<string, unknown>) => ({
    lat: Math.round(Number(candidate.lat) * 100) / 100,
    lng: Math.round(Number(candidate.lng) * 100) / 100,
    distance_km: Math.round(Number(candidate.straight_km ?? 0) * 10) / 10,
  }));

  let radiusKm = 8;
  const settings = await admin.from('app_settings').select('radius_km').limit(1).maybeSingle();
  if (!settings.error && settings.data?.radius_km != null) {
    radiusKm = Number(settings.data.radius_km);
  }

  return {
    count: markers.length,
    radius_km: Number.isFinite(radiusKm) ? radiusKm : 8,
    markers,
  };
});
