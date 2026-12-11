// Policy and identity contract tests run entirely inside the in-memory test DB.
import test from 'node:test';
import { assert, db, identity, ok, user, visible } from '../tests/database.mjs';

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
  const post = 'communities/' + community + '/posts/fixture';
  await db.doc(post).set({ status:'Published', authorId:author.uid, content:'Synthetic fixture' });
  assert.equal(await visible(author,post),true);
  assert.equal(await visible(outsider,post),false);
});

test('R3 / FR-009: a verified current student receives the canonical Student role', async () => {
  const student = await identity('synthetic-phase03');
  await ok('registerAccount', student, {
    acceptPolicies:true, name:'TEST Student', cmsId:'F24-BSSE-9101', category:'Student', semester:2,
  });
  assert.equal((await db.doc('accounts/' + student.uid).get()).data().category,'Student');
});
