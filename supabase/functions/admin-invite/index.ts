import {admin,HttpError,json,serve,user} from '../_shared/server.ts';
serve(async req=>{
 const {id,scoped}=await user(req);const input=await json(req);const {data:role}=await scoped.rpc('admin_access');
 if(role!=='super_admin')throw new HttpError(403,'Accès super administrateur requis.');
 if(!['super_admin','support','finance','read_only'].includes(input.admin_role)||typeof input.email!=='string'||input.email.length>254||!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(input.email)||String(input.reason??'').trim().length<3)throw new HttpError(400,'Vérifiez l’email, le rôle et la justification.');
 const origin=Deno.env.get('ADMIN_URL');if(!origin)throw new HttpError(503,'Les invitations sont disponibles après configuration de l’adresse de la console.');
 const {data,error}=await admin.auth.admin.inviteUserByEmail(input.email,{redirectTo:origin});
 if(error)throw new HttpError(400,'L’invitation n’a pas pu être envoyée. Vérifiez le compte existant.');
 const profile=await admin.from('profiles').update({role:'admin'}).eq('id',data.user.id);if(profile.error)throw new HttpError(500,'Le profil administrateur doit être vérifié.');
 const membership=await admin.from('admin_memberships').insert({user_id:data.user.id,admin_role:input.admin_role});if(membership.error)throw new HttpError(500,'L’accès doit être vérifié par le support.');
 const audit=await admin.from('admin_audit_log').insert({actor_id:id,action:'invite_admin',target_id:data.user.id,justification:input.reason,details:{admin_role:input.admin_role}});if(audit.error)throw new HttpError(500,'La journalisation doit être vérifiée.');
 return {invited:true};
});
