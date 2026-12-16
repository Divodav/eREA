const encoder = new TextEncoder();
const FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
const OAUTH_URL = "https://oauth2.googleapis.com/token";

type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
};

type NotificationRecord = {
  id: string;
  user_id: string;
  title: string;
  body: string;
  target?: string | null;
  target_id?: string | null;
  /** Application destinataire : un même compte peut utiliser les deux. */
  audience?: "client" | "pro" | null;
};

const MAX_WEBHOOK_BYTES = 12 * 1024;
const MAX_FCM_BYTES = 3_800;
const MAX_TOKENS_PER_USER = 100;

let cachedAccessToken: string | null = null;
let accessTokenExpiresAt = 0;

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") {
    return jsonResponse({ error: "method_not_allowed" }, 405);
  }

  const webhookSecret = Deno.env.get("EREA_PUSH_WEBHOOK_SECRET");
  if (!webhookSecret) {
    return jsonResponse({ error: "push_not_configured" }, 503);
  }
  if (!constantTimeEqual(request.headers.get("x-erea-push-secret") ?? "", webhookSecret)) {
    return jsonResponse({ error: "unauthorized" }, 401);
  }

  const rawPayload = await request.text();
  if (encoder.encode(rawPayload).byteLength > MAX_WEBHOOK_BYTES) {
    return jsonResponse({ error: "payload_too_large" }, 413);
  }

  let payload: { record?: NotificationRecord };
  try {
    payload = JSON.parse(rawPayload) as { record?: NotificationRecord };
  } catch {
    return jsonResponse({ error: "invalid_json" }, 400);
  }

  const notification = payload.record;
  if (!notification || !isUuid(notification.user_id) || !isUuid(notification.id) ||
    !notification.title || !notification.body) {
    return jsonResponse({ error: "invalid_notification" }, 400);
  }

  // Wallet funding and recharge status are handled exclusively in the Pro web
  // portal. Do not expose those events through mobile push notifications.
  if (notification.target === "recharge") {
    return jsonResponse({ sent: 0, failed: 0, skipped: "web_only_recharge" }, 200);
  }

  const serviceAccountJsonBase64 = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON_B64");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const projectId = Deno.env.get("FIREBASE_PROJECT_ID");
  if (!serviceAccountJsonBase64 || !supabaseUrl || !serviceRoleKey || !projectId) {
    return jsonResponse({ error: "push_not_configured" }, 503);
  }

  let serviceAccount: ServiceAccount;
  try {
    const serviceAccountJson = new TextDecoder().decode(
      Uint8Array.from(atob(serviceAccountJsonBase64), (character) => character.charCodeAt(0)),
    );
    serviceAccount = JSON.parse(serviceAccountJson) as ServiceAccount;
  } catch {
    return jsonResponse({ error: "invalid_service_account" }, 503);
  }
  if (!serviceAccount.client_email || !serviceAccount.private_key || serviceAccount.project_id !== projectId) {
    return jsonResponse({ error: "invalid_service_account" }, 503);
  }

  try {
    const tokens = await readDeviceTokens(
      supabaseUrl,
      serviceRoleKey,
      notification.user_id,
      notification.audience,
    );
    if (tokens.length === 0) return jsonResponse({ sent: 0, failed: 0 }, 200);

    const accessToken = await getAccessToken(serviceAccount);
    let sent = 0;
    let failed = 0;
    for (let index = 0; index < Math.min(tokens.length, MAX_TOKENS_PER_USER); index += 10) {
      const batch = tokens.slice(index, index + 10);
      const outcomes = await Promise.all(
        batch.map((token) =>
          sendNotification(
            projectId,
            accessToken,
            token,
            notification,
            supabaseUrl,
            serviceRoleKey,
          )
        ),
      );
      sent += outcomes.filter(Boolean).length;
      failed += outcomes.filter((success) => !success).length;
    }
    return jsonResponse({
      sent,
      failed: failed + Math.max(0, tokens.length - MAX_TOKENS_PER_USER),
    }, 200);
  } catch {
    return jsonResponse({ error: "push_delivery_failed" }, 502);
  }
});

