import { can, canRead } from './capabilities.js';

export { can, canRead };

const hasForeignCurrency = (value) => {
  const patterns = [
    /(?:currency|active_currency)["'\s:=]+["']?([A-Z]{3})/i,
    /\b([A-Z]{3})\b\s*[-+]?\d/,
    /\d[\d\s.,]*\s*\b([A-Z]{3})\b/,
  ];
  if (patterns.some((pattern) => {
    const code = value.match(pattern)?.[1];
    return code && code !== 'CDF';
  })) return true;
  return /(?:[$€£]|\b[A-Z]{2}\$)\s*[-+]?\d/.test(value);
};

const DAY = 86400;
const HOUR = 3600;
const MINUTE = 60;

export const money = (value, currency = 'CDF') => {
  if (currency !== 'CDF') return 'À rapprocher';
  const amount = new Intl.NumberFormat('fr-CD', {
    maximumFractionDigits: 0,
  }).format(Number(value ?? 0));
  return `${amount} CDF`;
};

export function sanitizeCurrencyHistory(value) {
  if (Array.isArray(value)) return value.map(sanitizeCurrencyHistory);
  if (value && typeof value === 'object') {
    const currency = value.currency ?? value.active_currency;
    if (currency != null && currency !== 'CDF') {
      return { note: 'Opération antérieure à rapprocher' };
    }
    return Object.fromEntries(
      Object.entries(value)
        .filter(([key]) => {
          const code = key.match(/_([a-z]{3})$/i)?.[1]?.toUpperCase();
          return !code || code === 'CDF';
        })
        .map(([key, entry]) => [key, sanitizeCurrencyHistory(entry)])
    );
  }
  if (typeof value === 'string') {
    return hasForeignCurrency(value) ? 'devise antérieure' : value;
  }
  return value;
}

export const number = (value) =>
  new Intl.NumberFormat('fr-FR', { maximumFractionDigits: 2 }).format(Number(value ?? 0));

export const date = (value) =>
  value
    ? new Intl.DateTimeFormat('fr-FR', {
        dateStyle: 'short',
        timeStyle: 'short',
        timeZone: 'Africa/Kinshasa',
      }).format(new Date(value))
    : '—';

export const dateOnly = (value) =>
  value
    ? new Intl.DateTimeFormat('fr-FR', {
        dateStyle: 'medium',
        timeZone: 'Africa/Kinshasa',
      }).format(new Date(value))
    : '—';

export const timeOnly = (value) =>
  value
    ? new Intl.DateTimeFormat('fr-FR', {
        timeStyle: 'short',
        timeZone: 'Africa/Kinshasa',
      }).format(new Date(value))
    : '—';

export function ageSeconds(value, now = Date.now()) {
  if (!value) return null;
  const then = new Date(value).getTime();
  if (Number.isNaN(then)) return null;
  return Math.max(0, Math.round((now - then) / 1000));
}

/** « 12 min », « 3 h 05 », « 2 j 4 h ». */
export function durationFR(seconds) {
  if (seconds === null || seconds === undefined) return '—';
  if (seconds < MINUTE) return 'à l’instant';
  if (seconds < HOUR) return `${Math.floor(seconds / MINUTE)} min`;
  if (seconds < DAY) {
    const hours = Math.floor(seconds / HOUR);
    const minutes = Math.floor((seconds % HOUR) / MINUTE);
    return minutes ? `${hours} h ${String(minutes).padStart(2, '0')}` : `${hours} h`;
  }
  const days = Math.floor(seconds / DAY);
  const hours = Math.floor((seconds % DAY) / HOUR);
  return hours ? `${days} j ${hours} h` : `${days} j`;
}

export function relativeTime(value, now = Date.now()) {
  const seconds = ageSeconds(value, now);
  if (seconds === null) return '—';
  if (seconds < 45) return 'à l’instant';
  return `il y a ${durationFR(seconds)}`;
}

/**
 * État d'un dossier par rapport à son délai cible.
 * `ratio` > 1 signifie que le délai est dépassé.
 */
export function slaInfo(value, slaSeconds, now = Date.now()) {
  const age = ageSeconds(value, now);
  if (age === null || !slaSeconds) return { age, ratio: 0, state: 'none', label: '—' };
  const ratio = age / slaSeconds;
  const state = ratio >= 1 ? 'breach' : ratio >= 0.75 ? 'warn' : 'ok';
  return { age, ratio, state, label: durationFR(age) };
}

export function initials(name) {
  const parts = String(name ?? '')
    .replace(/[^\p{L}\p{N}\s-]/gu, ' ')
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (!parts.length) return '?';
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
  return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
}

/** Masquage des données personnelles pour le rôle lecture seule. */
export function maskName(name) {
  const value = String(name ?? '').trim();
  if (!value) return 'Compte';
  if (value.includes('•')) return value;
  return value
    .split(/\s+/)
    .map((part) => `${part[0]}${'•'.repeat(Math.min(Math.max(part.length - 1, 2), 8))}`)
    .join(' ');
}

export function maskPhone(phone) {
  const value = String(phone ?? '').replace(/\s+/g, '');
  if (!value) return '—';
  if (value.includes('•')) return value;
  return value.length <= 4 ? '••••' : `${'•'.repeat(Math.max(4, value.length - 2))}${value.slice(-2)}`;
}

export function maskCoord(value) {
  if (value === null || value === undefined || value === '') return '—';
  const numeric = Number(value);
  if (!Number.isFinite(numeric)) return '—';
  return numeric.toFixed(2);
}

export function formatPhone(phone) {
  const value = String(phone ?? '').trim();
  const match = value.replace(/\s+/g, '').match(/^\+?243(\d{9})$/);
  if (!match) return value || '—';
  const digits = match[1];
  return `+243 ${digits.slice(0, 2)} ${digits.slice(2, 5)} ${digits.slice(5)}`;
}

export function percent(value, digits = 0) {
  return `${(Number(value ?? 0) * 100).toFixed(digits)} %`;
}

export function csvContent(rows, columns) {
  const escape = (value) =>
    '"' +
    String(value ?? '')
      .replace(/^[\s]*[=+@\-]/, "'$&")
      .replace(/^[\t\r]/, "'$&")
      .replaceAll('"', '""') +
    '"';
  return (
    '\ufeff' +
    [
      columns.map((c) => escape(c.label)).join(';'),
      ...rows.map((row) => columns.map((c) => escape(row[c.key])).join(';')),
    ].join('\r\n')
  );
}
