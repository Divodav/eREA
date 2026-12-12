import { admin, HttpError, rpc, serve, user } from '../_shared/server.ts';

const PORTAL_URL = 'https://erea-app.com/espace-pro';
const HANDOFF_LIFETIME_MS = 90_000;

function base64Url(bytes: Uint8Array) {
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

async function sha256Hex(value: string) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, '0')).join('');
}

serve(async req => {
  const { id } = await user(req);
  const { data: profile, error: profileError } = await admin
    .from('profiles')
    .select('role,is_suspended,deleted_at')
    .eq('id', id)
    .maybeSingle();
  if (profileError) throw new HttpError(503, 'Votre compte ne peut pas être vérifié.');
  if (profile?.role !== 'pro' || profile.is_suspended || profile.deleted_at) {
    throw new HttpError(403, 'Cet accès est réservé à un compte professionnel actif.');
  }

  const { data: authResult, error: authError } = await admin.auth.admin.getUserById(id);
  if (authError || !authResult.user?.email) {
    throw new HttpError(409, 'Aucune adresse de compte vérifiée n’est disponible.');
  }

  // Supabase génère un OTP magic-link que nous échangeons côté serveur. Son
  // hash ne quitte jamais l'Edge Function ni la table privée.
  const { data: link, error: linkError } = await admin.auth.admin.generateLink({
    type: 'magiclink',
    email: authResult.user.email,
    options: { redirectTo: PORTAL_URL },
  });
  const otpHash = link?.properties?.hashed_token;
  if (linkError || !otpHash) {
    throw new HttpError(503, 'Le transfert sécurisé vers le site n’a pas pu être préparé.');
  }

  const code = base64Url(crypto.getRandomValues(new Uint8Array(32)));
  const codeHash = await sha256Hex(code);
  const { error: issueError } = await admin.rpc('issue_pro_wallet_handoff', {
    p_pro: id,
    p_code_hash: codeHash,
    p_otp_hash: otpHash,
    p_expires_at: new Date(Date.now() + HANDOFF_LIFETIME_MS).toISOString(),
  });
  if (issueError) throw new HttpError(503, 'Le transfert sécurisé vers le site n’a pas pu être préparé.');

  return { url: `${PORTAL_URL}#pro_handoff=${encodeURIComponent(code)}` };
});
