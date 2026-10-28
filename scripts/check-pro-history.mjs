import fs from 'node:fs';
import {createRequire} from 'node:module';

const {createClient}=createRequire(import.meta.url)('../apps/erea_admin/node_modules/@supabase/supabase-js');
const cfg=JSON.parse(fs.readFileSync('.local/dev-public.json','utf8'));
const accounts=JSON.parse(fs.readFileSync('.local/qa-accounts.json','utf8'));
if(cfg.SUPABASE_URL!=='https://utwfnobtrmwrdhfglpis.supabase.co')throw Error('DEV only.');
const make=()=>createClient(cfg.SUPABASE_URL,cfg.SUPABASE_PUBLISHABLE_KEY,{auth:{persistSession:false,autoRefreshToken:false}});

const pro=make();
const proAccount=accounts.find(account=>account.role==='pro');
let result=await pro.auth.signInWithPassword({email:proAccount.email,password:proAccount.password});
if(result.error)throw result.error;
const args={p_type:null,p_status:null,p_offset:0,p_limit:50};
result=await pro.rpc('pro_transaction_history',args);
if(result.error)throw result.error;
const all=result.data;
if(!Array.isArray(all)||!all.some(row=>row.transaction_type==='commission_deduction'))throw Error('Commission absente de l’historique Pro.');
if(all.some(row=>row.pro_id&&row.pro_id!==proAccount.id))throw Error('Transaction tierce exposée.');
const successful=await pro.rpc('pro_transaction_history',{...args,p_status:'success'});
if(successful.error||successful.data.some(row=>row.status!=='success'))throw Error('Filtre de statut invalide.');
const commission=await pro.rpc('pro_transaction_history',{...args,p_type:'commission_deduction'});
if(commission.error||commission.data.some(row=>row.transaction_type!=='commission_deduction'))throw Error('Filtre de type invalide.');
const page=await pro.rpc('pro_transaction_history',{...args,p_limit:1});
if(page.error||page.data.length!==1)throw Error('Pagination invalide.');
const invalid=await pro.rpc('pro_transaction_history',{...args,p_limit:101});
if(!invalid.error)throw Error('Pagination excessive acceptée.');
await pro.auth.signOut();

const client=make();
const clientAccount=accounts.find(account=>account.role==='client');
result=await client.auth.signInWithPassword({email:clientAccount.email,password:clientAccount.password});
if(result.error)throw result.error;
const foreign=await client.rpc('pro_transaction_history',args);
if(foreign.error||foreign.data.length!==0)throw Error('Un Client a reçu des transactions Pro.');
await client.auth.signOut();

console.log(JSON.stringify({pro_rows:all.length,commission_rows:commission.data.length,status_filter:true,pagination:true,client_rows:foreign.data.length}));
