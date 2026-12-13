import test from 'node:test';
import { assert, db, denied, ok, suffix, user, visible } from './database.mjs';

test('communities', async () => {
  const admin = await user('CommunityAdmin', 'Active', true);
  const member = await user('CommunityMember');
  const data = {
    name: `Design circle ${suffix}`,
    description: 'A campus design community.',
    categoryId:'08000000-0000-4000-8000-000000000052',
    audience:'Campus',privacy:'General',
    icon: 'code',
    rules: 'Be respectful.\nNo spam.',
    operationId: 'create',
  };
  await denied('createCommunity', null, data, 'UNAUTHENTICATED');
  await denied('createCommunity', member, data, 'PERMISSION_DENIED');
  for (
    const invalid of [{ category: 'Unknown' }, { department: 'Unknown' }, { icon: 'unknown' }, {
      rules: 'x'.repeat(2001),
    }, { rules: 12 }]
  ) {
    await denied('createCommunity', admin, { ...data, ...invalid }, 'INVALID_ARGUMENT');
  }
  const first = await ok('createCommunity', admin, data);
  assert.equal((await ok('createCommunity', admin, data)).id, first.id);
  const saved = (await db.doc(`communities/${first.id}`).get()).data();
  for (const key of ['name', 'description', 'categoryId', 'audience','privacy', 'icon', 'rules']) {
    assert.equal(saved[key], data[key]);
  }
  const audits = await db.collection('auditLog').where('target', '==', first.id).get();
  assert.equal(audits.size, 1);
  await denied('createCommunity', admin, { ...data, operationId: 'duplicate' }, 'ALREADY_EXISTS');
  // F06/FR-029 now require an explicit catalog, audience, privacy and rules.
  await denied('createCommunity',admin,{name:'Missing scope',description:'Incomplete',operationId:'legacy'},'INVALID_ARGUMENT');
  assert.equal(await visible(member, `communities/${first.id}`), true);
});
