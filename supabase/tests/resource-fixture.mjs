// Embedded suites exercise the publication transaction after a validated stage.
// Actual Storage validation and delivery use the guarded service suite.
import {randomUUID} from 'node:crypto';
import {assert,db,ok,sql} from './database.mjs';
import {studentSelection} from '../integration/synthetic-catalog.mjs';
export async function managedFixture(owner,title='Programming notes') {
  const operation=randomUUID(),digest='b'.repeat(64);
  const [account]=(await sql.query('select epoch from campus_private.accounts where uid=$1',[owner.uid])).rows;
  const payload={title,description:'Week one notes',...studentSelection(),categoryId:'08000000-0000-4000-8000-000000000050',
    offeringId:'08000000-0000-4000-8000-000000000041',format:'pdf',size:123,digest,sharingConfirmed:true};
  const envelope={owner:owner.uid,epoch:Number(account.epoch),operation,kind:'resource',payload};
  const {stage}=await ok('beginAcademicUpload',owner,{...payload,operation});
  assert.ok(stage);
  await sql.query("update campus_private.academic_files set state='validated' where operation=$1",[operation]);
  const receipt=await ok('submitDraft',owner,envelope);
  assert.deepEqual(receipt,{id:operation,confirmed:true});
  return {id:operation,envelope,record:(await db.doc('resources/'+operation).get()).data()};
}
