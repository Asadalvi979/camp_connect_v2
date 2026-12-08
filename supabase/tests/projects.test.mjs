import test from 'node:test';
import {
  assert,
  call,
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

test('projects', async () => {
  const [owner, first, second, other, inactive, admin] = await Promise.all([
    user('Owner'),
    user('First'),
    user('Second'),
    user('Other'),
    user('Inactive', 'Pending Admin Review'),
    user('Admin', 'Active', true),
  ]);
  const projectId = `project-${suffix}`,
    project = {
      id: projectId,
      title: 'Campus app',
      description: 'Build a useful campus tool.',
      skills: 'Flutter, Supabase',
      roles: 'Developer, designer',
      capacity: 2,
      status: 'Open',
    };
  await denied('saveProject', null, project, 'UNAUTHENTICATED');
  await denied('saveProject', inactive, project, 'PERMISSION_DENIED');
  await denied('saveProject', owner, { ...project, capacity: 1 }, 'INVALID_ARGUMENT');
  await denied('saveProject', owner, { ...project, status: 'Removed' }, 'INVALID_ARGUMENT');
  await ok('saveProject', owner, project);
  await ok('saveProject', owner, project);
  assert.deepEqual((await db.doc(`projects/${projectId}`).get()).data().members, [owner.uid]);
  await denied('saveProject', first, project, 'PERMISSION_DENIED');
  const extra = {
    ...project,
    id: `metadata-${suffix}`,
    category: 'Mobile App',
    projectType: 'FYP',
    githubUrl: 'https://github.com/example/repo',
    figmaUrl: 'https://www.figma.com/design/example',
    demoUrl: 'https://example.edu/demo',
    applicationDeadline: new Date(Date.now() + 86400000).toISOString(),
  };
  for (
    const invalid of [
      { category: 'Bad' },
      { projectType: 'Bad' },
      { demoUrl: 'javascript:alert(1)' },
      { githubUrl: 'https://user:password@example.com' },
      { applicationDeadline: 'invalid' },
      { applicationDeadline: new Date(Date.now() - 10000).toISOString() },
    ]
  ) await denied('saveProject', owner, { ...extra, ...invalid }, 'INVALID_ARGUMENT');
  await ok('saveProject', owner, extra);
  const ref = db.doc(`projects/${extra.id}`);
  let metadata = (await ref.get()).data();
  assert.equal(metadata.category, 'Mobile App');
  assert.equal(metadata.projectType, 'FYP');
  assert.equal(metadata.ownerCategory, 'Junior Student');
  assert.equal(metadata.githubUrl, extra.githubUrl);
  await ok('saveProject', owner, { ...project, id: extra.id });
  metadata = (await ref.get()).data();
  assert.equal(metadata.githubUrl, extra.githubUrl);
  assert.equal(metadata.applicationDeadline.toDate().toISOString(), extra.applicationDeadline);
  const pendingBeforeDeadline =
    (await ok('applyToProject', first, { id: extra.id, message: 'Joining before the deadline.' })).id;
  await ref.update({ applicationDeadline: Timestamp.fromMillis(Date.now() - 1000) });
  await denied('applyToProject', second, { id: extra.id, message: 'Too late' }, 'FAILED_PRECONDITION');
  await ok('reviewProjectApplication', owner, { id: pendingBeforeDeadline, decision: 'accept' });
  await ok('saveProject', owner, { ...extra, applicationDeadline: null });
  assert.equal((await ref.get()).data().applicationDeadline, null);
  await denied('applyToProject', owner, { id: projectId, message: 'Own project' }, 'FAILED_PRECONDITION');
  await denied('applyToProject', inactive, { id: projectId, message: 'Join' }, 'PERMISSION_DENIED');
  const apply = { id: projectId, message: 'I can build the app.' };
  const a = (await ok('applyToProject', first, apply)).id, b = (await ok('applyToProject', second, apply)).id;
  assert.equal((await ok('applyToProject', first, apply)).id, a);
  assert.equal(await visible(other, `projectApplications/${a}`), false);
  assert.equal(await visible(owner, `projectApplications/${a}`), true);
  assert.equal(await visible(first, `projectApplications/${a}`), true);
  await denied('reviewProjectApplication', first, { id: a, decision: 'accept' }, 'PERMISSION_DENIED');
  await denied('reviewProjectApplication', other, { id: a, decision: 'withdraw' }, 'PERMISSION_DENIED');
  const message = { id: projectId, operationId: 'one', content: 'Private team plan' };
  await denied('sendProjectMessage', first, message, 'PERMISSION_DENIED');
  // Both transactions compete for the final available place.
  const reviews = await Promise.all([
    call('reviewProjectApplication', owner, { id: a, decision: 'accept' }),
    call('reviewProjectApplication', owner, { id: b, decision: 'accept' }),
  ]);
  assert.equal(reviews.filter((r) => r.result).length, 1);
  assert.equal(reviews.filter((r) => r.error?.status === 'FAILED_PRECONDITION').length, 1);
  const data = (await db.doc(`projects/${projectId}`).get()).data();
  assert.equal(data.members.length, 2);
  const accepted = data.members.includes(first.uid) ? first : second,
    pending = accepted === first ? second : first;
  const acceptedId = digest(`${projectId}:${accepted.uid}`),
    pendingId = digest(`${projectId}:${pending.uid}`);
  await ok('reviewProjectApplication', owner, { id: acceptedId, decision: 'accept' });
  assert.equal((await db.doc(`projects/${projectId}`).get()).data().members.length, 2);
  const sent = (await ok('sendProjectMessage', accepted, message)).id;
  assert.equal((await ok('sendProjectMessage', accepted, message)).id, sent);
  assert.equal((await db.collection(`projects/${projectId}/messages`).get()).size, 1);
  for (const u of [other, pending, admin, inactive]) {
    assert.equal(await visible(u, `projects/${projectId}/messages/${sent}`), false);
  }
  assert.equal(await visible(owner, `projects/${projectId}/messages/${sent}`), true);
  assert.equal(await visible(accepted, `projects/${projectId}/messages/${sent}`), true);
  await denied('leaveProjectTeam', other, { id: projectId, memberId: accepted.uid }, 'PERMISSION_DENIED');
  await denied('leaveProjectTeam', owner, { id: projectId }, 'FAILED_PRECONDITION');
  await ok('saveProject', owner, { ...project, status: 'Closed' });
  await denied('applyToProject', other, apply, 'FAILED_PRECONDITION');
  await ok('leaveProjectTeam', accepted, { id: projectId });
  assert.equal(await visible(accepted, `projects/${projectId}/messages/${sent}`), false);
  await denied('sendProjectMessage', accepted, { ...message, operationId: 'left' }, 'PERMISSION_DENIED');
  await denied(
    'reviewProjectApplication',
    owner,
    { id: pendingId, decision: 'accept' },
    'FAILED_PRECONDITION',
  );
  await ok('reviewProjectApplication', pending, { id: pendingId, decision: 'withdraw' });
  await ok('saveProject', owner, { ...project, capacity: 3 });
  await ok('applyToProject', accepted, apply); // A member who voluntarily left can apply again.
  await ok('reviewProjectApplication', owner, { id: acceptedId, decision: 'accept' });
  await ok('applyToProject', pending, apply);
  await ok('reviewProjectApplication', owner, { id: pendingId, decision: 'accept' });
  await denied('saveProject', owner, project, 'FAILED_PRECONDITION');
  await ok('leaveProjectTeam', owner, { id: projectId, memberId: accepted.uid });
  assert.equal(await visible(accepted, `projects/${projectId}/messages/${sent}`), false);
  await denied('applyToProject', accepted, apply, 'FAILED_PRECONDITION');
  await ok('saveProject', owner, { ...project, capacity: 3, status: 'Completed' });
  await denied('sendProjectMessage', owner, { ...message, operationId: 'completed' }, 'FAILED_PRECONDITION');
  assert.equal(await visible(pending, `projects/${projectId}/messages/${sent}`), true);
  await ok('saveProject', owner, { ...project, capacity: 3 });
  const outsiderApplication = (await ok('applyToProject', other, apply)).id;
  await ok('reviewProjectApplication', owner, { id: outsiderApplication, decision: 'reject' });
  await denied('applyToProject', other, apply, 'FAILED_PRECONDITION');
  await checkWriteDenied(other, `projects/${projectId}`);
  await checkWriteDenied(other, `projectApplications/${outsiderApplication}`);
  await ok('reportProject', other, { id: projectId, reason: 'Spam' });
  const reportId = digest(`project:${other.uid}:${projectId}`);
  await ok('reportProject', other, { id: projectId, reason: 'Duplicate' });
  assert.equal((await db.doc(`reports/${reportId}`).get()).data().reason, 'Spam');
  await denied('moderateProject', owner, { reportId, decision: 'remove' }, 'PERMISSION_DENIED');
  await ok('moderateProject', admin, { reportId, decision: 'dismiss' });
  assert.equal(await visible(owner, `projects/${projectId}`), true);
  await ok('reportProject', pending, { id: projectId, reason: 'Inappropriate content' });
  await ok('moderateProject', admin, {
    reportId: digest(`project:${pending.uid}:${projectId}`),
    decision: 'remove',
  });
  assert.equal(await visible(owner, `projects/${projectId}`), false);
  assert.equal(await visible(pending, `projects/${projectId}/messages/${sent}`), false);
  await denied('saveProject', owner, project, 'PERMISSION_DENIED');
  await denied('sendProjectMessage', pending, message, 'NOT_FOUND');
});
