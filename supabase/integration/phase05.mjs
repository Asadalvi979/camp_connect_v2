import {seedSyntheticCatalog} from './synthetic-catalog.mjs';
import assert from 'node:assert/strict';
import {randomUUID,createHash} from 'node:crypto';
import postgres from 'postgres';
import {fixturePassword,localTarget} from './local-target.mjs';
import {fixtureAccount} from './synthetic-account.mjs';

const cfg=await localTarget(), password=await fixturePassword();
const sql=postgres(cfg.DB_URL,{max:3,prepare:false,onnotice(){}});
const hash=x=>createHash('sha256').update(x).digest('hex');
async function api(path,key,token,body){
  return fetch(new URL(path,cfg.API_URL),{method:'POST',redirect:'error',signal:AbortSignal.timeout(45000),
    headers:{apikey:key,authorization:'Bearer '+token,'content-type':'application/json'},body:JSON.stringify(body)});
}
async function actor(){
  const email='phase05-'+randomUUID()+'@student.riphahsahiwal.edu.pk';
  const user=await api('/auth/v1/admin/users',cfg.SERVICE_ROLE_KEY,cfg.SERVICE_ROLE_KEY,{email,password,email_confirm:true});
  assert.ok(user.ok,'synthetic actor creation');
  const {id}=await user.json();
  await sql.begin(tx=>fixtureAccount((q,v)=>tx.unsafe(q,v),{uid:id,details:{name:'QA student',department:'TEST A'}}));
  const login=await api('/auth/v1/token?grant_type=password',cfg.PUBLISHABLE_KEY,cfg.PUBLISHABLE_KEY,{email,password});
  assert.ok(login.ok,'fixture sign-in');
  return {id,token:(await login.json()).access_token};
}
let stage='setup';
const pass=s=>console.log('PASSED',s);
try{
  await seedSyntheticCatalog((q,v)=>sql.unsafe(q,v));
  const a=await actor(), b=await actor();
  const group='phase05-'+randomUUID();
  await sql`insert into public.campus_records(collection,id,data) values('communities',${group},${sql.json({status:'Active',name:'Synthetic society'})})`;
  await sql`insert into campus_private.community_scopes(id,audience,privacy,active) values(${group},'Campus','General',true)`;
  await sql`insert into campus_private.community_memberships(community_id,uid,state) values(${group},${a.id},'Joined')`;
  const edge=(who,name,data)=>api('/functions/v1/campus',cfg.PUBLISHABLE_KEY,who.token,{action:name,data});
  const project={title:'Study planner',description:'Make an accessible exam timetable',roles:'Mobile engineer',skills:'Flutter',capacity:4,difficulty:'Beginner',outcome:'A usable timetable',categoryId:'08000000-0000-4000-8000-000000000051'};
  const post={communityId:group,title:'Study group',content:'Join our Wednesday revision session.'};
  const envelope=(kind,payload)=>({kind,payload,operation:randomUUID(),owner:a.id,epoch:0});
  for(const [kind,payload] of [['project',project],['post',post]]){
    const env=envelope(kind,payload);
    if(kind==='post'){
      stage='managed photo upload and receipt permission';
      const png=Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYGYBAAAOAAgq0OO4AAAAAElFTkSuQmCC','base64');
      const key=[group,hash(a.id+':'+env.operation),a.id,hash(png)+'.png'].join('/');
      env.payload={...payload,photoPaths:[key]};
      const upload=await fetch(new URL('/storage/v1/object/community-post-photos/'+key,cfg.API_URL),{
        method:'POST',redirect:'error',headers:{apikey:cfg.PUBLISHABLE_KEY,authorization:'Bearer '+a.token,'content-type':'image/png'},body:png});
      if(!upload.ok) console.error('FAILED synthetic photo upload HTTP',upload.status);
      assert.ok(upload.ok,stage);pass(stage);
    }
    const call=async(name,body=env)=>{
      const response=await edge(a,name,body);
      if(response.status!==200){
        const err=await response.clone().json().catch(()=>({}));
        const safe=['Check the selected post photos.','Choose a supported photo within the image limits.','Invalid submission envelope.','Invalid post photo.','Photo upload is unavailable.','Photo validation is unavailable.','Write a post or add a photo before publishing.'];
        console.error('Rejected operation',safe.includes(err.message)?err.message:'See service status');
      }
      assert.equal(response.status,200,stage+' HTTP '+response.status);
      return response.json();
    };
    stage=kind+' first receipt lookup';
    assert.deepEqual(await call('resolveDraft'),{confirmed:false});pass(stage);
    stage=kind+' concurrent submission and lost acknowledgement';
    const results=await Promise.all([call('submitDraft'),call('submitDraft')]);
    assert.deepEqual(results[0],results[1]);assert.equal(results[0].confirmed,true);
    const collection=kind==='post'?'communities/'+group+'/posts':'projects';
    const expected=kind==='post'?hash(a.id+':'+env.operation):env.operation;
    assert.equal(results[0].id,expected);
    assert.equal((await sql`select id from public.campus_records where collection=${collection} and id=${expected}`).length,1);
    pass(stage);
    stage=kind+' reconciliation after ignored response';
    assert.deepEqual(await call('resolveDraft'),results[0]);assert.deepEqual(await call('submitDraft'),results[0]);pass(stage);
    stage=kind+' rejects changed payload and stale epoch';
    assert.equal((await edge(a,'submitDraft',{...env,payload:{...payload,title:'Changed'}})).status,409);
    assert.equal((await edge(a,'submitDraft',{...env,epoch:1})).status,403);pass(stage);
    if(kind==='project'){
      stage='receipt rows denied through member REST';
      const rest=await fetch(new URL('/rest/v1/campus_records?collection=eq.draftReceipts&select=id',cfg.API_URL),{
        headers:{apikey:cfg.PUBLISHABLE_KEY,authorization:'Bearer '+a.token},redirect:'error'});
      assert.equal(rest.status,200);assert.deepEqual(await rest.json(),[]);pass(stage);
      stage='another owner cannot reuse or inspect an operation';
      assert.equal((await edge(b,'submitDraft',{...env,owner:b.id})).status,409);
      assert.equal((await edge(b,'resolveDraft',env)).status,403);pass(stage);
      stage='removed project receipt denied';
      await sql`update public.campus_records set data=data||'{"visibility":"Removed"}'::jsonb where collection='projects' and id=${expected}`;
      assert.equal((await edge(a,'resolveDraft',env)).status,403);pass(stage);
    }else{
      stage='department changed before replay';
      await sql`update campus_private.community_scopes set audience='Department',department_id='08000000-0000-4000-8000-000000000004' where id=${group}`;
      assert.equal((await edge(a,'submitDraft',env)).status,403);pass(stage);
      await sql`update campus_private.community_scopes set audience='Campus',department_id=null where id=${group}`;
      stage='membership revoked before replay';
      await sql`update campus_private.community_memberships set state='Removed' where community_id=${group} and uid=${a.id}`;
      assert.equal((await edge(a,'resolveDraft',env)).status,403);assert.equal((await edge(a,'submitDraft',env)).status,403);pass(stage);
    }
  }
  stage='invalid project retains no server receipt';
  const invalid=envelope('project',{...project,title:''});
  assert.equal((await edge(a,'submitDraft',invalid)).status,400);
  assert.equal((await sql`select id from public.campus_records where collection='draftReceipts' and id=${invalid.operation}`).length,0);pass(stage);
  for(const status of ['Suspended','Deactivated']){
    stage=status+' blocks queued submission';
    await sql`update campus_private.accounts set status=${status},epoch=epoch+1 where uid=${a.id}`;
    assert.equal((await edge(a,'submitDraft',envelope('project',project))).status,403);pass(stage);
  }
}catch(e){console.error('FAILED',stage,e.name,e.code??'',e.actual??'',e.expected??'');process.exitCode=1;}
finally{await sql.end();}