async function readDeviceTokens(
  url: string,
  key: string,
  userId: string,
  audience?: string | null,
): Promise<string[]> {
  const endpoint = new URL(`${url}/rest/v1/device_tokens`);
  endpoint.searchParams.set("select", "token");
  endpoint.searchParams.set("user_id", `eq.${userId}`);
  const app = audienceFilter(audience);
  if (app) endpoint.searchParams.set("or", app);
  endpoint.searchParams.set("limit", String(MAX_TOKENS_PER_USER + 1));
  const response = await fetch(endpoint, {
    headers: { apikey: key, Authorization: `Bearer ${key}` },
  });
  if (!response.ok) throw new Error("token_lookup_failed");
  const rows = await response.json() as Array<{ token?: string }>;
  return [...new Set(rows.map((row) => row.token).filter(
    (token): token is string => typeof token === "string" && token.length >= 20 && token.length <= 4096,
  ))];
}

/**
 * Filtre PostgREST des jetons selon l'application visée. Une notification pro
 * ne doit pas sonner dans eREA Client (et inversement) ; les jetons sans
 * application connue (anciennes versions) restent servis.
 */
export function audienceFilter(audience?: string | null): string | null {
  return audience === "client" || audience === "pro"
    ? `(app.is.null,app.eq.${audience})`
    : null;
}

async function sendNotification(
  projectId: string,
  accessToken: string,
  token: string,
  record: NotificationRecord,
  supabaseUrl: string,
  serviceRoleKey: string,
): Promise<boolean> {
  const target = allowedTarget(record.target, record.target_id);
  const link = target === null ? "" : `https://erea-app.com${target}`;
  const sound = soundKey(record);
  const message = {
    token,
    // Keep private reasons and order details out of lock-screen previews.
    notification: {
      title: safeTitle(record.target),
      body: safeBody(record.target),
    },
    data: {
      notification_id: record.id,
      target: record.target ?? "",
      target_id: record.target_id ?? "",
      deep_link_url: link,
      // Clé du son eREA joué par l'app ouverte (jamais affichée).
      sound,
    },
    android: {
      priority: "HIGH",
      // Le canal porte le son de l'événement (app fermée).
      notification: {
        channel_id: androidChannel(sound),
        notification_priority: "PRIORITY_MAX",
        visibility: "PUBLIC",
      },
    },
    apns: {
      headers: { "apns-priority": "10", "apns-push-type": "alert" },
      payload: {
        aps: {
          // Sons copiés par l'app dans Library/Sounds au démarrage.
          sound: iosSound(sound),
          "interruption-level": urgent(sound) ? "time-sensitive" : "active",
        },
      },
    },
  };
  const requestBody = JSON.stringify({ message });
  if (encoder.encode(requestBody).byteLength > MAX_FCM_BYTES) return false;

  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(projectId)}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: requestBody,
    },
  );

  if (response.ok) return true;
  if (response.status === 404) {
    await removeInvalidToken(supabaseUrl, serviceRoleKey, token);
  } else if (response.status === 400) {
    const failure = await response.json().catch(() => null) as {
      error?: { details?: Array<{ errorCode?: string }> };
    } | null;
    if (failure?.error?.details?.some((detail) => detail.errorCode === "UNREGISTERED")) {
      await removeInvalidToken(supabaseUrl, serviceRoleKey, token);
    }
  }
  return false;
}

/** Son de l'événement, d'après le titre posé par la base (`app_private.notify`). */
export function soundKey(record: Pick<NotificationRecord, "title" | "target">): string {
  switch ((record.title ?? "").trim()) {
    case "Nouvelle demande": return "new_request";
    case "Prestataire trouvé": return "accepted";
    case "Votre prestataire est arrivé": return "pro_arrived";
    case "Prestation terminée":
    case "Compte validé": return "completed";
    case "Commande annulée": return "cancelled";
    case "Nouvel avis": return "review";
    case "Recharge réussie": return "payment";
    case "Vous êtes hors ligne": return "offline";
  }
  switch (record.target) {
    case "offer": return "new_request";
    case "reviews": return "review";
    case "recharge": return "payment";
    case "presence": return "offline";
    default: return "notification";
  }
}

/** Canaux créés par les apps (`EreaNotificationChannel`), un son chacun. */
export function androidChannel(sound: string): string {
  switch (sound) {
    // Sonnerie longue « appel entrant », canal créé par eREA Pro seulement.
    case "new_request": return "erea_incoming_requests_v2";
    case "pro_arrived": return "erea_arrivals_v2";
    case "accepted":
    case "completed":
    case "cancelled":
    case "expired": return "erea_order_updates_v2";
    default: return "erea_account_v2";
  }
}

