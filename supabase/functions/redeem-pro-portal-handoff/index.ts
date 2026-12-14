import { admin, HttpError, json, rpc, serve } from '../_shared/server.ts';

async function sha256Hex(value: string) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, '0')).join('');
}

serve(async req => {
  const origin = req.headers.get('origin');
  if (origin !== 'https://erea-app.com' && origin !== 'https://www.erea-app.com') {
    throw new HttpError(403, 'Origine refusée.');
  }
  const input = await json(req);
  const code = String(input.code ?? '');
  if (!/^[A-Za-z0-9_-]{43}$/.test(code)) {
    throw new HttpError(401, 'Ce transfert est invalide ou a expiré.');
  }

  const otpHash = await rpc('consume_pro_wallet_handoff', {
    p_code_hash: await sha256Hex(code),
  });
  if (typeof otpHash !== 'string' || otpHash.length < 20) {
    throw new HttpError(401, 'Ce transfert est invalide ou a expiré.');
  }

  const { data, error } = await admin.auth.verifyOtp({
    token_hash: otpHash,
    type: 'magiclink',
  });
  if (error || !data.session || !data.user) {
    throw new HttpError(401, 'Ce transfert a expiré. Retournez dans eREA Pro et réessayez.');
  }
  const { data: profile, error: profileError } = await admin
    .from('profiles')
    .select('role,is_suspended,deleted_at')
    .eq('id', data.user.id)
    .maybeSingle();
  if (profileError || profile?.role !== 'pro' || profile.is_suspended || profile.deleted_at) {
    throw new HttpError(403, 'Ce compte professionnel ne peut pas accéder au portail.');
  }

  // Les deux jetons ne sont rendus qu'au navigateur qui possède le code
  // éphémère, déjà consommé. Ils ne sont jamais placés dans l'URL.
  return {
    access_token: data.session.access_token,
    refresh_token: data.session.refresh_token,
  };
});
