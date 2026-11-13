import { admin, HttpError, serve, user } from '../_shared/server.ts';

serve(async (req) => {
  const { id, scoped } = await user(req);
  const { error } = await scoped.rpc('request_account_deletion');
  if (error) throw new HttpError(409, error.message);

  // Le soft delete efface les identifiants Auth tout en conservant l'UUID
  // requis par les écritures comptables immuables.
  const { error: deletionError } = await admin.auth.admin.deleteUser(id, true);
  if (!deletionError) return { deleted: true, pending: false };

  // La demande reste enregistrée si Auth refuse la suppression (par exemple
  // si des objets Storage appartiennent encore à l'utilisateur).
  const { error: banError } = await admin.auth.admin.updateUserById(id, {
    ban_duration: '876000h',
    user_metadata: { full_name: 'Compte supprimé', phone_number: null },
  });
  if (banError) {
    throw new HttpError(500, 'La suppression du compte doit être vérifiée par le support.');
  }
  console.error('auth_soft_delete_pending', id);
  return { deleted: false, pending: true };
});
