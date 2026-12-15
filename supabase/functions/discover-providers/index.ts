import { admin, HttpError, json, rpc, serve, user } from '../_shared/server.ts';

/**
 * Recherche anonymisée des professionnels éligibles autour d'un point.
 *
 * Réutilise strictement `quote_candidates` (KYC, Live, heartbeat, wallet,
 * devise, rayon) et ne renvoie jamais la position exacte d'un pro.
 * Les coordonnées sont arrondies à ~1 km pour la carte.
 * Retourne des repères anonymisés (initiale, note) et le tarif unique eREA.
 * Aucune photo de pro n'est transmise avant qu'une commande soit acceptée.
 */
serve(async req => {
  const { id } = await user(req);
  const input = await json(req);

  if (!['coiffure_homme', 'nails', 'makeup'].includes(input.service_type)) {
    throw new HttpError(400, 'Service invalide.');
  }
  if (input.currency !== 'CDF') {
    throw new HttpError(400, 'Les prix sont en CDF.');
  }

  const lat = Number(input.lat);
  const lng = Number(input.lng);
  if (
    !Number.isFinite(lat) || lat < -5 || lat > -3 ||
    !Number.isFinite(lng) || lng < 14 || lng > 17
  ) {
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

  const rawCandidates: Record<string, unknown>[] =
    Array.isArray(candidates) ? candidates : [];

  // Enrichir avec les informations strictement nécessaires (initiale, note)
  // On ne retourne jamais l'identifiant ni la position exacte du pro.
  const proIds: string[] = rawCandidates
    .map(c => c.id as string)
    .filter(Boolean);

  const profilesMap: Record<string, { full_name?: string }> = {};
  if (proIds.length > 0) {
    const { data: profiles } = await admin
      .from('profiles')
      .select('id, full_name')
      .in('id', proIds);
    if (Array.isArray(profiles)) {
      for (const p of profiles) {
        profilesMap[p.id] = { full_name: p.full_name ?? '' };
      }
    }
  }

  let ratingsMap: Record<string, number> = {};
  if (proIds.length > 0) {
    const { data: proProfiles } = await admin
      .from('pro_profiles')
      .select('id, avg_rating')
      .in('id', proIds);
    if (Array.isArray(proProfiles)) {
      for (const p of proProfiles) {
        if (p.avg_rating != null) ratingsMap[p.id] = Number(p.avg_rating);
      }
    }
  }

  const markers = rawCandidates.map((candidate: Record<string, unknown>) => {
    const proId = candidate.id as string;
    const profile = profilesMap[proId] ?? {};
    const fullName = (profile.full_name as string | undefined) ?? '';
    const initial = fullName.trim().charAt(0).toUpperCase() || '?';

    return {
      lat: Math.round(Number(candidate.lat) * 100) / 100,
      lng: Math.round(Number(candidate.lng) * 100) / 100,
      distance_km: Math.round(Number(candidate.straight_km ?? 0) * 10) / 10,
      base_price: Number(candidate.base_price ?? 0),
      initial,
      rating: ratingsMap[proId] ?? null,
    };
  });

  // Fourchette de prix pour l'affichage client
  const prices = markers.map(m => m.base_price).filter(p => p > 0);
  const minPrice = prices.length > 0 ? Math.min(...prices) : 0;
  const maxPrice = prices.length > 0 ? Math.max(...prices) : 0;

  let radiusKm = 8;
  const settings = await admin
    .from('app_settings')
    .select('radius_km')
    .limit(1)
    .maybeSingle();
  if (!settings.error && settings.data?.radius_km != null) {
    radiusKm = Number(settings.data.radius_km);
  }

  return {
    count: markers.length,
    radius_km: Number.isFinite(radiusKm) ? radiusKm : 8,
    markers,
    min_price: minPrice,
    max_price: maxPrice,
  };
});
