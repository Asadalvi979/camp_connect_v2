import { strict as assert } from 'node:assert';
import { createHash } from 'node:crypto';
import { readFile, writeFile } from 'node:fs/promises';
import { basename, dirname, resolve } from 'node:path';
import postgres from 'postgres';
import { localTarget, fixturePassword } from './local-target.mjs';

const cfg = await localTarget();
const sql = postgres(cfg.DB_URL, { max:1, prepare:false, connect_timeout:8, onnotice() {} });
const hash = b => createHash('sha256').update(b).digest('hex');
const post = hash('p03-post');
const email = 'p03-student@student.riphahsahiwal.edu.pk';
const photoApi = path => new URL('/storage/v1/object/community-post-photos/'+path,cfg.API_URL);
const admin = {apikey:cfg.SERVICE_ROLE_KEY,authorization:'Bearer '+cfg.SERVICE_ROLE_KEY};
const apiOptions = () => ({ redirect:'error', signal:AbortSignal.timeout(120000) });

async function records(uid) {
  return sql`select collection,id,data from campus_records where
    (collection='accounts' and id=${uid}) or (collection='communities' and id='p03-private') or
    (collection=${'accounts/'+uid+'/memberships'} and id='p03-private') or
    (collection='communities/p03-private/posts' and id=${post}) order by collection,id`;
}
// This narrow rehearsal backs up the Phase 03 fixture owner. Stop on a cross-account
// FK that the snapshot does not contain instead of fabricating the missing identity.
async function identitySnapshot(uid) {
  const [account]=await sql`select to_jsonb(a) doc from campus_private.accounts a where uid=${uid}`;
  const rows=async table=>(await sql`select to_jsonb(t) doc from ${sql('campus_private.'+table)} t where uid=${uid} order by to_jsonb(t)::text`).map(r=>r.doc);
  return {account:account.doc,claims:await rows('cms_claims'),consents:await rows('consents'),events:await rows('identity_events')};
}
async function save() {
  const [owner]=await sql`select id,email from auth.users where email=${email}`;
  assert.ok(owner);
  const rows=await records(owner.id);
  assert.equal(rows.length,4);
  const file=rows.find(r=>r.id===post).data.photoPaths[0];
  const response=await fetch(photoApi(file),{...apiOptions(),headers:admin});assert.ok(response.ok);
  const bytes=Buffer.from(await response.arrayBuffer());
  assert.equal(file,'p03-private/'+post+'/'+owner.id+'/'+hash(bytes)+'.png');
  const snapshot={source:basename(process.cwd()),owner,identity:await identitySnapshot(owner.id),rows,file,sha256:hash(bytes)};
  await writeFile('backup.png',bytes,{mode:0o600});
  await writeFile('backup.json',JSON.stringify(snapshot),{mode:0o600});
  console.log('PASSED backed up four synthetic application rows, one Auth identity reference and independent object bytes',snapshot.sha256);
}
async function restore(){
  const path=resolve(cfg.fixtureSnapshot);
  assert.notEqual(dirname(path),process.cwd());
  const snap=JSON.parse(await readFile(path,'utf8'));
  assert.equal(snap.source,basename(dirname(path)));assert.equal(snap.owner.email,email);
  const bytes=await readFile(resolve(dirname(path),'backup.png'));
  assert.equal(hash(bytes),snap.sha256);
  assert.equal(snap.file,'p03-private/'+post+'/'+snap.owner.id+'/'+snap.sha256+'.png');
  const [exists]=await sql`select exists(select from auth.users where id=${snap.owner.id} or email=${email}) as occupied`;
  assert.equal(exists.occupied,false,'Use a fresh restore workspace; an existing identity is preserved.');
  const expected=new Set(['accounts/'+snap.owner.id,'communities/p03-private',
    'accounts/'+snap.owner.id+'/memberships/p03-private','communities/p03-private/posts/'+post]);
  assert.equal(snap.rows.length,4);
  for(const r of snap.rows){
    assert.ok(expected.delete(r.collection+'/'+r.id));
    const prior=await sql`select id from campus_records where collection=${r.collection} and id=${r.id}`;
    assert.equal(prior.length,0);
  }
  const password=await fixturePassword();
  const r=await fetch(new URL('/auth/v1/admin/users',cfg.API_URL),{...apiOptions(),method:'POST',
    headers:{...admin,'content-type':'application/json'},body:JSON.stringify({
      id:snap.owner.id,email,password,email_confirm:true,user_metadata:{fixture:'TEST restore'}})});
  assert.ok(r.ok);assert.equal((await r.json()).id,snap.owner.id);
  await sql.begin(async tx=>{
    const {account,claims,consents,events}=snap.identity;
    assert.equal(account.uid,snap.owner.id);assert.equal(account.reviewer,null);
    assert.ok(claims.every(r=>r.uid===account.uid && r.released_by===null));
    assert.ok([...consents,...events].every(r=>r.uid===account.uid));
    await tx`insert into campus_private.accounts select * from jsonb_populate_record(null::campus_private.accounts,${tx.json(account)})`;
    for(const claim of claims)await tx`insert into campus_private.cms_claims(uid,cms,reserved_at) select uid,cms,reserved_at from jsonb_populate_record(null::campus_private.cms_claims,${tx.json(claim)})`;
    for(const c of consents)await tx`insert into campus_private.consents select * from jsonb_populate_record(null::campus_private.consents,${tx.json(c)})`;
    for(const e of events)await tx`insert into campus_private.identity_events(uid,actor,action,from_status,to_status,reason,version,happened_at)
      select uid,actor,action,from_status,to_status,reason,version,happened_at from jsonb_populate_record(null::campus_private.identity_events,${tx.json(e)})`;
    await tx`select campus_private.project_identity(${account.uid},${tx.json(snap.rows.find(r=>r.collection==='accounts').data)})`;
    for(const row of snap.rows.filter(r=>r.collection!=='accounts')) await tx`insert into campus_records(collection,id,data) values(${row.collection},${row.id},${tx.json(row.data)})`;

  });
  const upload=await fetch(photoApi(snap.file),{...apiOptions(),method:'POST',headers:{...admin,'content-type':'image/png'},body:bytes});
  assert.ok(upload.ok);
  assert.deepEqual(JSON.parse(JSON.stringify(await records(snap.owner.id))),snap.rows);
  const actualIdentity=await identitySnapshot(snap.owner.id);
  const stable=value=>({...value,claims:value.claims.map(({id,...r})=>r),events:value.events.map(({id,...r})=>r).sort((a,b)=>a.version-b.version)});
  assert.deepEqual(stable(actualIdentity),stable(snap.identity));
  const login=await fetch(new URL('/auth/v1/token?grant_type=password',cfg.API_URL),{...apiOptions(),method:'POST',
    headers:{apikey:cfg.PUBLISHABLE_KEY,'content-type':'application/json'},body:JSON.stringify({email,password})});
  assert.ok(login.ok);
  const user=await login.json();assert.equal(user.user.id,snap.owner.id);
  const restored=await fetch(photoApi(snap.file),{...apiOptions(),headers:{apikey:cfg.PUBLISHABLE_KEY,authorization:'Bearer '+user.access_token}});
  assert.ok(restored.ok);assert.equal(hash(Buffer.from(await restored.arrayBuffer())),snap.sha256);
  assert.equal((await fetch(photoApi(snap.file),{...apiOptions(),headers:{apikey:cfg.PUBLISHABLE_KEY}})).ok,false);
  const [policy]=await sql`select (select public from storage.buckets where id='community-post-photos') as public,
    (select relrowsecurity from pg_class where oid='public.campus_records'::regclass) as rls,
    exists(select from pg_policies where policyname='campus_photo_read') as photo`;
  assert.equal(policy.public,false);assert.ok(policy.rls&&policy.photo);
  console.log('PASSED separate-target identity, records, policy and object round trip',snap.sha256);
}
try{if(process.argv.includes('--backup'))await save();else if(process.argv.includes('--restore'))await restore();else throw Error();}
catch(e){console.error('FAILED synthetic backup/restore:',e.name,e.stack?.match(/recovery\.mjs:\d+/)?.[0]||'');process.exitCode=1;}
finally{await sql.end();}
