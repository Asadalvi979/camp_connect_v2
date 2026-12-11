import test from 'node:test';
import {
  assert,
  checkWriteDenied,
  db,
  denied,
  ok,
  sql,
  suffix, newSession,
  Timestamp,
  user,
  visible,
} from './database.mjs';

test('administration', async () => {
  const [member, senior, pending, admin, otherAdmin] = await Promise.all([
    user('Member','Active',false,'Student','Junior Student'),
    user('Senior','Active',false,'Student','Senior Student'),
    user('Pending', 'Pending Admin Review',false,'Alumni'),
    user('Admin', 'Active', true),
    user('OtherAdmin', 'Active', true),
  ]);
  const change = {
    uid: member.uid,
    status: 'Suspended',
    reason: 'Review requested by campus administration.',
    version: 1,
    operationId: 'suspend',
  };
  await denied('setMemberStatus', member, change, 'PERMISSION_DENIED');
  await denied('setMemberStatus', admin, { ...change, uid: admin.uid }, 'PERMISSION_DENIED');
  await denied('setMemberStatus', admin, { ...change, uid: otherAdmin.uid }, 'PERMISSION_DENIED');
  await denied(
    'setMemberStatus',
    admin,
    { ...change, uid: pending.uid, status: 'Active' },
    'FAILED_PRECONDITION',
  );
  await denied('setMemberStatus', admin, { ...change, reason: '' }, 'INVALID_ARGUMENT');
  await ok('setMemberStatus', admin, change);
  await denied('setMemberStatus', admin, change,'ABORTED');
  assert.equal((await db.doc(`accounts/${member.uid}`).get()).data().statusVersion, 2);
  const updates = await db.collection(`accounts/${member.uid}/notifications`).get();
  assert.equal(updates.size, 1);
  assert.equal(await visible(member, `accounts/${member.uid}/notifications/${updates.docs[0].id}`), true);
  assert.equal(await visible(senior, `accounts/${member.uid}/notifications/${updates.docs[0].id}`), false);
  await ok('markNotificationsRead', member, { ids: [updates.docs[0].id] });
  await denied('saveProject', member, {
    id: 'suspended',
    title: 'Test',
    description: 'Test',
    skills: 'Test',
    roles: 'Test',
    capacity: 2,
    status: 'Open',
  }, 'PERMISSION_DENIED');
  await denied('setMemberStatus', admin, { ...change, status: 'Active', operationId: 'stale' }, 'ABORTED');
  await ok('setMemberStatus', admin, { ...change, status: 'Active', version: 2, operationId: 'restore' });
  await ok('setMemberStatus', admin, {
    ...change,
    status: 'Deactivated',
    version: 3,
    operationId: 'deactivate',
  });
  await ok('setMemberStatus', admin, {
    ...change,
    status: 'Active',
    version: 4,
    operationId: 'restore-again',
  });
  assert.equal(await visible(member,'accounts/'+member.uid),false);
  await newSession(member);
  await ok('assignReview',admin,{uid:pending.uid,version:1});
  await ok('reviewAlumni', admin, {
    version:2,fields:['graduationYear'],
    uid: pending.uid,
    decision: 'information',
    reason: 'Confirm your graduation year.',
  });
  const notice = (await db.collection(`accounts/${pending.uid}/notifications`).get()).docs[0];
  assert.equal(notice.data().type, 'account');
  assert.equal(await visible(pending, notice.ref.path), true);
  await ok('markNotificationsRead', pending, { ids: [notice.id] });
  // More than one delivery page, with distinct audience/status exclusions.
  let lastRecipient;
  for (let i=0;i<105;i++) {
    lastRecipient=await user('Broadcast'+i,'Active',false,'Student','Junior Student');
  }
  const a = {
    id: `notice-${suffix}`,
    title: 'Campus workshop',
    body: 'Join the Flutter workshop on campus.',
    audience: ['Junior Student'],
    status: 'Draft',
    version: 0,
    operationId: 'draft',
  };
  await denied('saveAnnouncement', member, a, 'PERMISSION_DENIED');
  await ok('saveAnnouncement', admin, a);
  assert.equal(await visible(member, `announcements/${a.id}`), false);
  assert.equal(await visible(admin, `announcements/${a.id}`), true);
  assert.equal((await db.doc(`announcements/${a.id}`).get()).data().issuedBy, 'Campus Administration');
  const published = {
    ...a,
    status: 'Published',
    version: 1,
    operationId: 'publish',
    expiresAt: new Date(Date.now() + 3600000).toISOString(),
  };
  await ok('saveAnnouncement', admin, published);
  await ok('saveAnnouncement', admin, published);
  assert.equal(await visible(member, `announcements/${a.id}`), true);
  assert.equal(await visible(senior, `announcements/${a.id}`), false);
  assert.equal(await visible(pending, `announcements/${a.id}`), false);
  const delivery = await db.doc(`accounts/${member.uid}/notifications/announcement-${a.id}`).get();
  assert.ok(delivery.exists);
  assert.equal(
    (await db.doc(`accounts/${senior.uid}/notifications/announcement-${a.id}`).get()).exists,
    false,
  );
  assert.equal(
    (await db.doc(`accounts/${pending.uid}/notifications/announcement-${a.id}`).get()).exists,
    false,
  );
  assert.ok(
    (await db.doc(`accounts/${lastRecipient.uid}/notifications/announcement-${a.id}`).get()).exists,
  );
  await ok('markNotificationsRead', member, { ids: [delivery.id] });
  assert.equal((await delivery.ref.get()).data().read, true);
  await denied(
    'saveAnnouncement',
    admin,
    { ...published, title: 'Stale edit', operationId: 'stale-edit' },
    'ABORTED',
  );
  await denied('saveAnnouncement', admin, {
    ...published,
    version: 2,
    audience: ['Senior Student'],
    operationId: 'audience-edit',
  }, 'FAILED_PRECONDITION');
  await ok('saveAnnouncement', admin, {
    ...published,
    version: 2,
    operationId: 'edit',
    body: 'Updated workshop details.',
    expiresAt: null,
  });
  assert.equal((await db.doc(`announcements/${a.id}`).get()).data().expiresAt, null);
  assert.equal((await delivery.ref.get()).data().read, true);
  await ok('saveAnnouncement', admin, {
    ...published,
    version: 3,
    status: 'Withdrawn',
    operationId: 'withdraw',
  });
  assert.equal(await visible(member, `announcements/${a.id}`), false);
  await denied(
    'saveAnnouncement',
    admin,
    { ...published, version: 4, operationId: 'restore-announcement' },
    'FAILED_PRECONDITION',
  );
  const timed = {
    id: `timed-${suffix}`,
    title: 'Scheduled workshop',
    body: 'See the workshop details.',
    audience: ['Junior Student'],
    status: 'Scheduled',
    type: 'Event',
    priority: 'Urgent',
    issuedBy: 'Examination Office',
    actionLabel: 'Register',
    actionUrl: 'https://example.edu/register',
    scheduledAt: new Date(Date.now() + 60000).toISOString(),
    expiresAt: new Date(Date.now() + 180000).toISOString(),
    version: 0,
    operationId: 'schedule',
  };
  await denied('saveAnnouncement', member, timed, 'PERMISSION_DENIED');
  await denied('saveAnnouncement', admin, { ...timed, actionUrl: 'http://example.edu' }, 'INVALID_ARGUMENT');
  await denied('saveAnnouncement', admin, { ...timed, type: 'Other' }, 'INVALID_ARGUMENT');
  await denied('saveAnnouncement', admin, { ...timed, issuedBy: '' }, 'INVALID_ARGUMENT');
  await denied('saveAnnouncement', admin, { ...timed, issuedBy: 'x'.repeat(101) }, 'INVALID_ARGUMENT');
  await denied(
    'saveAnnouncement',
    admin,
    { ...timed, expiresAt: new Date(Date.now() + 10000).toISOString() },
    'INVALID_ARGUMENT',
  );
  await ok('saveAnnouncement', admin, timed);
  assert.equal(await visible(member, `announcements/${timed.id}`), false);
  const timedDoc = (await db.doc(`announcements/${timed.id}`).get()).data();
  assert.equal(timedDoc.priority, 'Urgent');
  assert.equal(timedDoc.issuedBy, 'Examination Office');
  assert.equal(timedDoc.actionLabel, 'Register');
  const timedRef = db.doc('announcements/' + timed.id);
  await timedRef.update({ scheduledAt: Timestamp.fromMillis(Date.now() - 1000) });
  await sql.exec('select campus_private.tick_announcements()');
  assert.equal((await db.doc(`announcements/${timed.id}`).get()).data().status, 'Published');
  assert.equal(await visible(member, `announcements/${timed.id}`), true);
  await sql.exec('select campus_private.tick_announcements()');
  assert.equal(
    (await db.collection('accounts/' + member.uid + '/notifications').where('targetId', '==', timed.id).get())
      .size,
    1,
  );
  await timedRef.update({ expiresAt: Timestamp.fromMillis(Date.now() - 1000) });
  await sql.exec('select campus_private.tick_announcements()');
  assert.equal((await db.doc(`announcements/${timed.id}`).get()).data().status, 'Expired');
  assert.equal(await visible(member, `announcements/${timed.id}`), false);
  await checkWriteDenied(admin, `announcements/forged`);
});
