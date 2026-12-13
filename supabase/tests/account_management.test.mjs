import {cmsParts,studentSelection} from '../integration/synthetic-catalog.mjs';
import test from 'node:test';
import { assert, denied, identity, ok, sql, user, visible } from './database.mjs';

test('F01 and F02 require recorded academic fields and preserve the generated identifier', async () => {
  const student = await identity('academic');
  const form = {
    category: 'Student',
    ...studentSelection(2),
    name: 'Fixture',
    ...cmsParts('0044'),
    acceptPolicies: true,
  };
  for (const missing of ['departmentId', 'programId','semesterId','acceptPolicies']) {
    const partial = { ...form };
    delete partial[missing];
    await denied('registerAccount', student, partial, 'INVALID_ARGUMENT');
  }
  await ok('registerAccount', student, form);
  const profile = await ok('personalProfile', student, {});
  assert.equal(profile.cmsId, 'F24-BSSE-0044');
  assert.equal(profile.degree, 'Test · Software Engineering');
});
test('hidden values remain owner-only and visibility is editable on incomplete legacy profiles', async () => {
  const owner = await user('Legacy'),
    member = await user('Member');
  await ok('saveProfile', owner, { revision: 0, showBio: false, showLinks: false });
  await ok('saveProfile', owner, {
    name: 'Legacy',
    revision: 1,
    bio: 'Private value',
    links: 'https://example.test/about',
    interests: 'Art',
    skills: 'Dart',
  });
  assert.ok(await visible(member, 'profiles/' + owner.uid));
  const {
    rows: [{ data }],
  } = await sql.query("select data from public.campus_records where collection='profiles' and id=$1", [
    owner.uid,
  ]);
  assert.equal(data.bio, '');
  assert.equal(data.links, '');
  assert.equal(data.email, undefined);
  assert.equal(data.cmsId, undefined);
  assert.equal((await ok('personalProfile', owner, {})).bio, 'Private value');
  await denied('saveProfile', owner, { revision: 1, showBio: true }, 'ABORTED');
  await denied('saveProfile', owner, { revision: 2, category: 'Admin' }, 'INVALID_ARGUMENT');
  await denied(
    'saveProfile',
    owner,
    { revision: 2, links: 'https://person:secret@example.test' },
    'INVALID_ARGUMENT',
  );
  await ok('saveProfile', owner, { revision: 2, showBio: true });
});
test('deletion and graduation requests are owned and preserve existing relationships', async () => {
  const owner = await user('Student'),
    admin = await user('Admin', 'Active', true),
    other = await user('Other');
  for (let i = 0; i < 2; i++) await ok('requestAccountReview', owner, { kind: 'deletion' });
  assert.equal((await ok('personalProfile', owner, {})).requests.length, 1);
  assert.equal((await ok('personalProfile', other, {})).requests.length, 0);
  await ok('requestAccountReview', owner, { kind: 'graduation', email: 'test@example.test' });
  const [r] = (await ok('graduationQueue', admin, {})).requests;
  await denied(
    'reviewGraduation',
    other,
    { id: r.id, year: '2025', reference: 'review' },
    'PERMISSION_DENIED',
  );
  await ok('reviewGraduation', admin, { id: r.id, year: '2025', reference: 'review' });
  assert.equal((await ok('personalProfile', owner, {})).category, 'Student');
  await denied('reviewGraduation', admin, { id: r.id, year: '2025', reference: 'repeat' }, 'ABORTED');
});
