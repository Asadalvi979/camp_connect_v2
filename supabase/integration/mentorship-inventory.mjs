// Aggregate-only inventory on the generated synthetic stack before cutover.
import postgres from 'postgres';
import {localTarget} from './local-target.mjs';
const cfg=await localTarget(), sql=postgres(cfg.DB_URL,{max:1,onnotice(){}});
try {
  const rows=await sql`select case when data->>'status' in ('Pending','Accepted','Rejected','Cancelled','Completed','Ended') then data->>'status' else 'unrecognized' end as state,
    count(*)::int as count from public.campus_records where collection='mentorshipRequests' group by 1 order by 1`;
  console.log('Synthetic legacy status inventory',JSON.stringify(rows));
} finally {await sql.end();}
