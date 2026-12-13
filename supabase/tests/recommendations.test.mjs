import {sql} from './database.mjs';
import test from 'node:test';
import { assert, checkWriteDenied, db, denied, ok, suffix, Timestamp, user, visible } from './database.mjs';

test('recommendations', async () => {
  const [viewer, owner, other, inactive] = await Promise.all([
    user('Viewer'),
    user('Owner','Active',false,'Alumni'),
    user('Other'),
    user('Inactive', 'Suspended'),
  ]);
  const now = Timestamp.now();
  await db.doc(`accounts/${viewer.uid}`).update({
    department: 'Engineering',
    semester: 2,
    skills: 'Flutter',
  });
  await db.doc(`accounts/${owner.uid}`).update({
    department: 'Engineering',
    skills: `Flutter, topic${suffix}`,
  });
  await denied('getRecommendations', null, {}, 'UNAUTHENTICATED');
  await denied('getRecommendations', inactive, {}, 'PERMISSION_DENIED');
  await denied(
    'saveRecommendationInterests',
    viewer,
    { interests: Array(13).fill('AI') },
    'INVALID_ARGUMENT',
  );
  await denied(
    'setRecommendationFeedback',
    viewer,
    { action: 'hide', kind: 'resource', id: '../other' },
    'INVALID_ARGUMENT',
  );
  await ok('saveRecommendationInterests', viewer, { interests: [`topic${suffix}`, `TOPIC${suffix}`] });
  const prefix = `recommend-${suffix}`;
  for (
    const [name, status, authorId] of [['one', 'Published', owner.uid], ['two', 'Published', owner.uid], [
      'removed',
      'Removed',
      owner.uid,
    ], ['own', 'Published', viewer.uid]]
  ) {
    await db.doc(`resources/${prefix}-${name}`).set({
      title: `Flutter ${name}`,
      description: 'Learn Flutter',
      status,
      authorId,
      course: 'BSSE',
      semester: 2,
      department: 'Engineering',
      subject: `Flutter topic${suffix}`,
      type: 'Notes',
      fileAvailable:true,
      createdAt: now,
    });
  }
  await db.doc(`projects/${prefix}`).set({
    title: 'Flutter project',
    description: 'Build a Flutter app',
    status: 'Open',
    visibility: 'Published',
    ownerId: owner.uid,
    members: [owner.uid],
    capacity: 3,
    skills: 'Flutter',
    createdAt: now,
  });
  await sql.query("insert into campus_private.community_scopes(id,audience,privacy,active) values($1,'Campus','General',true)",[prefix]);
  await db.doc(`communities/${prefix}`).set({
    name: 'Flutter club',
    description: 'Learn Flutter',
    status: 'Active',
    category: 'Technology',
  });
  let feed = await ok('getRecommendations', viewer, { uid: other.uid });
  assert.deepEqual(feed.unavailable, []);
  assert.deepEqual(feed.interests, [`topic${suffix}`]);
  assert.equal(new Set(feed.items.map((i) => i.kind + ':' + i.id)).size, feed.items.length);
  const resource = feed.items.find((i) => i.id === `${prefix}-one`);
  assert.ok(resource);
  assert.equal(resource.reason, `Matches your interest in topic${suffix}`);
  assert.ok(!feed.items.some((i) => [`${prefix}-removed`, `${prefix}-own`].includes(i.id)));
  const mentor = feed.items.find((i) => i.id === owner.uid);
  assert.ok(mentor);
  assert.equal(mentor.mentor.email, undefined);
  assert.ok(!JSON.stringify(feed).includes('SECRET'));
  await ok('setRecommendationFeedback', viewer, { action: 'hide', kind: 'resource', id: resource.id });
  feed = await ok('getRecommendations', viewer, {});
  assert.ok(!feed.items.some((i) => i.id === resource.id));
  assert.equal(feed.hiddenCount, 1);
  const pref = `accounts/${viewer.uid}/preferences/recommendations`;
  assert.equal(await visible(other, pref), false);
  await checkWriteDenied(viewer, `${pref}`);
  await ok('setRecommendationFeedback', viewer, { action: 'undo', kind: 'resource', id: resource.id });
  await ok('setRecommendationFeedback', viewer, { action: 'less', kind: 'resource' });
  feed = await ok('getRecommendations', viewer, {});
  assert.ok(feed.items.filter((i) => i.kind === 'resource').length <= 1);
  await ok('setRecommendationFeedback', viewer, { action: 'reset' });
  feed = await ok('getRecommendations', viewer, {});
  assert.deepEqual(feed.less, []);
  assert.equal(feed.hiddenCount, 0);
  assert.deepEqual(feed.interests, [`topic${suffix}`]);
  await db.doc(`accounts/${viewer.uid}/savedResources/${resource.id}`).set({ createdAt: now });
  await db.doc(`accounts/${viewer.uid}/memberships/${prefix}`).set({ joinedAt: now });
  await db.doc(`projectApplications/${prefix}`).set({
    applicantId: viewer.uid,
    projectId: prefix,
    status: 'Pending',
  });
  await db.doc(`conversations/${prefix}`).set({
    participants: [viewer.uid, owner.uid],
    blockedBy: { [viewer.uid]: true },
  });
  feed = await ok('getRecommendations', viewer, {});
  assert.ok(!feed.items.some((i) => i.id === resource.id || i.id === prefix || i.id === owner.uid));
  await ok('saveRecommendationInterests', viewer, { interests: [] });
  feed = await ok('getRecommendations', viewer, {});
  assert.deepEqual(feed.interests, []);
});
