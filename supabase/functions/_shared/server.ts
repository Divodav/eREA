import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';

export const url = Deno.env.get('SUPABASE_URL')!;
export const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, { auth: { persistSession: false, autoRefreshToken: false } });
export class HttpError extends Error { constructor(public status: number, message: string) { super(message); } }
export async function user(req: Request) {
  const token = req.headers.get('authorization')?.replace(/^Bearer\s+/i, '');
  if (!token) throw new HttpError(401, 'Connectez-vous pour continuer.');
  const { data, error } = await admin.auth.getUser(token);
  if (error || !data.user) throw new HttpError(401, 'Votre session a expiré. Reconnectez-vous.');
  const scoped = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, { global: { headers: { Authorization: `Bearer ${token}` } }, auth: { persistSession: false } });
  return { id: data.user.id, scoped, token };
}
export async function json(req: Request) {
  if (Number(req.headers.get('content-length')) > 16384) throw new HttpError(413, 'Requête trop volumineuse.');
  const reader = req.body?.getReader();
  if (!reader) return {};
  const chunks: Uint8Array[] = []; let size = 0;
  while (true) { const { done, value } = await reader.read(); if (done) break; size += value.length;
    if (size > 16384) { await reader.cancel(); throw new HttpError(413, 'Requête trop volumineuse.'); } chunks.push(value); }
  const combined = new Uint8Array(size); let offset = 0;
  for (const chunk of chunks) { combined.set(chunk, offset); offset += chunk.length; }
  try { return JSON.parse(new TextDecoder().decode(combined)); } catch { throw new HttpError(400, 'Requête JSON invalide.'); }
}
export async function rpc(name: string, args: Record<string, unknown>) {
  const { data, error } = await admin.rpc(name, args);
  if (error) throw new HttpError(error.code === '42501' ? 403 : 400, error.message);
  return data;
}
export function serve(handler: (req: Request) => Promise<unknown>) {
  Deno.serve(async req => {
    const origin = req.headers.get('origin');
    const allowed = new Set(
      (Deno.env.get('ALLOWED_ORIGINS') ?? 'http://localhost:3000,http://127.0.0.1:3000,http://localhost:4173,http://127.0.0.1:4173,https://admin.erea-app.com,https://www.admin.erea-app.com')
        .split(',')
        .map(origin => origin.trim())
        .filter(Boolean),
    );
    // The separately hosted Pro portal calls only the authenticated recharge
    // endpoints from the first-party eREA website.
    allowed.add('https://erea-app.com');
    allowed.add('https://www.erea-app.com');
    const headers: Record<string, string> = { 'Content-Type': 'application/json', 'Vary': 'Origin', 'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info', 'Access-Control-Allow-Methods': 'POST, OPTIONS' };
    if (origin && allowed.has(origin)) headers['Access-Control-Allow-Origin'] = origin;
    if (origin && !allowed.has(origin)) return new Response(JSON.stringify({ error: 'Origine refusée.' }), { status: 403, headers });
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers });
    if (req.method !== 'POST') return new Response(JSON.stringify({ error: 'Méthode refusée.' }), { status: 405, headers });
    try { return new Response(JSON.stringify(await handler(req)), { status: 200, headers }); }
    catch (e) { const error = e as Error; console.error(error.name, error.message);
      return new Response(JSON.stringify({ error: e instanceof HttpError ? error.message : 'Le service est momentanément indisponible.' }), { status: e instanceof HttpError ? e.status : 500, headers }); }
  });
}
export async function request(endpoint: string, options: RequestInit) {
  const response = await fetch(endpoint, { ...options, signal: AbortSignal.timeout(12000) });
  if (!response.ok) throw new HttpError(502, 'Le service externe ne répond pas. Nous vérifions votre demande.');
  return response.json();
}
