// Exercise ordinary signup over the owner's isolated local gateway. Keep private
// fixture identities, raw upstream errors and tokens out of terminal receipts.
import assert from 'node:assert/strict';
import {randomUUID,createHash} from 'node:crypto';
import {readFile,writeFile} from 'node:fs/promises';
import postgres from 'postgres';
import {localTarget,fixturePassword} from './local-target.mjs';
import {cmsParts,studentSelection,catalogIds} from './synthetic-catalog.mjs';
import {otpFor} from './transport.mjs';

const cfg=await localTarget(), password=await fixturePassword();
const sql=postgres(cfg.DB_URL,{max:4,prepare:false,onnotice(){}});
const neutral='Registration could not continue. Check your registration details or contact campus support.';
const tag=randomUUID().slice(0,8);
const email=(id,role='Student')=>'review-'+tag+'-'+id+'@'+(role==='Student'?'student.riphahsahiwal.edu.pk':'campconnect.invalid');
const form=(number,category='Student')=>({
  ...studentSelection(),...cmsParts(number),category,name:'Local registration reviewer',acceptPolicies:true,
  ...(category==='Alumni'?{semesterId:null,graduationYear:'2024'}:{})
});
async function request(path,body,token) {
  const r=await fetch(new URL(path,cfg.API_URL),{method:'POST',redirect:'error',signal:AbortSignal.timeout(20000),
    headers:{apikey:cfg.PUBLISHABLE_KEY,'Content-Type':'application/json',...(token?{Authorization:'Bearer '+token}:{})},body:JSON.stringify(body)});
  return {status:r.status,body:await r.json(),code:r.headers.get('x-sb-error-code')};
}
const signup=(address,registration)=>request('/auth/v1/signup',{email:address,password,data:{registration}});
const login=address=>request('/auth/v1/token?grant_type=password',{email:address,password});
const ok=r=>{assert.equal(r.status,200,'expected successful Auth request');return r.body;};
const claims=async cms=>Array.from(await sql`select uid from campus_private.cms_claims where cms=${cms} and released_at is null order by uid`);
async function absent(address) {
  const [r]=await sql`select not exists(select from auth.users where email=${address}) and
    not exists(select from campus_private.accounts where email=${address}) as clean`;
  assert.equal(r.clean,true);
}
async function fingerprint() {
  const [rows]=await sql`select (select jsonb_agg(to_jsonb(c) order by c.id) from campus_private.cms_claims c) claims,
    (select jsonb_agg(to_jsonb(o) order by o.claim_id) from campus_private.cms_origins o) origins`;
  return createHash('sha256').update(JSON.stringify(rows)).digest('hex');
}
function conflict(r) {
  assert.equal(r.status,409,'Expected controlled signup conflict; actual HTTP '+r.status);
  assert.equal(r.body.msg??r.body.message,neutral);
  assert.ok(Object.keys(r.body).every(k=>['msg','message','code','error_code'].includes(k)));
}
try {
  const f=JSON.parse(await readFile('phase08a-render.json','utf8'));
  const existing=form(f.number);
  const initial=await claims(existing.cmsId);
  assert.equal(initial.length,1);
  if(process.argv.includes('--registration-baseline')){
    const address=email('before');
    const r=await signup(address,existing);
    assert.equal(r.status,500);
    assert.equal(r.code??r.body.error_code??r.body.code,'unexpected_failure');
    const reported=r.body.msg??r.body.message;
    if(typeof reported==='string' && /^[a-zA-Z ]{1,100}$/.test(reported)) console.log('Observed provider description:',reported);
    await absent(address);
    assert.deepEqual(await claims(existing.cmsId),initial);
    await writeFile('registration-history.sha256',await fingerprint(),{mode:0o600});
    console.log('PASSED baseline HTTP 500 with provider database-write error; failed identity absent and original claim intact');
  } else if(process.argv.includes('--registration-cutover')){
    assert.equal(await fingerprint(),await readFile('registration-history.sha256','utf8'));
    console.log('PASSED original cross-role claims and structured CMS origins match before and after cutover');
    const r=await signup(email('after'),existing);
    console.log('Observed existing claim through public signup: HTTP',r.status);
    conflict(r);
    console.log('PASSED existing claim returned privacy-preserving HTTP 409');
  } else if(process.argv.includes('--registration-conflicts')){
    const rows=await sql`select lpad(n::text,4,'0') number from generate_series(1,999) n
      where not exists(select from campus_private.cms_claims
        where right(cms,4)=lpad(n::text,4,'0')) order by n limit 5`;
    const [student,alumni,race,recover,render]=rows.map(r=>r.number);
    assert.ok(render && rows.every(r=>/^0[0-9]{3}$/.test(r.number)));
    const status=async uid=>(await sql`select status,version from campus_private.accounts where uid=${uid}`)[0];
    const edge=(actor,action,data)=>request('/functions/v1/campus',{action,data},actor.access_token);
    async function enroll(address,fields){
      const since=Date.now(),created=ok(await signup(address,fields));
      const uid=created.id??created.user?.id;
      assert.equal((await status(uid)).status,'Pending Email Verification');
      assert.deepEqual(await claims(fields.cmsId),[{uid}]);
      const token=await otpFor(cfg,address,since,new Set());
      const session=ok(await request('/auth/v1/verify',{email:address,type:'signup',token}));
      assert.equal(session.user.id,uid);
      assert.equal((await status(uid)).status,fields.category==='Student'?'Active':'Pending Admin Review');
      return session;
    }
    const studentEmail=email('student');
    const active=await enroll(studentEmail,form(student));
    const applicant=await enroll(email('alumni','Alumni'),form(alumni,'Alumni'));
    const admin=ok(await login('p03-admin@campconnect.invalid'));
    const applicantId=applicant.user.id;
    assert.ok([401,403].includes((await edge(applicant,'getHomeOverview',{})).status));
    ok(await edge(admin,'assignReview',{uid:applicantId,version:Number((await status(applicantId)).version)}));
    ok(await edge(admin,'reviewAlumni',{uid:applicantId,version:Number((await status(applicantId)).version),decision:'approve',reason:'Synthetic local acceptance'}));
    assert.equal((await status(applicantId)).status,'Active');
    console.log('PASSED Student verified to Active; Alumni verified to Pending Admin Review, restricted Home and assigned Admin approval to Active');
    const supplemental=email('confirmed','Alumni'), sent=Date.now();
    ok(await request('/auth/v1/signup',{email:supplemental,password}));
    const verified=ok(await request('/auth/v1/verify',{type:'signup',email:supplemental,
      token:await otpFor(cfg,supplemental,sent,new Set())}));
    const secondary=await edge(verified,'registerAccount',form(student,'Alumni'));
    assert.equal(secondary.status,409);
    assert.deepEqual(secondary.body,{code:'already-exists',message:neutral});
    const [secondaryState]=await sql`select not exists(select from campus_private.accounts where uid=${verified.user.id}) and
      not exists(select from campus_private.cms_claims where uid=${verified.user.id}) clean`;
    assert.equal(secondaryState.clean,true);
    console.log('PASSED separately verified identity using registerAccount received neutral HTTP 409 with no campus account or CMS claim');
    const retry=email('retry');
    for(const [address,number,role,owner] of [
      [retry,student,'Student',active.user.id], [email('aa','Alumni'),alumni,'Alumni',applicantId],
      [email('sa','Alumni'),student,'Alumni',active.user.id], [email('as'),alumni,'Student',applicantId]]){
      const fields=form(number,role);
      conflict(await signup(address,fields));
      await absent(address);
      assert.ok([400,401].includes((await login(address)).status));
      assert.deepEqual(await claims(fields.cmsId),[{uid:owner}]);
    }
    assert.equal(ok(await login(studentEmail)).user.id,active.user.id);
    assert.deepEqual(await claims(existing.cmsId),initial);
    console.log('PASSED four same-role and cross-role conflicts HTTP 409; allowlisted public fields and neutral message; no loser Auth or account row, no login; original owners retained');
    await enroll(retry,form(recover));
    const secondSession={...form(student),...cmsParts(student,'S25')};
    const secondProgram={...form(student),...cmsParts(student,'F24','BSCS'),programId:catalogIds.otherProgram,
      departmentId:catalogIds.otherDepartment,semesterId:'08000000-0000-4000-8000-000000000040'};
    await enroll(email('session'),secondSession);
    await enroll(email('program'),secondProgram);
    console.log('PASSED corrected same applicant signs up and verifies; same leading-zero suffix retained under a different session and a different program');
    const competitors=[email('race'),email('race','Alumni')],fields=[form(race),form(race,'Alumni')];
    const results=await Promise.all(competitors.map((address,i)=>signup(address,fields[i])));
    assert.equal(results.filter(r=>r.status===200).length,1);
    const winner=results.findIndex(r=>r.status===200),loser=1-winner;
    const uid=results[winner].body.id??results[winner].body.user?.id;
    assert.deepEqual(await claims(fields[winner].cmsId),[{uid}]);
    assert.equal((await status(uid)).status,'Pending Email Verification');
    await absent(competitors[loser]);
    if(results[loser].status===409) conflict(results[loser]);
    else {
      assert.equal(results[loser].status,500);
      assert.equal(results[loser].code??results[loser].body.error_code,'unexpected_failure');
    }
    conflict(await signup(competitors[loser],fields[loser]));
    console.log('PASSED simultaneous public signup HTTP',results[winner].status,'and',results[loser].status,'with one Auth identity and one claim; loser absent and subsequent normal submission HTTP 409');
    const [permissions]=await sql`select
      has_function_privilege('anon','public.campus_registration_guard(jsonb)','execute') anon,
      has_function_privilege('authenticated','public.campus_registration_guard(jsonb)','execute') member,
      has_function_privilege('supabase_auth_admin','public.campus_registration_guard(jsonb)','execute') provider`;
    assert.deepEqual(permissions,{anon:false,member:false,provider:true});
    await writeFile('phase12d-render.json',JSON.stringify({number:render}),{mode:0o600});
    console.log('PASSED hook execution restricted to trusted caller; browser recovery fixture ready');
  } else {
    throw Error('Unknown registration verification mode');
  }
} catch(e){
  console.error('FAILED registration qualification',e.code==='ERR_ASSERTION'?'assertion':e.name,'at',String(e.stack).match(/phase12d.mjs:\d+/)?.[0]);
  process.exitCode=1;
} finally {await sql.end();}
