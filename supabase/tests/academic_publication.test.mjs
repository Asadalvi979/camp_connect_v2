import test from 'node:test';
import {randomUUID,createHash} from 'node:crypto';
import {assert,db,denied,ok,sql,user} from './database.mjs';
import {managedFixture} from './resource-fixture.mjs';

test('F05 catalog, file version, consent, current ownership and revision survive failed edits',async()=>{
  const owner=await user('Academic owner'), reader=await user('Academic reader');
  const {id,record,envelope}=await managedFixture(owner);
  const edit={...envelope,operation:randomUUID(),payload:{...envelope.payload,editId:id,expectedRevision:1,keepVersion:record.version}};
  for(const fields of [{title:''},{description:''},{sharingConfirmed:false},{semesterId:null},
    {offeringId:randomUUID()},{categoryId:'08000000-0000-4000-8000-000000000051'}]){
    await denied('submitDraft',owner,{...edit,payload:{...edit.payload,...fields}},'INVALID_ARGUMENT');
  }
  await denied('submitDraft',reader,{...edit,owner:reader.uid},'PERMISSION_DENIED');
  await denied('submitDraft',owner,{...edit,payload:{...edit.payload,keepVersion:undefined}},'FAILED_PRECONDITION');
  assert.equal((await db.doc('resources/'+id).get()).data().version,record.version);
  const second={...edit,operation:randomUUID(),payload:{...edit.payload,title:'Revised notes'}};
  assert.deepEqual(await ok('submitDraft',owner,second),{id,confirmed:true});
  await denied('submitDraft',owner,edit,'INVALID_ARGUMENT');
  const [r]=(await sql.query('select current_file,revision from campus_private.academic_resources where id=$1',[id])).rows;
  assert.equal(r.current_file,record.version);assert.equal(r.revision,2);
  await sql.query('update campus_private.catalog_items set active=false where id=$1',[edit.payload.categoryId]);
  try{
    await denied('submitDraft',owner,{...edit,payload:{...edit.payload,expectedRevision:2}},'INVALID_ARGUMENT');
    assert.ok((await ok('resourceLibrary',reader,{term:'Revised notes'})).items.some(row=>row.id===id&&row.type));
  }finally{await sql.query('update campus_private.catalog_items set active=true where id=$1',[edit.payload.categoryId]);}
});
test('Report remains private, reviewed documents stay visible and restriction notifies only the uploader',async()=>{
  const owner=await user('Academic alumni','Active',false,'Alumni'),reader=await user('Reviewer'),admin=await user('Authority','Active',true);
  const {id}=await managedFixture(owner,'Seminar handout');
  await ok('reportResource',reader,{id,reason:'Examine this handout'});
  const reportId=createHash('sha256').update('resource:'+reader.uid+':'+id).digest('hex');
  assert.equal((await db.doc('resources/'+id).get()).data().status,'Published');
  await ok('moderateResource',admin,{reportId,decision:'review',reason:'Check handout'});
  assert.equal((await ok('resourceLibrary',reader,{term:'Seminar handout'})).items[0].status,'Under Review');
  await ok('moderateResource',admin,{reportId,decision:'restrict',reason:'Reviewed'});
  assert.equal((await ok('resourceLibrary',reader,{term:'Seminar handout'})).items.length,0);
  const notices=(await db.collection('accounts/'+owner.uid+'/notifications').get()).docs.map(d=>d.data()).filter(n=>n.targetId===id);
  assert.equal(notices.length,1);assert.equal(notices[0].type,'resource');
  assert.ok(!JSON.stringify(notices[0]).includes(reader.uid));
});
