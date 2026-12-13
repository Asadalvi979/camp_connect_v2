// Read-only operator evidence for the guarded synthetic workspace. Never output a
// Storage key, document, account field or submission payload.
import postgres from 'postgres';
import {localTarget} from './local-target.mjs';
const cfg=await localTarget();
const sql=postgres(cfg.DB_URL,{max:1,prepare:false,onnotice(){}});
try{
  const rows=await sql`select f.operation, f.created_at, f.state,
    exists(select from storage.objects o where o.bucket_id='academic-files' and o.name=f.object_key) as object,
    exists(select from campus_private.academic_resources r where r.current_file=f.id) as association,
    exists(select from public.campus_records p where p.collection='resources' and p.id=f.operation::text) as resource,
    exists(select from public.campus_records p where p.collection='draftReceipts' and p.id=f.operation::text) as receipt
    from campus_private.academic_files f order by created_at,operation`;
  for(const r of rows)console.log(r.created_at.toISOString(),r.operation,r.state,JSON.stringify([r.object,r.association,r.resource,r.receipt]));
  console.log('Read-only outcome inventory',rows.length);
}finally{await sql.end();}
