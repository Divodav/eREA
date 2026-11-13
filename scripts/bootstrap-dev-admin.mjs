import fs from 'node:fs';
import crypto from 'node:crypto';
import {createRequire} from 'node:module';
const {createClient}=createRequire(import.meta.url)('../apps/erea_admin/node_modules/@supabase/supabase-js');
const config=JSON.parse(fs.readFileSync('.local/dev-server.json','utf8'));
if(config.url!=='https://uxqrnhyvynjsrggkaldl.supabase.co')throw Error('DEV only.');
const db=createClient(config.url,config.service,{auth:{persistSession:false}});
const file='.local/dev-admin.json';
let account=fs.existsSync(file)?JSON.parse(fs.readFileSync(file,'utf8')):{email:'admin.dev@erea.local',password:crypto.randomBytes(24).toString('base64url')};
const {data:users,error}=await db.auth.admin.listUsers();if(error)throw error;
let user=users.users.find(u=>u.email===account.email);
if(!user){const result=await db.auth.admin.createUser({email:account.email,password:account.password,email_confirm:true,user_metadata:{full_name:'Administrateur DEV eREA'}});if(result.error)throw result.error;user=result.data.user;}
account.id=user.id;
const result=await db.from('profiles').update({role:'admin'}).eq('id',user.id);if(result.error)throw result.error;
const membership=await db.from('admin_memberships').upsert({user_id:user.id,admin_role:'super_admin',is_active:true});if(membership.error)throw membership.error;
fs.writeFileSync(file,JSON.stringify(account,null,2));
fs.writeFileSync('.local/dev-admin-access.txt',`eREA Admin DEV\nEmail : ${account.email}\nMot de passe initial : ${account.password}\nLa double authentification doit être configurée à la première connexion.\n`);
console.log('DEV administrator created; credentials saved privately in .local/dev-admin-access.txt. No email sent.');
