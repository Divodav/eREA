import { admin, HttpError, json, request, rpc, serve, user } from '../_shared/server.ts';
serve(async req => {
  const { id } = await user(req); const input = await json(req);
  if (!['coiffure_homme','nails','makeup'].includes(input.service_type) || !['pro_moves','client_moves'].includes(input.travel_option) || input.currency !== 'CDF') throw new HttpError(400, 'Choisissez un service et une modalité valides. Les prix sont en CDF.');
  const lat = Number(input.lat), lng = Number(input.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) throw new HttpError(400, 'Position invalide.');
  const recent = await admin.from('order_quotes').select('id').eq('client_id',id).gte('created_at',new Date(Date.now()-60000).toISOString());
  if ((recent.data?.length ?? 0) >= 10) throw new HttpError(429, 'Patientez quelques instants avant de réessayer.');
  const candidates = await rpc('quote_candidates', { p_client:id, p_service:input.service_type, p_travel:input.travel_option, p_currency:input.currency, p_lat:lat, p_lng:lng, p_salon:input.salon_id ?? null });
  if (!candidates.length) throw new HttpError(409, 'Aucun prestataire disponible pour ce service dans votre zone.');
  let routes;
  if (input.travel_option === 'client_moves') routes = candidates.map((c: Record<string, unknown>) => ({...c,distance_km:0}));
  else {
    const key = Deno.env.get('GOOGLE_ROUTES_API_KEY');
    if (!key) {
      // Repli estimatif géodésique PostGIS avec facteur de sinuosité kinois (1.3x) en l'absence de clé Google Routes
      routes = candidates.map((c: Record<string, any>) => {
        const straight = typeof c.straight_km === 'number' ? c.straight_km : 1.0;
        const estKm = Math.round(straight * 1.3 * 100) / 100;
        const estSec = Math.max(180, Math.round((estKm / 20) * 3600));
        return { ...c, distance_km: estKm, duration: `${estSec}s` };
      }).sort((a: Record<string, number>, b: Record<string, number>) => a.distance_km - b.distance_km);
    } else {
      const matrix = await request('https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix', {
        method:'POST', headers:{'Content-Type':'application/json','X-Goog-Api-Key':key,'X-Goog-FieldMask':'originIndex,destinationIndex,status,condition,distanceMeters,duration'},
        body:JSON.stringify({origins:candidates.map((c: Record<string, unknown>) => ({waypoint:{location:{latLng:{latitude:c.lat,longitude:c.lng}}}})),destinations:[{waypoint:{location:{latLng:{latitude:lat,longitude:lng}}}}],travelMode:'DRIVE',routingPreference:'TRAFFIC_AWARE'}) });
      routes = matrix.filter((r: Record<string, any>) => (!r.status?.code) && r.condition === 'ROUTE_EXISTS').map((r: Record<string, any>) => ({...candidates[r.originIndex ?? 0],distance_km:r.distanceMeters/1000,duration:r.duration})).sort((a: Record<string,number>,b: Record<string,number>) => a.distance_km-b.distance_km);
      if (!routes.length) throw new HttpError(409, 'Aucun trajet disponible. Vérifiez la position.');
    }
  }
  const quote = await rpc('store_quote',{p_client:id,p_service:input.service_type,p_travel:input.travel_option,p_currency:input.currency,p_lat:lat,p_lng:lng,p_address:input.address,p_landmark:input.landmark ?? '',p_routes:routes,p_salon:input.salon_id ?? null});
  delete quote.candidates; delete quote.settings_snapshot;
  return quote;
});
