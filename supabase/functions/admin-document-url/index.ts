import { admin, HttpError, json, serve, user } from '../_shared/server.ts';
serve(async req=>{
  const {id,scoped}=await user(req); const {document_id,dispute_id,attachment_index}=await json(req);
  const {data:role}=await scoped.rpc('admin_access');
  if(!['super_admin','support'].includes(role)) throw new HttpError(403,'Une session administrateur avec double authentification est requise.');
  if(Boolean(document_id)===Boolean(dispute_id)) throw new HttpError(400,'Référence du document invalide.');
  let bucket:string, path:string, target:string, action:string, details:Record<string,unknown>;
  if(document_id){
    const {data:doc,error}=await admin.from('pro_documents').select('pro_id,object_path').eq('id',document_id).single();
    if(error||!doc) throw new HttpError(404,'Document introuvable.');
    if(typeof doc.object_path!=='string'||!doc.object_path.startsWith(`${doc.pro_id}/`)||doc.object_path.includes('..')) throw new HttpError(404,'Document introuvable.');
    bucket='kyc-documents'; path=doc.object_path; target=doc.pro_id; action='view_kyc_document'; details={document_id};
  }else{
    if(!Number.isInteger(attachment_index)||attachment_index<0||attachment_index>4) throw new HttpError(400,'Pièce jointe invalide.');
    const {data:dispute,error}=await admin.from('disputes').select('id,author_id,attachments').eq('id',dispute_id).single();
    if(error||!dispute) throw new HttpError(404,'Litige introuvable.');
    const selected=dispute.attachments?.[attachment_index];
    if(typeof selected!=='string'||!selected.startsWith(`${dispute.author_id}/`)) throw new HttpError(404,'Pièce jointe introuvable.');
    bucket='dispute-attachments'; path=selected; target=dispute.id; action='view_dispute_attachment'; details={attachment_index};
  }
  const audit=await admin.from('admin_audit_log').insert({actor_id:id,action,target_id:target,details});
  if(audit.error) throw new HttpError(500,'La consultation n’a pas pu être journalisée.');
  const {data,error:storageError}=await admin.storage.from(bucket).createSignedUrl(path,120);
  if(storageError) throw new HttpError(404,'Document indisponible.');
  return {url:data.signedUrl,expires_in:120};
});
