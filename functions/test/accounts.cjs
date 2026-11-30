const assert = require('node:assert/strict');
const {createHash, randomUUID} = require('node:crypto');
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8088';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {getAuth} = require('firebase-admin/auth');
initializeApp({projectId: 'demo-campconnect'});
const db = getFirestore();
const suffix = randomUUID().slice(0, 8);
async function signup(email) {
  const response = await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo', {
    method: 'POST', headers: {'Content-Type': 'application/json'},
    body: JSON.stringify({email, password: 'TestPassword123!', returnSecureToken: true}),
  });
  const user = await response.json();
  assert.ok(user.idToken, JSON.stringify(user));
  return user;
}
async function call(name, user, data) {
  const response = await fetch(`http://127.0.0.1:5001/demo-campconnect/us-central1/${name}`, {
    method: 'POST', headers: {'Content-Type': 'application/json', Authorization: `Bearer ${user.idToken}`},
    body: JSON.stringify({data}),
  });
  return response.json();
}
async function confirm(user) {
  const challenge = db.doc(`emailChallenges/${user.localId}`);
  assert.ok((await challenge.get()).exists);
  await challenge.update({hash: createHash('sha256').update(`${user.localId}:123456`).digest('hex')});
  assert.equal((await call('verifyEmailCode', user, {code: '111111'})).error.status, 'INVALID_ARGUMENT');
  assert.equal((await challenge.get()).data().attempts, 1);
  assert.equal((await call('verifyEmailCode', user, {code: '123456'})).result.verified, true);
  assert.equal((await challenge.get()).exists, false);
}
(async () => {
  const student = await signup(`${suffix}@student.riphahsahiwal.edu.pk`);
  const cms = `F24-BSSE-${String(Math.floor(Math.random() * 10000)).padStart(4, '0')}`;
  const input = {name: 'Student Test', cmsId: cms, category: 'Student', semester: 4};
  const wrongDomain = await signup(`${suffix}@student.riphahsahiwaledu.pk`);
  assert.equal((await call('registerAccount', wrongDomain, input)).error.status, 'INVALID_ARGUMENT');
  assert.equal((await call('registerAccount', student, input)).result.sent, true);
  assert.equal((await call('registerAccount', student, input)).error.status, 'RESOURCE_EXHAUSTED');
  const duplicate = await signup(`duplicate-${suffix}@student.riphahsahiwal.edu.pk`);
  assert.equal((await call('registerAccount', duplicate, input)).error.status, 'ALREADY_EXISTS');
  await confirm(student);
  assert.equal((await db.doc(`accounts/${student.localId}`).get()).data().status, 'Active');
  const alumni = await signup(`alumni-${suffix}@example.com`);
  assert.equal((await call('registerAccount', alumni, {name: 'Alumni Test', cmsId: cms.replace('F24', 'F20'), category: 'Alumni', degree: 'BSSE', graduationYear: '2024'})).result.sent, true);
  await confirm(alumni);
  assert.equal((await db.doc(`accounts/${alumni.localId}`).get()).data().status, 'Pending Admin Review');
  assert.equal((await call('reviewAlumni', student, {uid: alumni.localId, decision: 'approve'})).error.status, 'PERMISSION_DENIED');
  const admin = await signup(`admin-${suffix}@example.com`);
  await getAuth().setCustomUserClaims(admin.localId, {admin: true});
  const response = await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo', {
    method: 'POST', headers: {'Content-Type': 'application/json'},
    body: JSON.stringify({email: `admin-${suffix}@example.com`, password: 'TestPassword123!', returnSecureToken: true}),
  });
  const signedAdmin = await response.json();
  assert.equal((await call('reviewAlumni', signedAdmin, {uid: alumni.localId, decision: 'approve'})).result.status, 'Active');
  const profile = {name: 'Updated Student', department: 'Software Engineering', bio: 'Building campus apps', skills: 'Flutter', company: '', jobTitle: '', status: 'Active', semester: 8};
  assert.equal((await call('saveProfile', student, profile)).result.saved, true);
  assert.equal((await db.doc(`accounts/${student.localId}`).get()).data().semester, 4);
  assert.equal((await call('createCommunity', student, {name: 'Denied', description: 'Denied', operationId: suffix})).error.status, 'PERMISSION_DENIED');
  const communityInput = {name: `Flutter Developers ${suffix}`, description: 'Learn and build together.', operationId: suffix};
  const community = (await call('createCommunity', signedAdmin, communityInput)).result.id;
  assert.equal((await call('createCommunity', signedAdmin, communityInput)).result.id, community);
  assert.equal((await call('setCommunityMembership', student, {communityId: community, join: true})).result.saved, true);
  assert.ok((await db.doc(`accounts/${student.localId}/memberships/${community}`).get()).exists);
  await call('setCommunityMembership', student, {communityId: community, join: false});
  assert.equal((await db.doc(`accounts/${student.localId}/memberships/${community}`).get()).exists, false);
  // An admin reopens a rejected application by requesting information.
  await db.doc(`accounts/${alumni.localId}`).update({status: 'Rejected'});
  assert.equal((await call('resubmitAlumni', alumni, {degree: 'BSSE', graduationYear: '2024'})).error.status, 'FAILED_PRECONDITION');
  assert.equal((await call('reviewAlumni', signedAdmin, {uid: alumni.localId, decision: 'information', reason: 'Confirm graduation year'})).result.status, 'Needs Information');
  assert.equal((await call('saveProfile', alumni, profile)).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('setCommunityMembership', alumni, {communityId: community, join: true})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('resubmitAlumni', alumni, {degree: 'BSSE', graduationYear: '2023'})).result.submitted, true);
  assert.equal((await db.doc(`accounts/${alumni.localId}`).get()).data().status, 'Pending Admin Review');
  assert.equal((await call('reviewAlumni', signedAdmin, {uid: alumni.localId, decision: 'approve', reason: 'Verified'})).result.status, 'Active');
  const postInput = {communityId: community, title: 'Study circle', content: 'Bring your Flutter questions.', operationId: `post-${suffix}`};
  assert.equal((await call('publishPost', alumni, postInput)).error.status, 'PERMISSION_DENIED');
  await call('setCommunityMembership', student, {communityId: community, join: true});
  const postId = (await call('publishPost', student, postInput)).result.postId;
  assert.equal((await call('publishPost', student, postInput)).result.postId, postId);
  assert.equal((await call('editPost', alumni, {communityId: community, postId, title: 'Tampered', content: 'Tampered'})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('addComment', student, {communityId: community, postId, content: 'Count me in.', operationId: `comment-${suffix}`})).result.commentId.length, 64);
  assert.equal((await call('setPostReaction', student, {communityId: community, postId, helpful: true})).result.saved, true);
  assert.equal((await call('reportPost', alumni, {communityId: community, postId, reason: 'Spam'})).result.submitted, true);
  const reportId = require('node:crypto').createHash('sha256').update(`${alumni.localId}:${community}:${postId}`).digest('hex');
  assert.equal((await call('moderatePost', student, {reportId, decision: 'remove'})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('moderatePost', signedAdmin, {reportId, decision: 'remove'})).result.reviewed, true);
  assert.equal((await db.doc(`communities/${community}/posts/${postId}`).get()).data().status, 'Removed');
  // Deleted content must be inaccessible even by its exact document URL.
  const readDocument = path => fetch(`http://127.0.0.1:8088/v1/projects/demo-campconnect/databases/(default)/documents/${path}`, {headers: {Authorization: `Bearer ${student.idToken}`}});
  assert.equal((await readDocument(`communities/${community}/posts/${postId}`)).status, 403);
  const ownPost = (await call('publishPost', student, {...postInput, operationId: `delete-${suffix}`})).result.postId;
  const ownPath = `communities/${community}/posts/${ownPost}`;
  assert.equal((await readDocument(ownPath)).status, 200);
  const ownComment = (await call('addComment', student, {communityId: community, postId: ownPost, content: 'Temporary', operationId: `delete-comment-${suffix}`})).result.commentId;
  assert.equal((await call('editComment', student, {communityId: community, postId: ownPost, commentId: ownComment, remove: true, content: ''})).result.saved, true);
  assert.equal((await readDocument(`${ownPath}/comments/${ownComment}`)).status, 403);
  // This matches the UI delete payload, which intentionally has no title.
  assert.equal((await call('editPost', student, {communityId: community, postId: ownPost, remove: true, content: ''})).result.saved, true);
  assert.equal((await readDocument(ownPath)).status, 403);
  const unauthorized = await fetch(`http://127.0.0.1:8088/v1/projects/demo-campconnect/databases/(default)/documents/accounts/${alumni.localId}`, {headers: {Authorization: `Bearer ${student.idToken}`}});
  assert.equal(unauthorized.status, 403);
  const directory = (await call('listMentors', student, {})).result;
  assert.ok(directory.mentors.some(m => m.id === alumni.localId));
  assert.ok(directory.mentors.every(m => !('email' in m) && !('cmsId' in m)));
  assert.equal((await call('requestMentorship', student, {mentorId: student.localId, message: 'Self'})).error.status, 'INVALID_ARGUMENT');
  const mentorshipInput = {mentorId: alumni.localId, message: 'Please guide me on Flutter.'};
  const mentorshipId = (await call('requestMentorship', student, mentorshipInput)).result.id;
  assert.equal((await call('requestMentorship', student, mentorshipInput)).error.status, 'ALREADY_EXISTS');
  assert.equal((await call('respondMentorship', student, {id: mentorshipId, action: 'accept'})).error.status, 'PERMISSION_DENIED');
  const readMentorship = user => fetch(`http://127.0.0.1:8088/v1/projects/demo-campconnect/databases/(default)/documents/mentorshipRequests/${mentorshipId}`, {headers: {Authorization: `Bearer ${user.idToken}`}});
  assert.equal((await readMentorship(student)).status, 200);
  assert.equal((await readMentorship(alumni)).status, 200);
  await db.doc(`accounts/${duplicate.localId}`).set({status: 'Active', category: 'Junior Student', name: 'Unrelated'});
  assert.equal((await readMentorship(duplicate)).status, 403);
  assert.equal((await call('respondMentorship', student, {id: mentorshipId, action: 'cancel'})).result.saved, true);
  await call('requestMentorship', student, mentorshipInput);
  assert.equal((await call('respondMentorship', alumni, {id: mentorshipId, action: 'reject'})).result.saved, true);
  assert.equal((await call('requestMentorship', student, mentorshipInput)).error.status, 'FAILED_PRECONDITION');
  await db.doc(`mentorshipRequests/${mentorshipId}`).update({updatedAt: require('firebase-admin/firestore').Timestamp.fromMillis(Date.now() - 8 * 86400000)});
  await call('requestMentorship', student, mentorshipInput);
  assert.equal((await call('respondMentorship', alumni, {id: mentorshipId, action: 'accept'})).result.saved, true);
  assert.equal((await db.doc(`mentorshipRequests/${mentorshipId}`).get()).data().conversationAuthorized, true);
  assert.equal((await call('respondMentorship', student, {id: mentorshipId, action: 'cancel'})).error.status, 'FAILED_PRECONDITION');
  await call('setMentorshipAvailability', alumni, {available: false});
  assert.equal((await call('requestMentorship', duplicate, mentorshipInput)).error.status, 'FAILED_PRECONDITION');
  assert.equal((await call('setMentorshipAvailability', student, {available: true})).error.status, 'PERMISSION_DENIED');
  // Senior students are eligible mentors under the approved expanded scope.
  await db.doc(`accounts/${duplicate.localId}`).update({category: 'Senior Student'});
  assert.equal((await call('setMentorshipAvailability', duplicate, {available: true})).result.saved, true);
  for (let i = 0; i < 5; i++) await db.doc(`mentorshipRequests/limit-${suffix}-${i}`).set({requesterId: student.localId, mentorId: `other-${i}`, status: 'Pending'});
  assert.equal((await call('requestMentorship', student, {mentorId: duplicate.localId, message: 'Guidance'})).error.status, 'RESOURCE_EXHAUSTED');
  for (let i = 0; i < 5; i++) await db.doc(`mentorshipRequests/limit-${suffix}-${i}`).delete();
  const seniorRequest = (await call('requestMentorship', student, {mentorId: duplicate.localId, message: 'Guidance'})).result.id;
  assert.equal((await call('respondMentorship', duplicate, {id: seniorRequest, action: 'accept'})).result.saved, true);
  const writeAttempt = await fetch(`http://127.0.0.1:8088/v1/projects/demo-campconnect/databases/(default)/documents/mentorshipRequests/${seniorRequest}`, {method: 'PATCH', headers: {'Content-Type': 'application/json', Authorization: `Bearer ${student.idToken}`}, body: JSON.stringify({fields: {status: {stringValue: 'Pending'}}})});
  assert.equal(writeAttempt.status, 403);
  const mentoringChat = (await call('openConversation', student, {peerId: alumni.localId})).result.id;
  assert.equal((await db.doc(`conversations/${mentoringChat}`).get()).data().status, 'Accepted');
  const peer = await signup(`chat-${suffix}@example.com`);
  await db.doc(`accounts/${peer.localId}`).set({name: 'Chat Peer', category: 'Junior Student', status: 'Active'});
  const chat = (await call('openConversation', student, {peerId: peer.localId, intro: 'Can we discuss a campus project?'})).result.id;
  const payload = {id: chat, content: 'Hello from campus', operationId: `message-${suffix}`};
  assert.equal((await call('sendMessage', student, payload)).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('respondMessageRequest', student, {id: chat, decision: 'accept'})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('respondMessageRequest', peer, {id: chat, decision: 'accept'})).result.saved, true);
  const sent = (await call('sendMessage', student, payload)).result.messageId;
  assert.equal((await call('sendMessage', student, payload)).result.messageId, sent);
  assert.equal((await db.doc(`conversations/${chat}`).get()).data().incomingTotals[peer.localId], 1);
  await call('sendMessage', student, {...payload, operationId: `second-${suffix}`});
  await call('markConversationRead', peer, {id: chat, seen: 1});
  const counters = (await db.doc(`conversations/${chat}`).get()).data();
  assert.equal(counters.incomingTotals[peer.localId] - counters.readTotals[peer.localId], 1);
  const readChat = (user, path) => fetch(`http://127.0.0.1:8088/v1/projects/demo-campconnect/databases/(default)/documents/${path}`, {headers: {Authorization: `Bearer ${user.idToken}`}});
  assert.equal((await readChat(peer, `conversations/${chat}/messages/${sent}`)).status, 200);
  assert.equal((await readChat(alumni, `conversations/${chat}`)).status, 403);
  assert.equal((await readChat(alumni, `conversations/${chat}/messages/${sent}`)).status, 403);
  assert.equal((await call('sendMessage', alumni, payload)).error.status, 'PERMISSION_DENIED');
  await call('setConversationBlock', peer, {id: chat, blocked: true});
  await call('setConversationBlock', student, {id: chat, blocked: false});
  assert.equal((await call('sendMessage', student, {...payload, operationId: 'blocked'})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('sendMessage', peer, {...payload, operationId: 'blocked-peer'})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('openConversation', student, {peerId: peer.localId, intro: 'Bypass block'})).error.status, 'PERMISSION_DENIED');
  await call('setConversationBlock', peer, {id: chat, blocked: false});
  assert.ok((await call('sendMessage', peer, {...payload, operationId: 'reply'})).result.messageId);
  await call('reportMessage', peer, {id: chat, messageId: sent, reason: 'Spam'});
  const messageReport = createHash('sha256').update(`message:${peer.localId}:${chat}:${sent}`).digest('hex');
  assert.equal((await call('moderateMessage', student, {reportId: messageReport, decision: 'remove'})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('moderateMessage', signedAdmin, {reportId: messageReport, decision: 'remove'})).result.reviewed, true);
  assert.equal((await db.doc(`conversations/${chat}/messages/${sent}`).get()).data().removed, true);
  const rejectedChat = (await call('openConversation', peer, {peerId: alumni.localId, intro: 'Hello'})).result.id;
  await call('respondMessageRequest', alumni, {id: rejectedChat, decision: 'reject'});
  assert.equal((await call('sendMessage', peer, {id: rejectedChat, content: 'Bypass rejection', operationId: 'rejected'})).error.status, 'PERMISSION_DENIED');
  const directChatWrite = await fetch(`http://127.0.0.1:8088/v1/projects/demo-campconnect/databases/(default)/documents/conversations/${rejectedChat}`, {method: 'PATCH', headers: {'Content-Type': 'application/json', Authorization: `Bearer ${peer.idToken}`}, body: JSON.stringify({fields: {status: {stringValue: 'Accepted'}}})});
  assert.equal(directChatWrite.status, 403);
  const resourceId = `resource-${suffix}`;
  const resource = {id: resourceId, title: 'Programming notes', description: 'Week one notes', course: 'BSSE', semester: 2, url: 'https://drive.google.com/file/d/abcdefghijk123/view?usp=sharing&resourcekey=0-key'};
  for (const url of ['javascript:alert(1)', 'https://drive.google.com.evil.test/file/d/abcdefghijk123/view', 'https://drive.google.com/drive/folders/abcdefghijk123', 'https://user:password@drive.google.com/file/d/abcdefghijk123/view']) {
    assert.equal((await call('saveResource', student, {...resource, url})).error.status, 'INVALID_ARGUMENT');
  }
  assert.equal((await call('saveResource', student, {...resource, semester: 9})).error.status, 'INVALID_ARGUMENT');
  assert.equal((await call('saveResource', wrongDomain, resource)).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('saveResource', student, resource)).result.id, resourceId);
  assert.equal((await db.doc(`resources/${resourceId}`).get()).data().url, 'https://drive.google.com/file/d/abcdefghijk123/view?resourcekey=0-key');
  assert.equal((await call('saveResource', peer, {...resource, title: 'Unauthorized edit'})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('removeResource', peer, {id: resourceId})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('saveResource', student, {...resource, title: 'Updated notes'})).result.id, resourceId);
  assert.equal((await readChat(peer, `resources/${resourceId}`)).status, 200);
  assert.equal((await readChat(wrongDomain, `resources/${resourceId}`)).status, 403);
  const resourceWrite = await fetch(`http://127.0.0.1:8088/v1/projects/demo-campconnect/databases/(default)/documents/resources/${resourceId}`, {method: 'PATCH', headers: {'Content-Type': 'application/json', Authorization: `Bearer ${student.idToken}`}, body: JSON.stringify({fields: {status: {stringValue: 'Published'}}})});
  assert.equal(resourceWrite.status, 403);
  assert.equal((await call('reportResource', peer, {id: resourceId, reason: 'Broken link'})).result.submitted, true);
  await call('reportResource', peer, {id: resourceId, reason: 'Duplicate'});
  const resourceReport = createHash('sha256').update(`resource:${peer.localId}:${resourceId}`).digest('hex');
  assert.equal((await db.doc(`reports/${resourceReport}`).get()).data().reason, 'Broken link');
  assert.equal((await call('moderateResource', student, {reportId: resourceReport, decision: 'remove'})).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('moderateResource', signedAdmin, {reportId: resourceReport, decision: 'remove'})).result.reviewed, true);
  assert.equal((await readChat(peer, `resources/${resourceId}`)).status, 403);
  assert.equal((await call('saveResource', student, resource)).error.status, 'PERMISSION_DENIED');
  assert.equal((await call('moderateResource', signedAdmin, {reportId: resourceReport, decision: 'dismiss'})).error.status, 'FAILED_PRECONDITION');
  const otherResource = {...resource, id: `other-${suffix}`, url: 'https://drive.google.com/open?id=abcdefghijk123'};
  await call('saveResource', student, otherResource);
  await call('reportResource', peer, {id: otherResource.id, reason: 'Check this'});
  const dismissReport = createHash('sha256').update(`resource:${peer.localId}:${otherResource.id}`).digest('hex');
  assert.equal((await call('moderateResource', signedAdmin, {reportId: dismissReport, decision: 'dismiss'})).result.reviewed, true);
  assert.equal((await readChat(peer, `resources/${otherResource.id}`)).status, 200);
  assert.equal((await call('removeResource', student, {id: otherResource.id})).result.removed, true);
  assert.equal((await readChat(peer, `resources/${otherResource.id}`)).status, 403);
  console.log('PASS resources: link validation, ownership, inactive access, direct-write denial, reports, moderation, removal');
  assert.equal((await call('getConversationContact', student, {id: chat})).result.category, 'Junior Student');
  assert.equal((await call('getConversationContact', alumni, {id: chat})).error.status, 'PERMISSION_DENIED');
  assert.deepEqual(Object.keys((await call('getConversationContact', student, {id: chat})).result), ['category']);
  console.log('PASS accounts, profiles, communities, posts, comments, reactions, reports, moderation, mentorship, messaging, blocking, unread counts and Firestore privacy');
})().catch(error => {console.error(error); process.exitCode = 1;});
