export const money = (value, currency = 'USD') => new Intl.NumberFormat('fr-CD', {style:'currency', currency, maximumFractionDigits:currency === 'CDF' ? 0 : 2}).format(Number(value ?? 0));
export const date = value => value ? new Intl.DateTimeFormat('fr-FR', {dateStyle:'short', timeStyle:'short', timeZone:'Africa/Kinshasa'}).format(new Date(value)) : '—';
export function can(role, capability) {
  return role === 'super_admin' || (capability === 'support' && role === 'support') || (capability === 'finance' && role === 'finance');
}
export function canRead(role, section) {
  if (!['super_admin','support','finance','read_only'].includes(role)) return false;
  if (['finance','transactions','recharges','debts'].includes(section)) return ['super_admin','finance','read_only'].includes(role);
  if (['admins','audit'].includes(section)) return ['super_admin','read_only'].includes(role);
  if (['kyc','disputes'].includes(section)) return ['super_admin','support','read_only'].includes(role);
  return true;
}
export function csvContent(rows, columns) {
  const escape = value => '"' + String(value ?? '').replace(/^[\s]*[=+@\-]/, "'$&").replace(/^[\t\r]/, "'$&").replaceAll('"','""') + '"';
  return '\ufeff' + [columns.map(c => escape(c.label)).join(';'), ...rows.map(row => columns.map(c => escape(row[c.key])).join(';'))].join('\r\n');
}
