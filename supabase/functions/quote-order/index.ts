import {
  admin,
  HttpError,
  json,
  request,
  rpc,
  serve,
  user,
} from "../_shared/server.ts";

function estimatedRoute(candidate: Record<string, unknown>) {
  const raw = candidate.straight_km;
  const rawStraightKm = raw === null || raw === undefined || raw === ""
    ? Number.NaN
    : Number(raw);
  const straightKm = Number.isFinite(rawStraightKm) && rawStraightKm >= 0
    ? rawStraightKm
    : 1;
  const distanceKm = Math.round(straightKm * 1.3 * 100) / 100;
  const durationSeconds = Math.max(180, Math.round((distanceKm / 20) * 3600));
  return {
    ...candidate,
    distance_km: distanceKm,
    duration: `${durationSeconds}s`,
  };
}

serve(async (req) => {
  const { id } = await user(req);
  const input = await json(req);
  if (
    !["coiffure_homme", "nails", "makeup"].includes(input.service_type) ||
    !["pro_moves", "client_moves"].includes(input.travel_option) ||
    input.currency !== "CDF"
  ) {
    throw new HttpError(
      400,
      "Choisissez un service et une modalité valides. Les prix sont en CDF.",
    );
  }
  const lat = Number(input.lat), lng = Number(input.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    throw new HttpError(400, "Position invalide.");
  }
  const recent = await admin.from("order_quotes").select("id").eq(
    "client_id",
    id,
  ).gte("created_at", new Date(Date.now() - 60000).toISOString());
  if ((recent.data?.length ?? 0) >= 10) {
    throw new HttpError(429, "Patientez quelques instants avant de réessayer.");
  }
  const candidates = await rpc("quote_candidates", {
    p_client: id,
    p_service: input.service_type,
    p_travel: input.travel_option,
    p_currency: input.currency,
    p_lat: lat,
    p_lng: lng,
    p_salon: input.salon_id ?? null,
  });
  if (!candidates.length) {
    throw new HttpError(
      409,
      "Aucun prestataire disponible pour ce service dans votre zone.",
    );
  }
  let routes;
  if (input.travel_option === "client_moves") {
    routes = candidates.map((c: Record<string, unknown>) => ({
      ...c,
      distance_km: 0,
    }));
  } else {
    const key = Deno.env.get("GOOGLE_ROUTES_API_KEY");
    const fallbackRoutes = () =>
      candidates.map((c: Record<string, unknown>) => estimatedRoute(c));
    if (!key) {
      routes = fallbackRoutes();
    } else {
      let matrix: unknown;
      try {
        matrix = await request(
          "https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix",
          {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              "X-Goog-Api-Key": key,
              "X-Goog-FieldMask":
                "originIndex,destinationIndex,status,condition,distanceMeters,duration",
            },
            body: JSON.stringify({
              origins: candidates.map((c: Record<string, unknown>) => ({
                waypoint: {
                  location: { latLng: { latitude: c.lat, longitude: c.lng } },
                },
              })),
              destinations: [{
                waypoint: {
                  location: { latLng: { latitude: lat, longitude: lng } },
                },
              }],
              travelMode: "DRIVE",
              routingPreference: "TRAFFIC_AWARE",
            }),
          },
        );
      } catch {
        // Google Routes is an optional source for the road distance. Keep the
        // existing Kinshasa geodesic estimate as a resilient fallback.
        matrix = null;
      }

      const elements = Array.isArray(matrix)
        ? matrix as Record<string, any>[]
        : [];
      const onlyExplicitlyUnreachable = elements.length > 0 && elements.every(
        (element) =>
          element.condition === "ROUTE_NOT_FOUND" && !element.status?.code,
      );
      routes = elements.flatMap((element) => {
        if (element.status?.code || element.condition !== "ROUTE_EXISTS") {
          return [];
        }
        const index = element.originIndex;
        if (
          !Number.isInteger(index) || index < 0 || index >= candidates.length
        ) return [];
        const candidate = candidates[index];
        const estimate = estimatedRoute(candidate);
        const meters = element.distanceMeters;
        const distanceKm =
          typeof meters === "number" && Number.isFinite(meters) && meters >= 0
            ? meters / 1000
            : estimate.distance_km;
        if (!Number.isFinite(distanceKm) || distanceKm < 0) return [];
        return [{
          ...candidate,
          distance_km: distanceKm,
          duration: element.duration ?? estimate.duration,
        }];
      });

      if (!routes.length) {
        if (onlyExplicitlyUnreachable) {
          throw new HttpError(
            409,
            "Aucun itinéraire routier n’a été trouvé. Vérifiez le point de prise en charge.",
          );
        }
        routes = fallbackRoutes();
      }
    }
  }

  routes = routes.map((route: Record<string, unknown>) => {
    const distanceKm = Number(route.distance_km);
    if (Number.isFinite(distanceKm) && distanceKm >= 0) {
      return { ...route, distance_km: distanceKm };
    }
    return estimatedRoute(route);
  });

  // Dispatch uses the real road distance first. Published customer ratings
  // and review count break distance ties; internal system_score is not a review.
  routes.sort((a: Record<string, unknown>, b: Record<string, unknown>) => {
    const distance = Number(a.distance_km) - Number(b.distance_km);
    if (distance !== 0) return distance;
    const rating = Number(b.rating ?? 0) - Number(a.rating ?? 0);
    if (rating !== 0) return rating;
    const reviews = Number(b.review_count ?? 0) - Number(a.review_count ?? 0);
    if (reviews !== 0) return reviews;
    return String(a.id ?? "").localeCompare(String(b.id ?? ""));
  });

  let quote;
  try {
    quote = await rpc("store_quote", {
      p_client: id,
      p_service: input.service_type,
      p_travel: input.travel_option,
      p_currency: input.currency,
      p_lat: lat,
      p_lng: lng,
      p_address: input.address,
      p_landmark: input.landmark ?? "",
      p_routes: routes,
      p_salon: input.salon_id ?? null,
    });
  } catch (error) {
    if (
      error instanceof HttpError &&
      /distance_km|null value|not-null constraint/i.test(error.message)
    ) {
      throw new HttpError(
        502,
        "Le calcul du trajet a échoué. Vérifiez votre position puis réessayez.",
      );
    }
    throw error;
  }
  delete quote.candidates;
  delete quote.settings_snapshot;
  return quote;
});
