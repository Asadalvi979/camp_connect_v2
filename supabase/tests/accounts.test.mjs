import {mentorshipInput} from './mentorship-fixture.mjs';
import {managedFixture} from './resource-fixture.mjs';
import {cmsParts,studentSelection} from '../integration/synthetic-catalog.mjs';
import test from 'node:test';
import { randomUUID, createHash } from 'node:crypto';
import {
  assert,
  call,
  checkWriteDenied,
  db,
  denied,
  identity,
  user,
  ok,
  sql,
  suffix,
  Timestamp,
  visible,
} from './database.mjs';

test('registration, approval and cross-feature access', async (t) => {
  const [student, wrongDomain, duplicate, alumni, signedAdmin] = await Promise.all([
    identity('student'),
    identity('wrong', false, 'wrong@example.com'),
    identity('duplicate'),
    identity('alumni',false,'alumni@example.com'),
    identity('admin', true),
  ]);
  wrongDomain.email = 'wrong@example.com';
  const input = { ...studentSelection(),acceptPolicies:true, name: 'Student Test', ...cmsParts('4321'), category: 'Student' };
  await denied('registerAccount', wrongDomain, input, 'INVALID_ARGUMENT');
  await denied('registerAccount', { ...student, emailConfirmed: false }, input, 'FAILED_PRECONDITION');
  assert.equal((await ok('registerAccount', student, input)).status, 'Active');
  assert.equal((await ok('registerAccount', student, input)).status, 'Active');
  await denied('registerAccount', duplicate, input, 'ALREADY_EXISTS');
  alumni.email = 'alumni@example.com';
  assert.equal(
    (await ok('registerAccount', alumni, {
      ...input,
      ...cmsParts('4321','F20'),
      category: 'Alumni',
      historicalAcademic:true, department:'Legacy department',semesterId:null,degree:'BSSE',
      graduationYear: '2024',
    })).status,
    'Pending Admin Review',
  );
  await denied('reviewAlumni', student, { uid: alumni.uid, decision: 'approve',version:1 }, 'PERMISSION_DENIED');
  await ok('assignReview',signedAdmin,{uid:alumni.uid,version:1});
  await denied('reviewAlumni',alumni,{uid:alumni.uid,version:2,decision:'approve'},'PERMISSION_DENIED');
  const profile = {
    name: 'Updated Student',
    bio: 'Building campus apps',
    skills: 'Flutter',
    revision: 0,
  };
  await denied('saveProfile',student,{...profile,status:'Active'},'INVALID_ARGUMENT');
  assert.equal((await call('saveProfile', student, profile)).result.saved, true);
  assert.equal((await db.doc(`accounts/${student.uid}`).get()).data().semester, 4);
  assert.equal(
    (await call('createCommunity', student, { name: 'Denied', description: 'Denied', operationId: suffix }))
      .error.status,
    'PERMISSION_DENIED',
  );
  const communityInput = {
    audience:'Campus',privacy:'General',rules:'Be helpful.',categoryId:'08000000-0000-4000-8000-000000000052',
    name: `Flutter Developers ${suffix}`,
    description: 'Learn and build together.',
    operationId: suffix,
  };
  const community = (await call('createCommunity', signedAdmin, communityInput)).result.id;
  assert.equal((await call('createCommunity', signedAdmin, communityInput)).result.id, community);
  assert.equal(
    (await call('setCommunityMembership', student, { communityId: community, join: true })).result.saved,
    true,
  );
  assert.ok((await db.doc(`accounts/${student.uid}/memberships/${community}`).get()).exists);
  await call('setCommunityMembership', student, { communityId: community, join: false });
  assert.equal((await db.doc(`accounts/${student.uid}/memberships/${community}`).get()).exists, false);
  // Only the assigned reviewer can request corrections on this pending application.
  assert.equal(
    (await call('resubmitAlumni', alumni, {version:2, degree: 'BSSE', graduationYear: '2024' })).error.status,
    'FAILED_PRECONDITION',
  );
  assert.equal(
    (await call('reviewAlumni', signedAdmin, {
      uid: alumni.uid,
      decision: 'information', version:2, fields:['degree','graduationYear'],
      reason: 'Confirm graduation year',
    })).result.status,
    'Needs Information',
  );
  assert.equal((await call('saveProfile', alumni, profile)).error.status, 'PERMISSION_DENIED');
  assert.equal(
    (await call('setCommunityMembership', alumni, { communityId: community, join: true })).error.status,
    'PERMISSION_DENIED',
  );
  assert.equal(
    (await call('resubmitAlumni', alumni, {version:3, degree: 'BSSE', graduationYear: '2023' })).result.submitted,
    true,
  );
  assert.equal((await db.doc(`accounts/${alumni.uid}`).get()).data().status, 'Pending Admin Review');
  assert.equal(
    (await call('reviewAlumni', signedAdmin, { uid: alumni.uid, decision: 'approve', version:4, reason: 'Synthetic proof reviewed' }))
      .result.status,
    'Active',
  );
  const postInput = {
    communityId: community,
    title: 'Study circle',
    content: 'Bring your Flutter questions.',
    operationId: `post-${suffix}`,
  };
  assert.equal((await call('publishPost', alumni, postInput)).error.status, 'PERMISSION_DENIED');
  await call('setCommunityMembership', student, { communityId: community, join: true });
  const postId = (await call('publishPost', student, postInput)).result.postId;
  assert.equal((await call('publishPost', student, postInput)).result.postId, postId);
  assert.equal(
    (await call('editPost', alumni, {
      communityId: community,
      postId,
      title: 'Tampered',
      content: 'Tampered',
    })).error.status,
    'PERMISSION_DENIED',
  );
  assert.equal(
    (await call('addComment', student, {
      communityId: community,
      postId,
      content: 'Count me in.',
      operationId: `comment-${suffix}`,
    })).result.commentId.length,
    64,
  );
  assert.equal(
    (await call('setPostReaction', student, { communityId: community, postId, helpful: true })).result.saved,
    true,
  );
  await denied('reportPost',alumni,{communityId:community,postId,reason:'Spam'},'PERMISSION_DENIED');
  await ok('setCommunityMembership',alumni,{communityId:community,join:true});
  assert.equal(
    (await call('reportPost', alumni, { communityId: community, postId, reason: 'Spam or misleading content' })).result.submitted,
    true,
  );
  const reportId = createHash('sha256').update(`${alumni.uid}:${community}:${postId}`).digest('hex');
  assert.equal(
    (await call('moderatePost', student, { reportId, decision: 'remove',reason:'Reviewed reported content' })).error.status,
    'PERMISSION_DENIED',
  );
  assert.equal(
    (await call('moderatePost', signedAdmin, { reportId, decision: 'remove',reason:'Reviewed reported content' })).result.reviewed,
    true,
  );
  assert.equal((await db.doc(`communities/${community}/posts/${postId}`).get()).data().status, 'Removed');
  // Deleted content must be inaccessible even by its exact document URL.
  const readDocument = (path) => visible(student, path);
  assert.equal(await readDocument(`communities/${community}/posts/${postId}`), false);
  const ownPost =
    (await call('publishPost', student, { ...postInput, operationId: `delete-${suffix}` })).result.postId;
  const ownPath = `communities/${community}/posts/${ownPost}`;
  assert.equal(await readDocument(ownPath), true);
  const ownComment = (await call('addComment', student, {
    communityId: community,
    postId: ownPost,
    content: 'Temporary',
    operationId: `delete-comment-${suffix}`,
  })).result.commentId;
  assert.equal(
    (await call('editComment', student, {
      communityId: community,
      postId: ownPost,
      commentId: ownComment,
      remove: true,
      content: '',
    })).result.saved,
    true,
  );
  assert.equal(await readDocument(`${ownPath}/comments/${ownComment}`), false);
  // This matches the UI delete payload, which intentionally has no title.
  assert.equal(
    (await call('editPost', student, { communityId: community, postId: ownPost, remove: true, content: '' }))
      .result.saved,
    true,
  );
  assert.equal(await readDocument(ownPath), false);
  assert.equal(await visible(student, 'accounts/' + alumni.uid), false);
  const directory = (await call('listMentors', student, {})).result;
  assert.ok(directory.mentors.some((m) => m.id === alumni.uid));
  assert.ok(directory.mentors.every((m) => !('email' in m) && !('cmsId' in m)));
  assert.equal(
    (await call('requestMentorship', student, mentorshipInput(student.uid, 'Self'))).error.status,
    'INVALID_ARGUMENT',
  );
  const submission = mentorshipInput(alumni.uid, 'Please guide me on Flutter.');
  let mentorshipId = (await call('requestMentorship', student, submission)).result.id;
  assert.equal((await call('requestMentorship', student, submission)).error.status, 'ALREADY_EXISTS');
  assert.equal(
    (await call('respondMentorship', student, { id: mentorshipId, revision: 1, action: 'accept' })).error.status,
    'PERMISSION_DENIED',
  );
  const readMentorship = (person) => visible(person, 'mentorshipRequests/' + mentorshipId);
  assert.equal(await readMentorship(student), true);
  assert.equal(await readMentorship(alumni), true);
  await ok('registerAccount',duplicate,{...input,...cmsParts('6721')});
  assert.equal(await readMentorship(duplicate), false);
  assert.equal(
    (await call('respondMentorship', student, { id: mentorshipId, revision: 1, action: 'cancel' })).result.saved,
    true,
  );
  mentorshipId=(await ok('requestMentorship',student,submission)).id;
  assert.equal(
    (await call('respondMentorship', alumni, { id: mentorshipId, revision: 1, action: 'reject' })).result.saved,
    true,
  );
  assert.equal(
    (await call('requestMentorship', student, submission)).error.status,
    'FAILED_PRECONDITION',
  );
  const rejectedAt = (await db.doc('mentorshipRequests/' + mentorshipId).get()).data().updatedAt.toMillis();
  const clock = t.mock.method(Date, 'now', () => rejectedAt + 72 * 60 * 60 * 1000);
  mentorshipId=(await ok('requestMentorship',student,submission)).id;
  clock.mock.restore();
  assert.equal(
    (await call('respondMentorship', alumni, { id: mentorshipId, revision: 1, action: 'accept' })).result.saved,
    true,
  );
  assert.equal(
    (await db.doc(`mentorshipRequests/${mentorshipId}`).get()).data().conversationAuthorized,
    true,
  );
  assert.equal(
    (await call('respondMentorship', student, { id: mentorshipId, revision: 1, action: 'cancel' })).error.status,
    'FAILED_PRECONDITION',
  );
  await call('setMentorshipAvailability', alumni, { available: false });
  assert.equal(
    (await call('requestMentorship', duplicate, submission)).error.status,
    'FAILED_PRECONDITION',
  );
  assert.equal(
    (await call('setMentorshipAvailability', student, { available: true })).error.status,
    'PERMISSION_DENIED',
  );
  // FR-033 permits Alumni mentors only, including for a Student in semester eight.
  await denied('setMentorshipAvailability',duplicate,{available:true},'PERMISSION_DENIED');
  const otherMentor=await user('other mentor','Active',false,'Alumni');
  const pending=[];
  // FR-098, Phase 12B owner amendment: a fourth Pending request is denied.
  for (let i=0;i<3;i++){
    const recipient=await user('pending mentor '+i,'Active',false,'Alumni');
    pending.push((await ok('requestMentorship',student,mentorshipInput(recipient.uid))).id);
  }
  await denied('requestMentorship',student,mentorshipInput(otherMentor.uid),'RESOURCE_EXHAUSTED');
  for(const id of pending) await ok('respondMentorship',student,{id,action:'cancel',revision:1});
  const seniorRequest =
    (await call('requestMentorship', student, mentorshipInput(otherMentor.uid, 'Guidance'))).result.id;
  assert.equal(
    (await call('respondMentorship', otherMentor, { id: seniorRequest, revision: 1, action: 'accept' })).result.saved,
    true,
  );
  await checkWriteDenied(student, `mentorshipRequests/${seniorRequest}`);
  const mentoringChat = (await call('openConversation', student, { peerId: alumni.uid })).result.id;
  assert.equal((await db.doc(`conversations/${mentoringChat}`).get()).data().status, 'Accepted');
  const peer = await user('Chat peer');

  const chat =
    (await call('openConversation', student, { peerId: peer.uid, intro: 'Can we discuss a campus project?' }))
      .result.id;
  const payload = { id: chat, content: 'Hello from campus', operationId: `message-${suffix}` };
  assert.equal((await call('sendMessage', student, payload)).error.status, 'PERMISSION_DENIED');
  assert.equal(
    (await call('respondMessageRequest', student, { id: chat, decision: 'accept' })).error.status,
    'PERMISSION_DENIED',
  );
  assert.equal(
    (await call('respondMessageRequest', peer, { id: chat, decision: 'accept' })).result.saved,
    true,
  );
  const sent = (await call('sendMessage', student, payload)).result.messageId;
  assert.equal((await call('sendMessage', student, payload)).result.messageId, sent);
  // FR-060/116/117 replace unrestricted legacy documents and guessed counters.
  const inbox=async()=>(await ok('listDirectConversations',peer,{})).rows.find(r=>r.id===chat);
  assert.equal((await inbox()).unread,1);
  await ok('sendMessage',student,{...payload,operationId:'second-'+suffix});
  const mine=(await ok('directHistory',peer,{id:chat})).rows.find(m=>m.id===sent);
  assert.equal(mine.body,payload.content);
  await ok('markConversationRead',peer,{id:chat,tokens:[mine.ack],state:'Read'});
  assert.equal((await inbox()).unread,1);
  assert.equal(await visible(peer,`conversations/${chat}/messages/${sent}`),false);
  assert.equal(await visible(alumni, `conversations/${chat}`), false);
  assert.equal(await visible(alumni, `conversations/${chat}/messages/${sent}`), false);
  assert.equal((await call('sendMessage', alumni, payload)).error.status, 'PERMISSION_DENIED');
  await call('setConversationBlock', peer, { id: chat, blocked: true });
  await call('setConversationBlock', student, { id: chat, blocked: false });
  assert.equal(
    (await call('sendMessage', student, { ...payload, operationId: 'blocked' })).error.status,
    'PERMISSION_DENIED',
  );
  assert.equal(
    (await call('sendMessage', peer, { ...payload, operationId: 'blocked-peer' })).error.status,
    'PERMISSION_DENIED',
  );
  assert.equal(
    (await call('openConversation', student, { peerId: peer.uid, intro: 'Bypass block' })).error.status,
    'PERMISSION_DENIED',
  );
  await call('setConversationBlock', peer, { id: chat, blocked: false });
  assert.ok((await call('sendMessage', peer, { ...payload, operationId: 'reply' })).result.messageId);
  await call('reportMessage', peer, { id: chat, messageId: sent, reason: 'Spam or misleading content' });
  const messageReport = createHash('sha256').update(`message:${peer.uid}:${chat}:${sent}`).digest('hex');
  assert.equal(
    (await call('moderateMessage', student, { reportId: messageReport, decision: 'remove' })).error.status,
    'PERMISSION_DENIED',
  );
  assert.equal(
    (await call('moderateMessage', signedAdmin, { reportId: messageReport, decision:'remove',reason:'Reviewed' })).result
      .reviewed,
    true,
  );
  assert.equal((await ok('directHistory',peer,{id:chat})).rows.find(m=>m.id===sent).removed,true);
  const rejectedChat =
    (await call('openConversation', peer, { peerId: alumni.uid, intro: 'Hello' })).result.id;
  await call('respondMessageRequest', alumni, { id: rejectedChat, decision: 'reject' });
  assert.equal(
    (await call('sendMessage', peer, {
      id: rejectedChat,
      content: 'Bypass rejection',
      operationId: 'rejected',
    })).error.status,
    'PERMISSION_DENIED',
  );
  await checkWriteDenied(peer, `conversations/${rejectedChat}`);
  const {id:resourceId,envelope,record}=await managedFixture(student);
  const resource = {
    id: resourceId,
    title: 'Programming notes',
    description: 'Week one notes',
    course: 'BSSE',
    semester: 2,
    url: 'https://drive.google.com/file/d/abcdefghijk123/view?usp=sharing&resourcekey=0-key',
  };
  for (
    const url of [
      'javascript:alert(1)',
      'https://drive.google.com.evil.test/file/d/abcdefghijk123/view',
      'https://drive.google.com/drive/folders/abcdefghijk123',
      'https://user:password@drive.google.com/file/d/abcdefghijk123/view',
    ]
  ) {
    assert.equal(
      (await call('saveResource', student, { ...resource, url })).error.status,
      'INVALID_ARGUMENT',
    );
  }
  assert.equal(
    (await call('saveResource', student, { ...resource, semester: 9 })).error.status,
    'INVALID_ARGUMENT',
  );
  assert.equal((await call('saveResource', wrongDomain, resource)).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('saveResource',student,resource)).error.status,'INVALID_ARGUMENT');
  assert.equal(record.url,undefined);
  const edit={...envelope,operation:randomUUID(),payload:{...envelope.payload,title:'Updated notes',editId:resourceId,expectedRevision:1,keepVersion:record.version}};
  assert.equal((await call('submitDraft',peer,{...edit,owner:peer.uid})).error.status,'PERMISSION_DENIED');
  assert.equal((await call('removeResource',peer,{id:resourceId})).error.status,'PERMISSION_DENIED');
  assert.equal((await call('submitDraft',student,edit)).result.id,resourceId);
  assert.equal(await visible(peer, `resources/${resourceId}`), true);
  assert.equal(await visible(wrongDomain, `resources/${resourceId}`), false);
  await checkWriteDenied(student, `resources/${resourceId}`);
  assert.equal(
    (await call('reportResource', peer, { id: resourceId, reason: 'Broken link' })).result.submitted,
    true,
  );
  await call('reportResource', peer, { id: resourceId, reason: 'Duplicate' });
  const resourceReport = createHash('sha256').update(`resource:${peer.uid}:${resourceId}`).digest('hex');
  assert.equal((await db.doc(`reports/${resourceReport}`).get()).data().reason, 'Broken link');
  assert.equal(
    (await call('moderateResource', student, { reportId: resourceReport, decision: 'remove' })).error.status,
    'PERMISSION_DENIED',
  );
  assert.equal(
    (await call('moderateResource', signedAdmin, { reportId: resourceReport, decision:'remove',reason:'Reviewed' })).result
      .reviewed,
    true,
  );
  assert.equal(await visible(peer, `resources/${resourceId}`), false);
  assert.equal((await call('resolveDraft',student,envelope)).error.status,'PERMISSION_DENIED');
  assert.equal(
    (await call('moderateResource', signedAdmin, { reportId: resourceReport, decision: 'dismiss' })).error
      .status,
    'FAILED_PRECONDITION',
  );
  const otherResource=await managedFixture(student,'Another guide');
  await call('reportResource', peer, { id: otherResource.id, reason: 'Check this' });
  const dismissReport = createHash('sha256').update(`resource:${peer.uid}:${otherResource.id}`).digest('hex');
  assert.equal(
    (await call('moderateResource', signedAdmin, { reportId: dismissReport, decision:'dismiss',reason:'Reviewed' })).result
      .reviewed,
    true,
  );
  assert.equal(await visible(peer, `resources/${otherResource.id}`), true);
  assert.equal((await call('removeResource', student, { id: otherResource.id,expectedRevision:1 })).result.removed, true);
  assert.equal(await visible(peer, `resources/${otherResource.id}`), false);
  assert.equal(
    (await call('getConversationContact', student, { id: chat })).result.category,
    'Student',
  );
  assert.equal(
    (await call('getConversationContact', alumni, { id: chat })).error.status,
    'PERMISSION_DENIED',
  );
  assert.deepEqual(Object.keys((await call('getConversationContact', student, { id: chat })).result), [
    'name',
    'category',
    'department',
    'bio',
    'skills',
  ]);
});
