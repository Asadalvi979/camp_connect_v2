import postgres from 'postgres';
import { people, seedCampus } from './demo-fixtures.mjs';
import { configureDatabase } from './functions/campus/database.mjs';
import { connectionFor } from './functions/campus/postgres.mjs';

// Only the CLI's local database may receive the published demo credentials.
const sql = postgres('postgres://postgres:postgres@127.0.0.1:54322/postgres', { max: 1, prepare: false });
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
        ${p.email},extensions.crypt('Demo12345!',extensions.gen_salt('bf')),now(),${tx.json(metadata)},
        '{}'::jsonb,now(),now(),'','','','')`;
      await tx`insert into auth.identities (id,user_id,provider_id,provider,identity_data,created_at,updated_at)
        values (gen_random_uuid(),${p.uid},${p.uid},'email',${
        tx.json({ sub: p.uid, email: p.email, email_verified: true })
      },now(),now())`;
    });
  });
  console.log(created ? 'Local demo ready.' : 'Local demo already exists. Your changes are preserved.');
  console.table(people.map((p) => ({ role: p.key, email: p.email })));
  console.log('Initial local demo password: Demo12345!');
} finally {
  await sql.end();
}
