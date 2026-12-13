import {cmsParts,studentSelection} from '../integration/synthetic-catalog.mjs';
import test from 'node:test';
import {assert,call,db,denied,identity,ok,sql,user,visible} from './database.mjs';

test('identity domains, projections, trusted grants and fail-closed roles',async()=>{
  for(const [address,valid] of [
    ['S.Atif+lab@STUDENT.RIPHAHSAHIWAL.EDU.PK',true],['a..b@student.riphahsahiwal.edu.pk',false],
    ['a@student.riphahsahiwal.edu.pk.evil.test',false],['a@@student.riphahsahiwal.edu.pk',false],
    ['@student.riphahsahiwal.edu.pk',false],
  ])assert.equal((await sql.query('select campus_private.student_address($1) ok',[address])).rows[0].ok,valid);
  const typed=await identity('applicant');
  const fields={category:'Student',...studentSelection(8),...cmsParts('1987'),name:'Test member',acceptPolicies:true};
  for(const overrides of [{category:'Unknown'},{category:'Admin'},{acceptPolicies:false},{acceptedAt:1},{reviewer:'self'}]){
    await denied('registerAccount',typed,{...fields,...overrides},'INVALID_ARGUMENT');
  }
  await ok('registerAccount',typed,fields);
  const other=await identity('other');
  await denied('registerAccount',other,{...fields,cmsId:'f24-bsse-1987'},'ALREADY_EXISTS');
  const member=await user('observer');
  await db.doc('profiles/'+typed.uid).set({name:'Safe name',category:'Student'});
  assert.ok(await visible(member,'profiles/'+typed.uid));
  assert.equal(await visible(member,'accounts/'+typed.uid),false);
  await db.doc('profiles/'+typed.uid).update({email:'synthetic@example.test'});
  assert.equal(await visible(member,'profiles/'+typed.uid),false);
  await assert.rejects(db.doc('accounts/'+typed.uid).update({category:'Admin'}),{code:'42501'});
  await denied('saveAnnouncement',{...typed,token:{admin:true}},{},'PERMISSION_DENIED');
  await sql.transaction(async tx=>{
    await tx.exec('set local role authenticated');
    await assert.rejects(tx.query('select * from campus_private.consents'),{code:'42501'});
  }).catch(e=>{if(e.code!=='25P02')throw e;});
  for (const name of ['operator_admin','change_identity','register_identity','project_identity','import_identities']){
    const result=await sql.query(`select has_function_privilege('authenticated',p.oid,'execute') allowed
      from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='campus_private' and p.proname=$1`,[name]);
    assert.deepEqual(result.rows,[{allowed:false}]);
  }
  assert.equal((await call('registerAccount',typed,fields)).result.status,'Active');
});
