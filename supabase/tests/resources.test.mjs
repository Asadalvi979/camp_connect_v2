import { createHash } from 'node:crypto';
import test from 'node:test';
import {
  assert,
  checkWriteDenied,
  db,
  denied,
  digest,
  ok,
  suffix,
  Timestamp,
  user,
  visible,
} from './database.mjs';

test('resources', async () => {
  const [owner, reader, outsider, inactive, admin] = await Promise.all([
    user('Owner'),
    user('Reader'),
    user('Outsider'),
    user('Inactive', 'Suspended'),
    user('Admin', 'Active', true),
  ]);
  await db.doc(`accounts/${owner.uid}`).update({
    department: 'Software Engineering',
    bio: 'Public bio',
    skills: 'Flutter',
    email: 'PRIVATE',
    cmsId: 'PRIVATE',
  });
  const input = {
    id: `library-${suffix}`,
    title: 'Testing notes',
    description: 'A practical guide to software testing.',
    course: 'BSSE',
    semester: 4,
    url: 'https://drive.google.com/file/d/abcdefghijk123/view?resourcekey=0-key',
    subject: 'Software Testing',
    department: 'Software Engineering',
    type: 'Notes',
    academicSession: 'F24',
    tags: ['testing', 'quality'],
  };
  for (
    const invalid of [{ type: 'Wrong' }, { tags: ['x'.repeat(31)] }, { tags: Array(9).fill('tag') }, {
      subject: 'x'.repeat(101),
    }, { url: 'https://drive.google.com/drive/folders/abcdefghijk123' }]
  ) await denied('saveResource', owner, { ...input, ...invalid }, 'INVALID_ARGUMENT');
  await ok('saveResource', owner, { ...input, authorCategory: 'Admin' });
  const ref = db.doc(`resources/${input.id}`);
  let d = (await ref.get()).data();
  assert.equal(d.authorCategory, 'Junior Student');
  assert.deepEqual(d.tags, input.tags);
  const legacy = { ...input };
  for (const key of ['type', 'subject', 'department', 'academicSession', 'tags']) delete legacy[key];
  await ok('saveResource', owner, legacy);
  d = (await ref.get()).data();
  assert.equal(d.subject, input.subject);
  assert.deepEqual(d.tags, input.tags);
  await denied('saveResource', reader, input, 'PERMISSION_DENIED');
  await denied('setResourceSaved', inactive, { id: input.id, saved: true }, 'PERMISSION_DENIED');
  await denied('setResourceSaved', reader, { id: input.id, saved: 'yes' }, 'INVALID_ARGUMENT');
  await ok('setResourceSaved', reader, { id: input.id, saved: true });
  await ok('setResourceSaved', reader, { id: input.id, saved: true });
  const bookmark = `accounts/${reader.uid}/savedResources/${input.id}`;
  assert.equal(await visible(reader, bookmark), true);
  assert.equal(await visible(outsider, bookmark), false);
  await checkWriteDenied(reader, `${bookmark}`);
  let saved = await ok('listSavedResources', reader, {});
  assert.equal(saved.resources.length, 1);
  assert.equal(saved.resources[0].subject, input.subject);
  assert.equal((await ok('listSavedResources', outsider, {})).resources.length, 0);
  const profile = await ok('getResourceAuthor', reader, { id: input.id });
  assert.equal(profile.name, 'Owner');
  assert.equal(profile.bio, 'Public bio');
  assert.equal(profile.email, undefined);
  assert.equal(profile.cmsId, undefined);
  await ok('reportResource', reader, { id: input.id, reason: 'Broken link: file was deleted.' });
  const reportId = createHash('sha256').update(`resource:${reader.uid}:${input.id}`).digest('hex');
  await ok('moderateResource', admin, { reportId, decision: 'dismiss' });
  await ok('reportResource', reader, { id: input.id, reason: 'Access denied: permissions changed.' });
  assert.equal((await db.doc(`reports/${reportId}`).get()).data().status, 'Open');
  await ok('removeResource', owner, { id: input.id });
  saved = await ok('listSavedResources', reader, {});
  assert.deepEqual(saved.resources, [{ id: input.id, unavailable: true }]);
  await denied('getResourceAuthor', reader, { id: input.id }, 'NOT_FOUND');
  await denied('setResourceSaved', reader, { id: input.id, saved: true }, 'NOT_FOUND');
  await ok('setResourceSaved', reader, { id: input.id, saved: false });
  assert.equal((await ok('listSavedResources', reader, {})).resources.length, 0);
  for (let i = 0; i < 31; i++) {
    await db.doc(`accounts/${reader.uid}/savedResources/paged-${i.toString().padStart(2, '0')}`).set({
      resourceId: `paged-${i}`,
      createdAt: Timestamp.now(),
    });
  }
  const page1 = await ok('listSavedResources', reader, {}),
    page2 = await ok('listSavedResources', reader, { cursor: page1.cursor });
  assert.equal(page1.resources.length, 30);
  assert.equal(page2.resources.length, 1);
  assert.equal(page2.cursor, null);
});
