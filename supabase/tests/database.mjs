import {seedSyntheticCatalog} from '../integration/synthetic-catalog.mjs';
import assert from 'node:assert/strict';
import { createHash, randomUUID } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';
import { fixtureAccount } from '../integration/synthetic-account.mjs';
import { dispatch } from '../functions/campus/database.mjs';
import { actions } from '../functions/campus/actions.mjs';
import { CampusError, configureDatabase, db, Timestamp } from '../functions/campus/database.mjs';

export { assert, db, Timestamp };
export const suffix = randomUUID().slice(0, 8);
export const digest = (value) => createHash('sha256').update(value).digest('hex');
export const sql = new PGlite();

// Stand-ins for the Auth identity and Realtime transport that the SQL policies
// call in a Supabase project. All feature data, triggers and RLS run in Postgres.
await sql.exec(`
  create role anon;
  create role authenticated;
  create role supabase_auth_admin;
  create role service_role;
  create schema auth;
  create table auth.users(id uuid primary key, raw_app_meta_data jsonb, email text, email_confirmed_at timestamptz, raw_user_meta_data jsonb);
  create table auth.sessions(id uuid primary key, user_id uuid references auth.users(id), created_at timestamptz default clock_timestamp());
  create function auth.jwt() returns jsonb language sql stable as
    $$select jsonb_build_object('session_id',current_setting('request.jwt.claim.sid',true))$$;
  create function auth.uid() returns uuid language sql stable as
    $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
  create schema realtime;
  create table realtime.messages(extension text);
  create table realtime.events(topic text, payload jsonb);
  create function realtime.topic() returns text language sql stable as
    $$select current_setting('realtime.topic',true)$$;
  create function realtime.send(jsonb,text,text,boolean) returns void language sql as
    $$insert into realtime.events values ($3,$1)$$;
`);
await sql.exec(await readFile(new URL('../migrations/202612070001_campus.sql', import.meta.url), 'utf8'));
  await sql.exec(`
    create schema storage;
    create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
    create table storage.objects(bucket_id text,name text,owner_id text,metadata jsonb,created_at timestamptz default now(),primary key(bucket_id,name));
    alter table storage.objects enable row level security;
    grant usage on schema storage,auth to authenticated;
    grant select,insert,update,delete on storage.objects to authenticated;
  `);
  await sql.exec(await readFile(new URL('../migrations/202612080001_community_photos.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612110001_identity.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120001_account_management.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120002_case_reference.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120003_private_file_delivery.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120004_academic_catalog.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120005_academic_projection.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120006_academic_chain_trigger.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120007_catalog_selection_snapshot.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120008_structured_cms.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120009_cms_catalog_import.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120010_community_authority.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120011_community_discussions.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612120012_community_events.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612130001_community_eligibility_and_counts.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612130002_optional_post_category.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612130003_community_artwork.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612130004_community_artwork_staging.sql', import.meta.url), 'utf8'));
for (const name of ['202612130005_home_and_discovery','202612130006_academic_resources','202612130007_academic_discovery_indexes']) {
  await sql.exec(await readFile(new URL('../migrations/'+name+'.sql', import.meta.url), 'utf8'));
}
await sql.exec(await readFile(new URL('../migrations/202612140001_mentorship.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612150001_mentorship_session.sql', import.meta.url), 'utf8'));
if(new URL(import.meta.url).searchParams.has('projectHistory')) {
  const {seedProjectHistory}=await import('./project-history-fixture.mjs');
  await seedProjectHistory(sql,fixtureAccount);
}
await sql.exec(await readFile(new URL('../migrations/202612150002_project_collaboration.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612160001_project_search.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612160002_project_projection_guards.sql', import.meta.url), 'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612160003_registration_guard.sql', import.meta.url), 'utf8'));
if(new URL(import.meta.url).searchParams.has('directHistory')){
  const {seedDirectHistory}=await import('./direct-history-fixture.mjs');
  await seedDirectHistory(sql,fixtureAccount);
}
await sql.exec(await readFile(new URL('../migrations/202612160004_private_messaging.sql',import.meta.url),'utf8'));
await sql.exec(await readFile(new URL('../migrations/202612160005_direct_stage_cleanup.sql',import.meta.url),'utf8'));
await seedSyntheticCatalog(sql.query.bind(sql));
const connection = (target) => ({ query: async (q, values) => (await target.query(q, values)).rows });
configureDatabase({ ...connection(sql), transaction: (run) => sql.transaction((tx) => run(connection(tx))) });

export async function identity(name, admin = false, address) {
  const uid = randomUUID();
  const email=address || name+'@student.riphahsahiwal.edu.pk';
  await sql.query("insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())",[uid,email]);
  if(admin) await fixtureAccount(sql.query.bind(sql),{uid,role:'Admin'});
  const person={uid,email,emailConfirmed:true,token:{admin}};
  await newSession(person);
  return person;
}
export async function newSession(person){
  person.sessionId=randomUUID();
  await sql.query('insert into auth.sessions(id,user_id) values($1,$2)',[person.sessionId,person.uid]);
}
export async function user(name, status = 'Active', admin = false, role='Student', cohort=null) {
  const person=await identity(name,admin,role==='Alumni' ? name+'@example.test' : undefined);
  if(!admin) await fixtureAccount(sql.query.bind(sql),{uid:person.uid,role,status,cohort,details:{name}});
  return person;
}
export async function call(name, auth, data) {
  try {
    if (!auth) throw new CampusError('unauthenticated', 'Sign in first.');
    return { result: await dispatch(actions,name,auth,data) };
  } catch (e) {
    if (!(e instanceof CampusError)) throw e;
    return { error: { status: e.code.replaceAll('-', '_').toUpperCase(), message: e.message } };
  }
}
export async function ok(name, auth, data) {
  const response = await call(name, auth, data);
  assert.ok(response.result, JSON.stringify(response));
  return response.result;
}
export async function denied(name, auth, data, code) {
  const response = await call(name, auth, data);
  assert.equal(response.error?.status, code, JSON.stringify(response));
}
export async function asMember(auth, run) {
  return sql.transaction(async (tx) => {
    await tx.exec('set local role authenticated');
    await tx.query("select set_config('request.jwt.claim.sub',$1,true)", [auth.uid]);
    await tx.query("select set_config('request.jwt.claim.sid',$1,true)",[auth.sessionId||'']);
    return run(tx);
  });
}
export async function visible(auth, path) {
  const ref = db.doc(path);
  return asMember(auth, async (tx) =>
    (await tx.query(
      'select id from public.campus_records where collection=$1 and id=$2',
      [ref.group, ref.id],
    )).rows.length === 1);
}
export async function checkWriteDenied(auth, path) {
  const ref = db.doc(path);
  await assert.rejects(
    asMember(auth, (tx) =>
      tx.query(
        "insert into public.campus_records values ($1,$2,'{}') on conflict(collection,id) do update set data=excluded.data",
        [ref.group, ref.id],
      )),
    { code: '42501' },
  );
}
