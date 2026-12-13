import {catalogIds,cmsParts,studentSelection} from '../integration/synthetic-catalog.mjs';
// Policy and identity contract tests run entirely inside the in-memory test DB.
import test from 'node:test';
import { assert, db, sql, identity, ok, user, visible } from '../tests/database.mjs';

test('R1 / FR-111: protected post requires an eligible joined member', async () => {
  const author = await user('TEST author');
  const outsider = await user('TEST outsider');
  await db.doc('accounts/' + author.uid).update({ department:'TEST A' });
  await db.doc('accounts/' + outsider.uid).update({ department:'TEST B' });
  const community = 'p03-policy';
  await db.doc('communities/' + community).set({
    status:'Active', privacy:'Private', audience:'Department', department:'TEST A',
  });
  await db.doc('accounts/' + author.uid + '/memberships/' + community).set({communityId:community});
  // FR-111 requires administrative approval and an independently verified academic UUID.
  const admin=await user('TEST authority','Active',true), academic=studentSelection();
  await sql.query("insert into campus_private.academic_assignments(uid,department_id,program_id,semester_id,verified_by) values($1,$2,$3,$4,$5)",[author.uid,academic.departmentId,academic.programId,academic.semesterId,admin.uid]);
  await sql.query("insert into campus_private.community_scopes(id,audience,privacy,department_id,active) values($1,'Department','Private',$2,true)",[community,catalogIds.department]);
  await sql.query("insert into campus_private.community_memberships(community_id,uid,state,decided_by) values($1,$2,'Joined',$3)",[community,author.uid,admin.uid]);
  const post = 'communities/' + community + '/posts/fixture';
  await db.doc(post).set({ status:'Published', authorId:author.uid, content:'Synthetic fixture' });
  assert.equal(await visible(author,post),true);
  assert.equal(await visible(outsider,post),false);
});

test('R3 / FR-009: a verified current student receives the canonical Student role', async () => {
  const student = await identity('synthetic-phase03');
  await ok('registerAccount', student, {
    ...studentSelection(2),acceptPolicies:true, name:'TEST Student', ...cmsParts('9101'), category:'Student',
  });
  assert.equal((await db.doc('accounts/' + student.uid).get()).data().category,'Student');
});