/** Fichier de son iPhone (Library/Sounds), copié par l'app au démarrage. */
export function iosSound(sound: string): string {
  if (sound === "new_request") return "erea_new_request_ring.wav";
  if (sound === "offline") return "erea_expired.wav";
  return `erea_${sound}.wav`;
}

/** Alertes qui doivent passer le mode concentration de l'iPhone. */
export function urgent(sound: string): boolean {
  return sound === "new_request" || sound === "pro_arrived" || sound === "offline";
}

function safeBody(target: string | null | undefined): string {
  switch (target) {
    case "offer": return "Une demande proche de vous attend votre réponse.";
    case "presence": return "Ouvrez eREA Pro pour repasser en ligne.";
    default: return "Ouvrez eREA pour consulter la mise à jour.";
  }
}

function safeTitle(target: string | null | undefined): string {
  switch (target) {
    case "offer": return "Nouvelle demande de prestation";
    case "presence": return "Vous êtes hors ligne";
    case "order": return "Mise à jour de votre commande";
    case "kyc": return "Mise à jour de votre dossier";
    case "dispute": return "Mise à jour de votre dossier d’assistance";
    case "reviews": return "Nouvel avis reçu";
    case "profile": return "Mise à jour de votre compte";
    default: return "Notification eREA";
  }
}

function allowedTarget(
  type: string | null | undefined,
  rawId: string | null | undefined,
): string | null {
  const id = rawId ?? "";
  if ((type === "order" || type === "dispute") && isUuid(id)) {
    return type === "order" ? `/orders/${id}` : `/disputes/${id}`;
  }
  if (!id && ["profile", "kyc", "reviews"].includes(type ?? "")) {
    return `/${type}`;
  }
  return null;
}

async function removeInvalidToken(url: string, key: string, token: string): Promise<void> {
  const endpoint = new URL(`${url}/rest/v1/device_tokens`);
  endpoint.searchParams.set("token", `eq.${token}`);
  await fetch(endpoint, {
    method: "DELETE",
    headers: {
      apikey: key,
      Authorization: `Bearer ${key}`,
      Prefer: "return=minimal",
    },
  });
}

async function getAccessToken(serviceAccount: ServiceAccount): Promise<string> {
  if (cachedAccessToken && accessTokenExpiresAt > Date.now() + 60_000) {
    return cachedAccessToken;
  }

  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = base64Url(JSON.stringify({
    iss: serviceAccount.client_email,
    scope: FCM_SCOPE,
    aud: OAUTH_URL,
    iat: now,
    exp: now + 3600,
  }));
  const unsignedJwt = `${header}.${claims}`;
  const privateKeyPem = serviceAccount.private_key
    .replace("-----BEGIN PRIVATE KEY-----", "")
    .replace("-----END PRIVATE KEY-----", "")
    .replaceAll(/\s/g, "");
  const privateKeyBytes = Uint8Array.from(atob(privateKeyPem), (character) => character.charCodeAt(0));
  const privateKey = await crypto.subtle.importKey(
    "pkcs8",
    privateKeyBytes,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", privateKey, encoder.encode(unsignedJwt));
  const assertion = `${unsignedJwt}.${base64UrlBytes(new Uint8Array(signature))}`;

  const response = await fetch(OAUTH_URL, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!response.ok) throw new Error("google_oauth_failed");
  const result = await response.json() as { access_token?: string; expires_in?: number };
  if (!result.access_token) throw new Error("google_oauth_failed");

  cachedAccessToken = result.access_token;
  accessTokenExpiresAt = Date.now() + (result.expires_in ?? 3600) * 1000;
  return cachedAccessToken;
}

function base64Url(value: string): string {
  return base64UrlBytes(encoder.encode(value));
}

function base64UrlBytes(value: Uint8Array): string {
  let binary = "";
  for (const byte of value) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

function constantTimeEqual(left: string, right: string): boolean {
  const leftBytes = encoder.encode(left);
  const rightBytes = encoder.encode(right);
  let difference = leftBytes.length ^ rightBytes.length;
  const length = Math.max(leftBytes.length, rightBytes.length);
  for (let index = 0; index < length; index++) {
    difference |= (leftBytes[index] ?? 0) ^ (rightBytes[index] ?? 0);
  }
  return difference === 0;
}

function isUuid(value: string): boolean {
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
}

function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
