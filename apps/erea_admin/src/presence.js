// Fraîcheur de présence des pros, alignée sur `app_settings.presence_seconds`
// (le serveur met un pro hors ligne au-delà de ce délai sans signal).

/** Repli si le paramètre est illisible : même valeur que le serveur. */
export const DEFAULT_PRESENCE_MS = 180000;

export function heartbeatAge(heartbeatAt, now = Date.now()) {
  if (!heartbeatAt) return null;
  const time = new Date(heartbeatAt).getTime();
  return Number.isFinite(time) ? now - time : null;
}

export function isStale(heartbeatAt, presenceMs = DEFAULT_PRESENCE_MS, now = Date.now()) {
  const age = heartbeatAge(heartbeatAt, now);
  return age === null || age >= presenceMs;
}
