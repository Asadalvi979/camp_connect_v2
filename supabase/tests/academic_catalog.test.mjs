import test from 'node:test';
import {randomUUID} from 'node:crypto';
import {assert,sql,asMember,user,identity,ok,denied} from './database.mjs';
import {cmsParts,catalogIds as ids,studentSelection} from '../integration/synthetic-catalog.mjs';

const admin=await user('CatalogAdmin','Active',true), member=await user('AcademicStudent');
const invoke=(who,statement,params=[])=>asMember(who,async tx=>(await tx.query(statement,params)).rows[0]?.value);
const write=(who,command,item)=>invoke(who,'select public.campus_catalog_write($1,$2,$3) value',[command,item,'Synthetic review']);
const list=(who,kind,adminView=false)=>invoke(who,'select public.campus_catalog($1,management=>$2) value',[kind,adminView]);
const reject=(promise,code)=>assert.rejects(promise,{code});
test('FR-118 role restrictions and minimal registration projection',async()=>{
  for(const who of [member,await user('CatalogAlum','Active',false,'Alumni'),await user('CatalogPending','Pending Admin Review',false,'Alumni')]){
    await reject(write(who,'create',{kind:'course',name:'X'}),'42501');
    await reject(list(who,'department',true),'42501');
    await reject(invoke(who,'select id from campus_private.catalog_items'),'42501');
  }
  await sql.transaction(async tx=>{
    await tx.exec('set local role anon');
    const v=(await tx.query("select public.campus_catalog('department') value")).rows[0].value;
    assert.ok(v.items.length);assert.ok(!('revision' in v.items[0]));assert.ok(!('provenance' in v.items[0]));
  });
  await reject(sql.transaction(async tx=>{await tx.exec('set local role anon');await tx.query("select public.campus_catalog_write('create','{}','test')");}),'42501');
  await reject(list(await user('Frozen','Suspended'),'course'),'42501');
  const frozen=await user('FrozenAdmin','Active',true);
  await sql.query("update campus_private.accounts set status='Suspended' where uid=$1",[frozen.uid]);
  await reject(write(frozen,'create',{kind:'department',name:'Suspended'}),'42501');
});
test('Typed scope, uniqueness, lifecycle, audit history, stale revisions and category domains',async()=>{
  for(const [kind,name,parentId] of [['department','Test · Computing'],['program','Test · Software Engineering',ids.department],['course','Test · Data Systems']])
    await reject(write(admin,'create',{kind,name:name.toUpperCase(),parentId}),'23505');
  await reject(write(admin,'create',{kind:'program',name:'Invalid type',parentId:ids.course}),'23503');
  await reject(write(admin,'create',{kind:'offering',parentId:ids.semester(4),courseId:ids.program}),'22023');
  await reject(write(admin,'create',{kind:'offering',parentId:ids.semester(4),courseId:ids.course}),'23505');
  const second=await write(admin,'create',{kind:'offering',parentId:ids.semester(10),courseId:ids.course});
  assert.ok(second.id);
  const create=await write(admin,'create',{kind:'department',name:'Synthetic Field Studies'});
  assert.equal(create.active,false); const ref={id:create.id,revision:create.revision};
  const active=await write(admin,'activate',ref);await reject(write(admin,'edit',{...ref,name:'Stale'}),'40003');
  const renamed=await write(admin,'edit',{...active,active:undefined,name:'Synthetic Field Methods'});
  assert.equal(renamed.id,create.id);
  const retired=await write(admin,'deactivate',{id:ids.department,revision:1});
  assert.equal((await list(member,'program')).items.some(i=>i.id===ids.program),false);
  assert.equal((await list(admin,'program',true)).items.find(i=>i.id===ids.program).available,false);
  await reject(write(admin,'create',{kind:'semester',parentId:ids.program,name:'Test term',ordinal:12}),'22023');
  await write(admin,'activate',{id:retired.id,revision:retired.revision});
  assert.ok((await list(member,'semester')).items.some(i=>i.ordinal===10));
  assert.equal((await sql.query('select count(*)::int n from campus_private.catalog_events where target=$1 and actor=$2',[create.id,admin.uid])).rows[0].n,3);
  const category=(await list(member,'category')).items.find(i=>i.domain==='resource');
  assert.deepEqual((await sql.query("select campus_private.category_available($1,'resource') yes,campus_private.category_available($1,'community') wrong",[category.id])).rows[0],{yes:true,wrong:false});
});
test('Import validates the entire batch before staging, leaves proposals private',async()=>{
  const d=randomUUID(),p=randomUUID();
  const rows=[{id:d,kind:'department',name:'Test import'},{id:p,kind:'program',name:'Imported program',parentId:d}];
  const load=(input,dry)=>invoke(admin,'select public.campus_catalog_import($1,$2,$3) value',[JSON.stringify(input),dry,'Synthetic worksheet']);
  const count=async()=>(await sql.query('select count(*)::int n from campus_private.catalog_items where id=$1',[d])).rows[0].n;
  assert.equal(await load(rows,true),2);assert.equal(await count(),0);
  await reject(load([...rows,{...rows[1],id:randomUUID()}],false),'23505');assert.equal(await count(),0);
  assert.equal(await load(rows,false),2);assert.equal(await count(),1);
  assert.ok(!(await list(member,'department')).items.some(i=>i.id===d));
  await reject(write(admin,'activate',{id:p,revision:1}),'22023');
});
test('Registration checks the chain; declarations and display edits cannot grant department eligibility',async()=>{
  const person=await identity('NewAcademic');
  const form={category:'Student',name:'New Academic',...cmsParts('0113'),acceptPolicies:true,...studentSelection(10)};
  await denied('registerAccount',person,{...form,departmentId:ids.otherDepartment},'INVALID_ARGUMENT');
  await denied('registerAccount',person,{...form,programId:ids.otherProgram},'INVALID_ARGUMENT');
  await ok('registerAccount',person,form);const owner=await ok('personalProfile',person,{});
  await denied('saveProfile',person,{revision:0,department:'Test · Design'},'INVALID_ARGUMENT');
  await sql.query("insert into public.campus_records values('communities','academic-grp',$1)",[{departmentId:ids.department,audience:'Department',status:'Active'}]);
  const eligible=async()=>(await sql.query("select campus_private.department_eligible($1,'academic-grp') ok",[person.uid])).rows[0].ok;
  assert.equal(await eligible(),false);
  await denied('setCommunityMembership',person,{communityId:'academic-grp',join:true},'PERMISSION_DENIED');
  const request=await invoke(person,'select public.campus_academic_request($1,$2,$3) value',[studentSelection(4),owner.statusVersion,'Synthetic review']);
  const decide=who=>invoke(who,'select public.campus_academic_decide($1,true,$2)',[request,'Synthetic verification']);
  await reject(decide(member),'42501');await decide(admin);
  assert.equal(await eligible(),true);
  const retired=await write(admin,'deactivate',{id:ids.program,revision:1});
  const archived=(await sql.query('select available from campus_private.catalog_availability where id=$1',[ids.semester(4)])).rows[0];
  assert.equal(archived.available,false);
  await write(admin,'activate',{id:retired.id,revision:retired.revision});
  const result=(await sql.query('select previous_assignment,decision from campus_private.academic_requests where id=$1',[request])).rows[0];
  assert.equal(result.previous_assignment.assignment.semester_id,ids.semester(10));assert.equal(result.decision,'approved');
  assert.ok((await list(person,'department')).items.length);await reject(list(person,'course'),'42501');
});
