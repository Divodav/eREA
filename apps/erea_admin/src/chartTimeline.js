const KINSHASA_TIME_ZONE = 'Africa/Kinshasa';
const DATE_KEY = /^\d{4}-\d{2}-\d{2}$/;

/** Clé de date (AAAA-MM-JJ) dans le fuseau d'exploitation de Kinshasa. */
export function kinshasaDateKey(date = new Date()) {
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: KINSHASA_TIME_ZONE,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(date);
}

/**
 * Construit une série continue sur `days` jours (fuseau Kinshasa).
 *
 * L'API ne renvoie que les journées ayant des commandes ; ce module complète
 * les journées manquantes à zéro afin que le graphique couvre réellement la
 * période sélectionnée (7/30 jours).
 */
export function buildTimeline(rows = [], days = 7, today = new Date()) {
  const byDay = new Map();
  for (const row of Array.isArray(rows) ? rows : []) {
    const key = String(row?.day ?? '').slice(0, 10);
    if (!DATE_KEY.test(key)) continue;
    const total = Number(row?.total ?? 0) || 0;
    const completed = Number(row?.completed ?? 0) || 0;
    const current = byDay.get(key);
    byDay.set(key, {
      total: (current?.total ?? 0) + total,
      completed: (current?.completed ?? 0) + completed,
    });
  }

  const count = Math.min(Math.max(Math.trunc(Number(days)) || 7, 1), 30);
  const anchor = new Date(`${kinshasaDateKey(today)}T12:00:00Z`);
  const timeline = [];

  for (let index = count - 1; index >= 0; index -= 1) {
    const date = new Date(anchor);
    date.setUTCDate(anchor.getUTCDate() - index);
    const key = date.toISOString().slice(0, 10);
    const value = byDay.get(key);
    timeline.push({
      day: key,
      total: value?.total ?? 0,
      completed: value?.completed ?? 0,
    });
  }

  return timeline;
}
