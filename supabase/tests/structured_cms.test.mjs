import test from 'node:test';
import {readFile} from 'node:fs/promises';
import {assert,asMember,denied,identity,ok,sql,user} from './database.mjs';
import {catalogIds,cmsParts,studentSelection} from '../integration/synthetic-catalog.mjs';

const student = (number,session='F24') => ({name:'Synthetic registrar test',category:'Student',
  ...studentSelection(),...cmsParts(number,session),acceptPolicies:true});
const alumni = (number,session='F24') => ({...student(number,session),semesterId:null,category:'Alumni',graduationYear:'2024'});
const claim = uid => sql.query('select cms from campus_private.cms_claims where uid=$1 and released_at is null',[uid]);
test('CMS-01 server reconstruction, exact ASCII text and compatible references',async()=>{
  const who=await identity('cms-format');const form=student('0044');
  for(const number of ['044','00044','0A44','٠٠٤٤','4.44','+044','-044','0044 ','0044\n',44,null]){
    await denied('registerAccount',who,{...form,registrationNumber:number},'INVALID_ARGUMENT');
  }
  for(const extra of [{cmsId:'F24-BSCS-0044'},{admissionSessionId:catalogIds.course},
    {programId:catalogIds.otherProgram},{courseCode:'BSSE'},{cmsId:' F24-BSSE-0044'},
    {programId:catalogIds.course},{admissionSessionId:null},{historicalAcademic:true}]){
    await denied('registerAccount',who,{...form,...extra},'INVALID_ARGUMENT');
  }
  assert.equal((await claim(who.uid)).rows.length,0);
  const {cmsId,...onlyComponents}=form;
  await ok('registerAccount',who,onlyComponents);await ok('registerAccount',who,form);
  assert.equal((await claim(who.uid)).rows[0].cms,cmsId);
  const rival=await identity('cms-rival',false,'cms-rival@example.test');
  await denied('registerAccount',rival,{...alumni('0044'),cmsId:cmsId.toLowerCase()},'ALREADY_EXISTS');
  for(const [i,input] of [student('0044','F23'),student('0044','S25'),
    {...student('0044'),departmentId:catalogIds.otherDepartment,programId:catalogIds.otherProgram,
      semesterId:'08000000-0000-4000-8000-000000000040',cmsId:'F24-BSCS-0044'},student('0045'),student('0000')].entries()){
    await ok('registerAccount',await identity('cms-variant-'+i),input);
  }
});
test('Archived Alumni intake retains approved cohort and program snapshots; status and claim survive edits',async()=>{
  const who=await identity('cms-alumni',false,'cms-alumni@example.test');
  const input={...alumni('0123','F20'),historicalAcademic:true,department:'Recorded department',degree:'Recorded program'};
  await denied('registerAccount',who,{...input,historicalAcademic:false},'INVALID_ARGUMENT');
  const result=await ok('registerAccount',who,input);assert.equal(result.status,'Pending Admin Review');
  const [record]=(await sql.query('select o.* from campus_private.cms_origins o join campus_private.cms_claims c on c.id=o.claim_id where c.uid=$1',[who.uid])).rows;
  assert.equal(record.registration_number,'0123');assert.equal(record.program_code,'BSSE');
  await sql.query("update campus_private.catalog_items set cms_code='BSNEW' where id=$1",[catalogIds.program]);
  try {
    await ok('registerAccount',who,input);
    assert.equal((await claim(who.uid)).rows[0].cms,'F20-BSSE-0123');
    await denied('registerAccount',who,{...input,registrationNumber:'0124'},'INVALID_ARGUMENT');
  }finally{await sql.query("update campus_private.catalog_items set cms_code='BSSE' where id=$1",[catalogIds.program]);}
});
test('Admin session lifecycle validates the term and year and public options exclude proposals',async()=>{
  const admin=await user('SessionAdmin','Active',true),member=await user('SessionStudent');
  const write=(who,command,item)=>asMember(who,async tx=>(await tx.query('select public.campus_catalog_write($1,$2,$3) v',[command,item,'Synthetic reference'])).rows[0].v);
  const propose={kind:'session',name:'Test · Spring 2028',code:'S28',admissionYear:2028};
  await assert.rejects(write(member,'create',propose),{code:'42501'});
  for(const extra of [{code:'X28'},{code:'S028'},{code:'S8'},{code:'s28'},{admissionYear:2027},{admissionYear:null}]){
    await assert.rejects(write(admin,'create',{...propose,...extra}),{code:'23514'});
  }
  const proposal=await write(admin,'create',propose);
  const options=async historical=>(await sql.query("select public.campus_cms_options('session',historical=>$1) v",[historical])).rows[0].v.items;
  assert.ok(!(await options(true)).some(i=>i.id===proposal.id));
  const active=await write(admin,'activate',{id:proposal.id,revision:proposal.revision});assert.ok((await options(false)).some(i=>i.id===active.id));
  await write(admin,'deactivate',{id:active.id,revision:active.revision});
  assert.ok(!(await options(false)).some(i=>i.id===active.id));assert.ok((await options(true)).some(i=>i.id===active.id));
});

test('CMS import accepts parent-first proposals and never publishes session or degree codes during validation',async()=>{
  const admin=await user('ImportAdmin','Active',true);
  const rows=[{id:'08100000-0000-4000-8000-000000000001',kind:'session',name:'Synthetic Fall intake',code:'F29',admissionYear:2029},
    {id:'08100000-0000-4000-8000-000000000002',kind:'program',name:'Synthetic degree',parentId:catalogIds.department,cmsCode:'DEMO'}];
  const stage=(values,dry)=>asMember(admin,async tx=>(await tx.query('select public.campus_catalog_import($1,$2,$3) n',[JSON.stringify(values),dry,'Synthetic review'])).rows[0].n);
  assert.equal(await stage(rows,true),2);
  await assert.rejects(stage([{...rows[0],admissionYear:2030}],false),{code:'23514'});
  assert.equal(await stage(rows,false),2);
  const count=(await sql.query("select count(*)::int n from campus_private.catalog_items where id in ($1,$2) and not active and provenance='proposed'",rows.map(r=>r.id))).rows[0];
  assert.equal(count.n,2);
});

test('Operator reconciliation retains a held legacy account without a reservation',async()=>{
  const owner='08100000-0000-4000-8000-000000000009';
  await sql.query("insert into campus_private.identity_lineage(collection,id,original,disposition) values('accounts',$1,$2,'hold: reservation')",
    [owner,{cmsId:'Unmapped legacy'}]);
  const query=await readFile(new URL('../../Documentation/Phase08A/Reconciliation.sql',import.meta.url),'utf8');
  const rows=(await sql.query(query)).rows;
  assert.deepEqual(rows.find(r=>r.owner===owner),{owner,original:'Unmapped legacy',source:'held account',classification:'unresolved'});
  assert.equal((await claim(owner)).rows.length,0);
});
