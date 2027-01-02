import { admin, HttpError, serve, user } from '../_shared/server.ts';

// Dossiers de fichiers propres à l'utilisateur : <bucket>/<id utilisateur>/…
// Les pièces jointes des litiges restent avec le litige.
const USER_BUCKETS = ['avatars', 'salons', 'kyc-documents'];

/** Chemins de tous les fichiers sous `folder`, sous-dossiers compris. */
async function filesUnder(bucket: string, folder: string): Promise<string[]> {
  const paths: string[] = [];
  for (let offset = 0; ; offset += 100) {
    const { data, error } = await admin.storage.from(bucket).list(folder, { limit: 100, offset });
    if (error) throw error;
    for (const entry of data ?? []) {
      const path = `${folder}/${entry.name}`;
      // Un dossier n'a pas d'identifiant dans la réponse de Storage.
      if (entry.id) paths.push(path);
      else paths.push(...await filesUnder(bucket, path));
    }
    if (!data || data.length < 100) return paths;
  }
}

serve(async req => {
  const { id, scoped } = await user(req);

  // Une première tentative a pu s'arrêter après l'effacement du profil : on
  // reprend alors la fin de la suppression au lieu de refuser la demande.
  const { data: started, error: lookupError } = await admin
    .from('account_deletion_requests').select('user_id').eq('user_id', id).maybeSingle();
  if (lookupError) throw new HttpError(500, 'La suppression n’a pas pu être vérifiée. Réessayez.');

  if (!started) {
    const { error } = await scoped.rpc('request_account_deletion');
    if (error) {
      if (error.code === '42501') throw new HttpError(403, 'La demande n’est pas autorisée pour ce compte.');
      // P0001 : message métier écrit par eREA, utile à la personne.
      if (error.code === 'P0001' && error.message) throw new HttpError(409, error.message);
      throw new HttpError(409, 'La suppression n’a pas pu être demandée. Réessayez ou contactez le support.');
    }
  }

  for (const bucket of USER_BUCKETS) {
    try {
      const paths = await filesUnder(bucket, id);
      for (let i = 0; i < paths.length; i += 100) {
        const { error } = await admin.storage.from(bucket).remove(paths.slice(i, i + 100));
        if (error) throw error;
      }
    } catch {
      throw new HttpError(500, 'La suppression n’est pas terminée. Réessayez.');
    }
  }

  // Suppression « soft » : Supabase Auth efface l'e-mail, le téléphone, le mot
  // de passe et les identités Google/Apple, ferme les sessions, et garde une
  // ligne anonyme pour les écritures comptables qui y font référence.
  const { error: authError } = await admin.auth.admin.deleteUser(id, true);
  if (authError) throw new HttpError(500, 'La suppression n’est pas terminée. Réessayez.');
  return { deleted: true };
});
