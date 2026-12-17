import { fixtureAccount } from '../integration/synthetic-account.mjs';
import test from 'node:test';
import { people, seedCampus } from '../demo-fixtures.mjs';
import { assert, db, sql, ok, denied,newSession } from './database.mjs';
test('local demo creates the six roles and preserves review changes on rerun', async () => {
  const provision=async p=>{
    await sql.query('insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())',[p.uid,p.email]);
    await fixtureAccount(sql.query.bind(sql),{uid:p.uid,role:p.admin?'Admin':p.category,status:p.status,cms:p.cmsId,details:{name:p.name}});
    const person={uid:p.uid};await newSession(person);return person.sessionId;
  };
  assert.equal(await seedCampus(provision), true);
  const [student, senior, alumni, pending, suspended, admin] = people;
  assert.equal((await db.collection('accounts').get()).size, 6);
  assert.equal((await db.doc('accounts/' + pending.uid).get()).data().status, 'Pending Admin Review');
  assert.equal((await db.doc('accounts/' + suspended.uid).get()).data().status, 'Suspended');
  assert.equal((await db.doc('accounts/'+admin.uid).get()).data().category, 'Admin');
  const [chat] = (await db.collection('conversations').where('status', '==', 'Accepted').get()).docs;
  // FR-060 now requires a current participant session to fetch the page.
  for(const p of [student,senior,alumni]) await newSession(p);
  for(const p of [student,alumni])assert.equal((await ok('directHistory',p,{id:chat.id})).rows.length,2);
  await denied('directHistory',senior,{id:chat.id},'PERMISSION_DENIED');
  await db.doc('projects/demo-review-planner').update({ title: 'Changed in review' });
  assert.equal(await seedCampus(provision), false);
  assert.equal((await db.doc('projects/demo-review-planner').get()).data().title, 'Changed in review');
});
