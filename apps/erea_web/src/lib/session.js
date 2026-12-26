// Session du portail Pro, sans dépendance React : testée par `npm test`.

export const SESSION_EXPIRED = 'Votre session a expiré. Reconnectez-vous pour continuer.';
export const RECHARGE_NOT_SENT =
  'Votre session a expiré. Cette recharge n’a pas été envoyée et rien n’a été débité. Reconnectez-vous puis recommencez.';

/** Le serveur contrôle la session en premier : sur un 401, rien n'est parti. */
export function isUnauthorized(error) {
  return error?.context?.status === 401;
}

function failOnNetwork(error) {
  // Panne passagère : la session n'est pas perdue, il ne faut pas déconnecter.
  if (error?.name === 'AuthRetryableFetchError') throw error;
}

/**
 * Session utilisable, ou null s'il faut se reconnecter.
 * Constaté sur Safari iPhone : le navigateur peut perdre la session enregistrée
 * alors que la page reste ouverte. `known` est celle que la page a en mémoire ;
 * Supabase la revérifie, donc une session révoquée reste refusée.
 */
export async function activeSession(auth, known) {
  const { data, error } = await auth.getSession();
  if (data?.session) return data.session;
  failOnNetwork(error);
  if (!known?.access_token || !known?.refresh_token) return null;
  const restored = await auth.setSession({
    access_token: known.access_token,
    refresh_token: known.refresh_token,
  });
  failOnNetwork(restored.error);
  return restored.error ? null : restored.data?.session ?? null;
}
