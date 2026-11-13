import fs from 'node:fs';
import {createRequire} from 'node:module';
const {createClient}=createRequire(import.meta.url)('../apps/erea_admin/node_modules/@supabase/supabase-js');
const cfg=JSON.parse(fs.readFileSync('.local/dev-server.json','utf8'));
const acc=JSON.parse(fs.readFileSync('.local/dev-admin.json','utf8'));
if(cfg.url!=='https://uxqrnhyvynjsrggkaldl.supabase.co')throw Error('DEV only.');
const db=createClient(cfg.url,cfg.service,{auth:{persistSession:false}});
for(const uri of ['http://127.0.0.1:3000','erea-client://auth-callback','erea-pro://auth-callback']){
 const result=await db.auth.admin.generateLink({type:'recovery',email:acc.email,options:{redirectTo:uri}});
 if(result.error)throw result.error;
 const actual=new URL(result.data.properties.action_link).searchParams.get('redirect_to');
 console.log(JSON.stringify({requested:uri,accepted:actual===uri}));
}
