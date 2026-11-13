import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const {createClient}=createRequire(import.meta.url)('../apps/erea_admin/node_modules/@supabase/supabase-js');
const config=JSON.parse(fs.readFileSync('.local/dev-server.json','utf8'));
if(config.url!=='https://uxqrnhyvynjsrggkaldl.supabase.co') throw Error('DEV only.');
const backup=fs.readFileSync('.rebuild-backup/LATEST','utf8').trim();
const db=createClient(config.url,config.service,{auth:{persistSession:false}});
const {data:buckets,error}=await db.storage.listBuckets(); if(error) throw error;
for(const bucket of buckets){
 const files=[];
 async function walk(prefix=''){
  let offset=0;
  while(true){ const {data,error}=await db.storage.from(bucket.id).list(prefix,{limit:100,offset}); if(error)throw error;
   for(const item of data){const name=prefix?`${prefix}/${item.name}`:item.name;if(!item.id)await walk(name);else files.push(name);}
   if(data.length<100)break;offset+=100;
  }
 }
 await walk();
 for(const name of files){
  const {data,error}=await db.storage.from(bucket.id).download(name);if(error)throw error;
  const dest=path.resolve(backup,'storage',bucket.id,...name.split('/'));
  if(!dest.startsWith(path.resolve(backup,'storage')+path.sep))throw Error('Invalid storage path.');
  fs.mkdirSync(path.dirname(dest),{recursive:true});fs.writeFileSync(dest,Buffer.from(await data.arrayBuffer()));
 }
 if(files.length){const {error}=await db.storage.from(bucket.id).remove(files);if(error)throw error;}
 const {error:deleteError}=await db.storage.deleteBucket(bucket.id);if(deleteError)throw deleteError;
 console.log(`Archived and removed DEV storage bucket ${bucket.id}: ${files.length} files.`);
}
