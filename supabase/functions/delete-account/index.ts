import { admin, HttpError, serve, user } from '../_shared/server.ts';
serve(async req=>{
  const {id,scoped}=await user(req);
  const {error}=await scoped.rpc('request_account_deletion');
  if(error) {
    if(error.code==='42501') throw new HttpError(403,'La demande n’est pas autorisée pour ce compte.');
    throw new HttpError(409,'La suppression n’a pas pu être demandée. Réessayez ou contactez le support.');
  }
  // Keep the auth FK for immutable accounting, ban access and remove identifying metadata.
  const {error:banError}=await admin.auth.admin.updateUserById(id,{ban_duration:'876000h',user_metadata:{full_name:'Compte supprimé',phone_number:null}});
  if(banError) throw new HttpError(500,'La désactivation du compte doit être vérifiée par le support.');
  return {deleted:true};
});
