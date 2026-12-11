import { fixtureAccount } from './integration/synthetic-account.mjs';
import postgres from 'postgres';
import { fixturePassword, localTarget } from './integration/local-target.mjs';
import { seedCampus } from './demo-fixtures.mjs';
import { configureDatabase } from './functions/campus/database.mjs';
import { connectionFor } from './functions/campus/postgres.mjs';

const cfg = await localTarget();
const password = await fixturePassword();
const sql = postgres(cfg.DB_URL, { max: 1, prepare: false, connect_timeout: 5 });
try {
  const created = await sql.begin(async (tx) => {
    await tx`select pg_advisory_xact_lock(13832295)`;
    const connection = connectionFor(tx);
    configureDatabase({ ...connection, transaction: (run) => run(connection) });
    return seedCampus(async (p) => {
      const metadata = { provider: 'email', providers: ['email'], ...(p.admin ? { admin: true } : {}) };
      await tx`insert into auth.users (
        instance_id,id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,
        raw_user_meta_data,created_at,updated_at,confirmation_token,recovery_token,email_change,email_change_token_new
      ) values ('00000000-0000-0000-0000-000000000000',${p.uid},'authenticated','authenticated',
        ${p.email},extensions.crypt(${password},extensions.gen_salt('bf')),now(),${tx.json(metadata)},
        '{}'::jsonb,now(),now(),'','','','')`;
      await tx`insert into auth.identities (id,user_id,provider_id,provider,identity_data,created_at,updated_at)
        values (gen_random_uuid(),${p.uid},${p.uid},'email',${
        tx.json({ sub: p.uid, email: p.email, email_verified: true })
      },now(),now())`;
      await fixtureAccount(connection.query,{uid:p.uid,role:p.admin?'Admin':p.category,status:p.status,cms:p.cmsId,details:{name:p.name}});
    });
  });
  console.log(created ? 'Local demo ready.' : 'Local demo already exists. Your changes are preserved.');
} catch (error) {
  console.error('Disposable demo seeding failed.', error.name);
  process.exitCode = 1;
} finally {
  await sql.end();
}
