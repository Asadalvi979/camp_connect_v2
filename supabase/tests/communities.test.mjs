import test from 'node:test';
import { assert, db, denied, ok, suffix, user, visible } from './database.mjs';

test('communities', async () => {
  const admin = await user('CommunityAdmin', 'Active', true);
  const member = await user('CommunityMember');
  const data = {
    name: `Design circle ${suffix}`,
    description: 'A campus design community.',
    category: 'Programming',
    department: 'BSSE',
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
  for (const key of ['name', 'description', 'category', 'department', 'icon', 'rules']) {
    assert.equal(saved[key], data[key]);
  }
  const audits = await db.collection('auditLog').where('target', '==', first.id).get();
  assert.equal(audits.size, 1);
  await denied('createCommunity', admin, { ...data, operationId: 'duplicate' }, 'ALREADY_EXISTS');
  const legacy = await ok('createCommunity', admin, {
    name: `Legacy ${suffix}`,
    description: 'Existing client',
    operationId: 'legacy',
  });
  const old = (await db.doc(`communities/${legacy.id}`).get()).data();
  assert.equal(old.category, 'General');
  assert.equal(old.department, 'All Departments');
  assert.equal(old.icon, 'groups');
  assert.equal(old.rules, '');
  assert.equal(await visible(member, `communities/${first.id}`), true);
});
