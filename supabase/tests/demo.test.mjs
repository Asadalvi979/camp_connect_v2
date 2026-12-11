import { fixtureAccount } from '../integration/synthetic-account.mjs';
import test from 'node:test';
import { people, seedCampus } from '../demo-fixtures.mjs';
import { assert, db, sql, visible } from './database.mjs';
test('local demo creates the six roles and preserves review changes on rerun', async () => {
  const provision=async p=>{
    await sql.query('insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())',[p.uid,p.email]);
    await fixtureAccount(sql.query.bind(sql),{uid:p.uid,role:p.admin?'Admin':p.category,status:p.status,cms:p.cmsId,details:{name:p.name}});
  };
  assert.equal(await seedCampus(provision), true);
  const [student, senior, alumni, pending, suspended, admin] = people;
  assert.equal((await db.collection('accounts').get()).size, 6);
  assert.equal((await db.doc('accounts/' + pending.uid).get()).data().status, 'Pending Admin Review');
  assert.equal((await db.doc('accounts/' + suspended.uid).get()).data().status, 'Suspended');
  assert.equal((await db.doc('accounts/'+admin.uid).get()).data().category, 'Admin');
  const [chat] = (await db.collection('conversations').where('status', '==', 'Accepted').get()).docs;
  const messages = (await chat.ref.collection('messages').get()).docs;
  assert.equal(messages.length, 2);
  assert.equal(await visible(student, messages[0].ref.path), true);
  assert.equal(await visible(alumni, messages[0].ref.path), true);
  assert.equal(await visible(senior, messages[0].ref.path), false);
  await db.doc('projects/demo-review-planner').update({ title: 'Changed in review' });
  assert.equal(await seedCampus(provision), false);
  assert.equal((await db.doc('projects/demo-review-planner').get()).data().title, 'Changed in review');
});
