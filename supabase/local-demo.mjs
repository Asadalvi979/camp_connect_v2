import { fixtureAccount } from './integration/synthetic-account.mjs';
import postgres from 'postgres';
import { fixturePassword, localTarget } from './integration/local-target.mjs';
import { seedCampus,people } from './demo-fixtures.mjs';
import { configureDatabase } from './functions/campus/database.mjs';
import { connectionFor } from './functions/campus/postgres.mjs';

const cfg = await localTarget();
const password = await fixturePassword();
const sql = postgres(cfg.DB_URL, { max: 1, prepare: false, connect_timeout: 5 });
try {
  // Provision and authenticate the synthetic Auth users before the domain transaction.
  // The Auth service cannot see users created in an uncommitted SQL transaction.
  const sessions=new Map();
  if(!(await sql`select 1 from public.campus_records where collection='demoSeeds' and id='supabase-v1'`).length){
    for(const p of people){
      const headers={apikey:cfg.SERVICE_ROLE_KEY,Authorization:'Bearer '+cfg.SERVICE_ROLE_KEY,'Content-Type':'application/json'};
      const url=new URL('/auth/v1/admin/users',cfg.API_URL);
      const existing=await fetch(new URL(url.pathname+'/'+p.uid,url),{headers,redirect:'error'});
      if(existing.status===404){
        const made=await fetch(url,{method:'POST',headers,redirect:'error',body:JSON.stringify({id:p.uid,email:p.email,password,email_confirm:true,app_metadata:p.admin?{admin:true}:{}})});
        if(!made.ok)throw Error('Could not provision local demo identity');await made.body?.cancel();
      }else if(!existing.ok || (await existing.json()).email!==p.email)throw Error('Local demo identity mismatch');
      const login=await fetch(new URL('/auth/v1/token?grant_type=password',cfg.API_URL),{method:'POST',redirect:'error',headers:{apikey:cfg.PUBLISHABLE_KEY,'Content-Type':'application/json'},body:JSON.stringify({email:p.email,password})});
      if(!login.ok)throw Error('Could not authenticate local demo identity');
      const token=(await login.json()).access_token;
      sessions.set(p.uid,JSON.parse(Buffer.from(token.split('.')[1],'base64url')).session_id);
    }
  }
  const created = await sql.begin(async (tx) => {
    await tx`select pg_advisory_xact_lock(13832295)`;
    const connection = connectionFor(tx);
    configureDatabase({ ...connection, transaction: (run) => run(connection) });
    return seedCampus(async (p) => {
      await fixtureAccount(connection.query,{uid:p.uid,role:p.admin?'Admin':p.category,status:p.status,cms:p.cmsId,details:{name:p.name}});
      return sessions.get(p.uid);
    });
  });
  console.log(created ? 'Local demo ready.' : 'Local demo already exists. Your changes are preserved.');
} catch (error) {
  console.error('Disposable demo seeding failed.', error.name);
  process.exitCode = 1;
} finally {
  await sql.end();
}
