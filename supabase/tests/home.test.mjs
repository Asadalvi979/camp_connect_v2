import test from 'node:test';
import { assert, db, denied, ok, sql, suffix, Timestamp, user } from './database.mjs';

test('home', async () => {
  const [viewer, mentor, outsider, inactive] = await Promise.all([
    user('Viewer'),
    user('Mentor'),
    user('Outsider'),
    user('Inactive', 'Suspended'),
  ]);
  const now = Timestamp.now(),
    future = Timestamp.fromMillis(Date.now() + 86400000),
    past = Timestamp.fromMillis(Date.now() - 86400000);
  await denied('getHomeOverview', null, {}, 'UNAUTHENTICATED');
  await denied('getHomeOverview', inactive, {}, 'PERMISSION_DENIED');
  const prefix = `home-${suffix}`;
  for (
    const [id, requesterId, mentorId] of [['sent', viewer.uid, mentor.uid], [
      'received',
      outsider.uid,
      viewer.uid,
    ], ['private', outsider.uid, mentor.uid]]
  ) {
    const ref = db.doc(`mentorshipRequests/${prefix}-${id}`);
    await ref.set({
      requesterId,
      mentorId,
      requesterName: 'Requester',
      mentorName: 'Mentor',
      status: 'Accepted',
      updatedAt: now,
    });
    await ref.collection('sessions').doc('future').set({
      title: `${id} session`,
      status: 'Proposed',
      proposedBy: id === 'received' ? outsider.uid : mentor.uid,
      startsAt: future,
      updatedAt: now,
      mode: 'Online',
      durationMinutes: 30,
    });
    await ref.collection('sessions').doc('past').set({
      title: 'PAST SESSION',
      status: 'Confirmed',
      startsAt: past,
    });
  }
  const communityId = `${prefix}-joined`, otherId = `${prefix}-other`;
  for (const id of [communityId, otherId]) {
    await sql.query("insert into campus_private.community_scopes(id,audience,privacy,active) values($1,'Campus','General',true)",[id]);
    await db.doc(`communities/${id}`).set({ name: id, status: 'Active' });
    await db.doc(`communities/${id}/posts/public`).set({
      content: id === communityId ? 'Joined community content' : 'PRIVATE_UNJOINED_CONTENT',
      authorName: 'Member',authorId:viewer.uid,
      status: 'Published',
      createdAt: now,
    });
    await db.doc(`communities/${id}/posts/removed`).set({
      content: 'REMOVED_POST',
      status: 'Removed',
      createdAt: now,
    });
  }
  await ok('setCommunityMembership',viewer,{communityId,join:true});
  await db.doc(`conversations/${prefix}-request`).set({
    participants: [viewer.uid, mentor.uid],
    recipientId: viewer.uid,
    requesterId: mentor.uid,
    status: 'Pending',
    names: { [mentor.uid]: 'Mentor' },
    updatedAt: now,
  });
  await db.doc(`conversations/${prefix}-blocked`).set({
    participants: [viewer.uid, outsider.uid],
    recipientId: viewer.uid,
    requesterId: outsider.uid,
    status: 'Pending',
    names: { [outsider.uid]: 'BLOCKED_NAME' },
    blockedBy: { [viewer.uid]: true },
    updatedAt: now,
  });
  await db.doc(`projects/${prefix}-project`).set({
    title: 'My team project',
    visibility: 'Published',
    status: 'Open',
    members: [viewer.uid],
    ownerId: viewer.uid,
    updatedAt: now,
  });
  await db.doc(`projects/${prefix}-private`).set({
    title: 'PRIVATE_PROJECT',
    visibility: 'Published',
    status: 'Open',
    members: [outsider.uid],
    updatedAt: now,
  });
  await db.doc(`projectApplications/${prefix}`).set({
    projectId: `${prefix}-project`,
    projectTitle: 'My team project',
    ownerId: viewer.uid,
    applicantId: outsider.uid,
    status: 'Pending',
    updatedAt: now,
  });
  for (const [name, status] of [['saved', 'Published'], ['removed', 'Removed']]) {
    await db.doc(`resources/${prefix}-${name}`).set({
      title: name === 'saved' ? 'Saved study guide' : 'REMOVED_RESOURCE',
      status,
      subject: 'Testing',
      course: 'BSSE',
    });
    await db.doc(`accounts/${viewer.uid}/savedResources/${prefix}-${name}`).set({ createdAt: now });
  }
  await db.doc(`projects/${prefix}-finished`).set({
    title: 'FINISHED_PROJECT',
    visibility: 'Published',
    status: 'Completed',
    members: [viewer.uid],
    ownerId: viewer.uid,
    updatedAt: now,
  });
  const home = await ok('getHomeOverview', viewer, { uid: outsider.uid });
  assert.deepEqual(home.unavailable, []);
  assert.equal(home.sessions.length, 2);
  assert.equal(home.activity.length, 1);
  assert.equal(home.saved.length, 1);
  assert.equal(home.projects.length, 1);
  assert.ok(home.actions.some((a) => a.kind === 'messages'));
  assert.ok(home.actions.some((a) => a.kind === 'project'));
  assert.equal(home.actions.filter((a) => a.kind === 'session').length, 2);
  for (
    const secret of [
      'PAST SESSION',
      'PRIVATE_UNJOINED_CONTENT',
      'REMOVED_POST',
      'BLOCKED_NAME',
      'PRIVATE_PROJECT',
      'REMOVED_RESOURCE',
      'private session',
      'FINISHED_PROJECT',
    ]
  ) assert.ok(!JSON.stringify(home).includes(secret), secret);
  const empty = await user('Empty');
  const overview = await ok('getHomeOverview', empty, {});
  for (const k of ['actions', 'sessions', 'activity', 'projects', 'saved', 'applications']) {
    assert.deepEqual(overview[k], []);
  }
});
