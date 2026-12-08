import { CampusError, db, Timestamp } from './database.mjs';
import { createHash } from 'node:crypto';
import { notifyEvent } from './notifications.mjs';

const digest = (value) => createHash('sha256').update(value).digest('hex');
function requireUser(request) {
  if (!request.auth) throw new CampusError('unauthenticated', 'Please sign in again.');
  return request.auth.uid;
}

export async function reviewAlumni(request) {
  const actor = requireUser(request);
  if (request.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access is required.');
  }
  const { uid, decision, reason } = request.data;
  const states = { approve: 'Active', reject: 'Rejected', information: 'Needs Information' };
  if (
    typeof uid !== 'string' || !states[decision] ||
    (decision !== 'approve' && !String(reason || '').trim())
  ) {
    throw new CampusError('invalid-argument', 'Provide a valid review decision and reason.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`accounts/${uid}`);
    const snapshot = await tx.get(ref);
    if (
      !snapshot.exists || snapshot.data().category !== 'Alumni' ||
      !['Pending Admin Review', 'Needs Information', 'Rejected'].includes(snapshot.data().status)
    ) {
      throw new CampusError('failed-precondition', 'This application is not awaiting review.');
    }
    tx.update(ref, {
      status: states[decision],
      reviewReason: String(reason || ''),
      reviewedAt: Timestamp.now(),
    });
    notifyEvent(
      tx,
      uid,
      actor,
      'account',
      uid,
      `Identity review: ${states[decision] === 'Active' ? 'Approved' : states[decision]}`,
      'Your identity review has an update. Open your account status for details.',
    );
    tx.create(db.collection('auditLog').doc(), {
      actor,
      action: decision,
      target: uid,
      timestamp: Timestamp.now(),
    });
  });
  return { status: states[decision] };
}

function text(value, limit = 200) {
  if (typeof value !== 'string' || value.trim().length > limit) {
    throw new CampusError('invalid-argument', 'Please check the submitted fields.');
  }
  return value.trim();
}

export async function saveProfile(request) {
  const uid = requireUser(request);
  const data = request.data;
  const fields = {
    name: text(data.name, 100),
    department: text(data.department, 100),
    bio: text(data.bio, 1000),
    skills: text(data.skills, 500),
    company: text(data.company, 100),
    jobTitle: text(data.jobTitle, 100),
  };
  if (!fields.name || !fields.department) {
    throw new CampusError('invalid-argument', 'Name and department are required.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`accounts/${uid}`);
    const account = await tx.get(ref);
    if (!account.exists || account.data().status !== 'Active') {
      throw new CampusError('permission-denied', 'An active account is required.');
    }
    tx.update(ref, fields);
    tx.set(db.doc(`profiles/${uid}`), {
      ...fields,
      category: account.data().category,
      semester: account.data().semester,
      degree: account.data().degree,
      graduationYear: account.data().graduationYear,
    });
  });
  return { saved: true };
}

export async function resubmitAlumni(request) {
  const uid = requireUser(request);
  const degree = text(request.data.degree, 100);
  const graduationYear = text(request.data.graduationYear, 4);
  if (!degree || !/^\d{4}$/.test(graduationYear)) {
    throw new CampusError('invalid-argument', 'Enter your degree and graduation year.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`accounts/${uid}`);
    const account = await tx.get(ref);
    if (
      !account.exists || account.data().category !== 'Alumni' || account.data().status !== 'Needs Information'
    ) {
      throw new CampusError(
        'failed-precondition',
        'An administrator must request information before resubmission.',
      );
    }
    tx.update(ref, {
      degree,
      graduationYear,
      status: 'Pending Admin Review',
      resubmittedAt: Timestamp.now(),
    });
  });
  return { submitted: true };
}

export async function createCommunity(request) {
  const actor = requireUser(request);
  if (request.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access is required.');
  }
  const name = text(request.data.name, 100);
  const description = text(request.data.description, 1000);
  const operationId = text(request.data.operationId, 100);
  const choice = (key, fallback, options) => {
    const value = request.data[key] ?? fallback;
    if (!options.includes(value)) throw new CampusError('invalid-argument', `Choose a valid ${key}.`);
    return value;
  };
  const category = choice('category', 'General', [
    'Academic',
    'Programming',
    'Career',
    'Sports',
    'Society',
    'General',
  ]);
  const department = choice('department', 'All Departments', [
    'All Departments',
    'BSSE',
    'BSCS',
    'BSAI',
    'BSIT',
    'BBA',
    'PHARMD',
    'DPT',
  ]);
  const icon = choice('icon', 'groups', ['groups', 'school', 'code', 'career', 'sports', 'book']);
  const rules = text(request.data.rules ?? '', 2000);

  if (!name || !description || !/^[a-zA-Z0-9-]+$/.test(operationId)) {
    throw new CampusError('invalid-argument', 'Name and description are required.');
  }
  const id = digest(`${actor}:${operationId}`);
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`communities/${id}`);
    const nameRef = db.doc(`communityNames/${digest(name.toLowerCase())}`);
    const [existing, reserved] = await Promise.all([tx.get(ref), tx.get(nameRef)]);
    if (existing.exists) return;
    if (reserved.exists) {
      throw new CampusError('already-exists', 'A community with this name already exists.');
    }
    tx.create(nameRef, { communityId: id });
    tx.create(ref, {
      name,
      description,
      category,
      department,
      icon,
      rules,
      status: 'Active',
      createdBy: actor,
      createdAt: Timestamp.now(),
    });
    tx.create(db.collection('auditLog').doc(), {
      actor,
      action: 'createCommunity',
      target: id,
      timestamp: Timestamp.now(),
    });
  });
  return { id };
}

export async function setCommunityMembership(request) {
  const uid = requireUser(request);
  const communityId = text(request.data.communityId, 100);
  if (!/^[a-zA-Z0-9-]+$/.test(communityId) || typeof request.data.join !== 'boolean') {
    throw new CampusError('invalid-argument', 'Invalid membership request.');
  }
  await db.runTransaction(async (tx) => {
    const [account, community] = await Promise.all([
      tx.get(db.doc(`accounts/${uid}`)),
      tx.get(db.doc(`communities/${communityId}`)),
    ]);
    if (!account.exists || account.data().status !== 'Active') {
      throw new CampusError('permission-denied', 'An active account is required.');
    }
    if (!community.exists || community.data().status !== 'Active') {
      throw new CampusError('not-found', 'This community is unavailable.');
    }
    const ref = db.doc(`accounts/${uid}/memberships/${communityId}`);
    if (request.data.join) tx.set(ref, { communityId, joinedAt: Timestamp.now() });
    else tx.delete(ref);
  });
  return { saved: true };
}

async function activeMember(uid) {
  const account = await db.doc(`accounts/${uid}`).get();
  if (!account.exists || account.data().status !== 'Active') {
    throw new CampusError('permission-denied', 'An active account is required.');
  }
  return account.data();
}

async function communityAccess(uid, communityId) {
  const [account, community, membership] = await Promise.all([
    activeMember(uid),
    db.doc(`communities/${communityId}`).get(),
    db.doc(`accounts/${uid}/memberships/${communityId}`).get(),
  ]);
  if (!community.exists || community.data().status !== 'Active') {
    throw new CampusError('not-found', 'Community unavailable.');
  }
  if (!membership.exists) throw new CampusError('permission-denied', 'Join the community first.');
  return account;
}

function communityId(value) {
  const id = text(value, 100);
  if (!/^[A-Za-z0-9-]+$/.test(id)) throw new CampusError('invalid-argument', 'Invalid community.');
  return id;
}

export async function publishPost(request) {
  const uid = requireUser(request);
  const id = communityId(request.data.communityId);
  const author = await communityAccess(uid, id);
  const title = text(request.data.title, 150);
  const content = text(request.data.content, 3000);
  const operationId = text(request.data.operationId, 100);
  const photoPaths = request.data.photoPaths === undefined ? [] : request.data.photoPaths;
  if (!Array.isArray(photoPaths) || photoPaths.length > 5 || new Set(photoPaths).size !== photoPaths.length) {
    throw new CampusError('invalid-argument', 'Choose up to five different photos.');
  }
  if ((!content && !photoPaths.length) || !/^[A-Za-z0-9-]+$/.test(operationId)) {
    throw new CampusError('invalid-argument', 'Write a post or add a photo before publishing.');
  }
  const postId = digest(`${uid}:${operationId}`);
  const prefix = `${id}/${postId}/${uid}/`;
  if (photoPaths.some(path => typeof path !== 'string' || !path.startsWith(prefix)
    || !/^[a-f0-9]{64}\.(jpg|png|webp)$/.test(path.slice(prefix.length)))) {
    throw new CampusError('invalid-argument', 'Invalid post photo.');
  }
  const ref = db.doc(`communities/${id}/posts/${postId}`);
  await db.runTransaction(async (tx) => {
    const existing = await tx.get(ref);
    if (existing.exists && JSON.stringify(existing.data().photoPaths ?? []) !== JSON.stringify(photoPaths)) {
      throw new CampusError('already-exists', 'This draft has already been published with different photos.');
    }
    if (!existing.exists) {
      if (photoPaths.length && !(await tx.hasPostPhotos(uid, photoPaths))) {
        throw new CampusError('failed-precondition', 'A photo did not finish uploading. Try publishing again.');
      }
      tx.create(ref, {
        ...(photoPaths.length ? { photoPaths } : {}),
        title,
        content,
        authorId: uid,
        authorName: author.name,
        communityId: id,
        status: 'Published',
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      });
    }
  });
  return { postId };
}

export async function editPost(request) {
  const uid = requireUser(request);
  const id = communityId(request.data.communityId);
  const postId = communityId(request.data.postId);
  await activeMember(uid);
  const ref = db.doc(`communities/${id}/posts/${postId}`);
  const content = text(request.data.content, 3000);
  const title = request.data.remove === true ? '' : text(request.data.title, 150);
  await db.runTransaction(async (tx) => {
    const post = await tx.get(ref);
    if (!post.exists || post.data().authorId !== uid || post.data().status !== 'Published') {
      throw new CampusError('permission-denied', 'You can edit your own published post.');
    }
    if (!content && !request.data.remove && !post.data().photoPaths?.length) {
      throw new CampusError('invalid-argument', 'Post content is required.');
    }
    tx.update(
      ref,
      request.data.remove
        ? { status: 'Removed', updatedAt: Timestamp.now() }
        : { title, content, updatedAt: Timestamp.now() },
    );
  });
  return { saved: true };
}

export async function addComment(request) {
  const uid = requireUser(request);
  const id = communityId(request.data.communityId);
  const postId = communityId(request.data.postId);
  const author = await communityAccess(uid, id);
  const content = text(request.data.content, 1500);
  const operationId = text(request.data.operationId, 100);
  if (!content || !/^[A-Za-z0-9-]+$/.test(operationId)) {
    throw new CampusError('invalid-argument', 'Write a comment.');
  }
  const commentId = digest(`${uid}:${operationId}`);
  await db.runTransaction(async (tx) => {
    const post = await tx.get(db.doc(`communities/${id}/posts/${postId}`));
    if (!post.exists || post.data().status !== 'Published') {
      throw new CampusError('not-found', 'Post unavailable.');
    }
    const ref = db.doc(`communities/${id}/posts/${postId}/comments/${commentId}`);
    const existing = await tx.get(ref);
    if (!existing.exists) {
      tx.create(ref, {
        authorId: uid,
        authorName: author.name,
        content,
        status: 'Published',
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      });
    }
  });
  return { commentId };
}

export async function editComment(request) {
  const uid = requireUser(request);
  const id = communityId(request.data.communityId);
  const postId = communityId(request.data.postId);
  const commentId = communityId(request.data.commentId);
  await activeMember(uid);
  const content = text(request.data.content, 1500);
  if (!content && !request.data.remove) {
    throw new CampusError('invalid-argument', 'Comment content is required.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`communities/${id}/posts/${postId}/comments/${commentId}`);
    const comment = await tx.get(ref);
    if (!comment.exists || comment.data().authorId !== uid || comment.data().status !== 'Published') {
      throw new CampusError('permission-denied', 'You can edit your own published comment.');
    }
    tx.update(
      ref,
      request.data.remove
        ? { status: 'Removed', updatedAt: Timestamp.now() }
        : { content, updatedAt: Timestamp.now() },
    );
  });
  return { saved: true };
}

export async function setPostReaction(request) {
  const uid = requireUser(request);
  const id = communityId(request.data.communityId);
  const postId = communityId(request.data.postId);
  await communityAccess(uid, id);
  if (typeof request.data.helpful !== 'boolean') {
    throw new CampusError('invalid-argument', 'Invalid reaction.');
  }
  await db.runTransaction(async (tx) => {
    const post = await tx.get(db.doc(`communities/${id}/posts/${postId}`));
    if (!post.exists || post.data().status !== 'Published') {
      throw new CampusError('not-found', 'Post unavailable.');
    }
    const ref = db.doc(`communities/${id}/posts/${postId}/reactions/${uid}`);
    if (request.data.helpful) tx.set(ref, { userId: uid, createdAt: Timestamp.now() });
    else tx.delete(ref);
  });
  return { saved: true };
}

export async function reportPost(request) {
  const uid = requireUser(request);
  const id = communityId(request.data.communityId);
  const postId = communityId(request.data.postId);
  await activeMember(uid);
  const reason = text(request.data.reason, 100);
  if (!reason) throw new CampusError('invalid-argument', 'Select a report reason.');
  const post = await db.doc(`communities/${id}/posts/${postId}`).get();
  if (!post.exists || post.data().status !== 'Published') {
    throw new CampusError('not-found', 'Post unavailable.');
  }
  const reportId = digest(`${uid}:${id}:${postId}`);
  await db.doc(`reports/${reportId}`).create({
    reporterId: uid,
    communityId: id,
    postId,
    reason,
    status: 'Open',
    snapshot: post.data().content || post.data().title || 'Photo post',
    ...(post.data().photoPaths?.length ? { photoPaths: post.data().photoPaths } : {}),
    createdAt: Timestamp.now(),
  }).catch((error) => {
    if (error.code !== '23505') throw error;
  });
  return { submitted: true };
}

export async function moderatePost(request) {
  const actor = requireUser(request);
  if (request.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access is required.');
  }
  const reportId = communityId(request.data.reportId);
  const decision = request.data.decision;
  if (!['dismiss', 'remove'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Invalid decision.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`reports/${reportId}`);
    const report = await tx.get(ref);
    if (!report.exists || report.data().status !== 'Open') {
      throw new CampusError('failed-precondition', 'Report already reviewed.');
    }
    const postRef = db.doc(`communities/${report.data().communityId}/posts/${report.data().postId}`);
    if (decision === 'remove') {
      const post = await tx.get(postRef);
      if (post.exists) tx.update(postRef, { status: 'Removed', updatedAt: Timestamp.now() });
    }
    tx.update(ref, {
      status: decision === 'remove' ? 'Actioned' : 'Dismissed',
      resolution: decision,
      resolvedBy: actor,
      resolvedAt: Timestamp.now(),
    });
    tx.create(db.collection('auditLog').doc(), {
      actor,
      action: `report:${decision}`,
      target: reportId,
      timestamp: Timestamp.now(),
    });
  });
  return { reviewed: true };
}

// Mentorship defaults can be configured before deployment.
const mentorshipLimit = Math.max(1, Number(globalThis.Deno?.env.get('MENTORSHIP_PENDING_LIMIT')) || 5);
const mentorshipCooldownMs = Math.max(0, Number(globalThis.Deno?.env.get('MENTORSHIP_COOLDOWN_DAYS')) || 7) *
  86400000;
const mentorshipTopics = [
  'Career guidance',
  'Academic support',
  'Project guidance',
  'Portfolio review',
  'Interview preparation',
  'Other',
];
const mentorshipModes = ['Flexible', 'Online', 'On campus'];
const acceptedMentees = (mentorId) =>
  db.collection('mentorshipRequests').where('mentorId', '==', mentorId).where('status', '==', 'Accepted');
const mentorEligible = (account) =>
  account.status === 'Active' && ['Senior Student', 'Alumni'].includes(account.category);
export async function listMentors(request) {
  await activeMember(requireUser(request));
  let query = db.collection('accounts').where('status', '==', 'Active')
    .where('category', 'in', ['Senior Student', 'Alumni']).orderBy('__name__').limit(30);
  if (request.data?.cursor) query = query.startAfter(text(request.data.cursor, 128));
  const result = await query.get();
  return {
    mentors: await Promise.all(result.docs.map(async (doc) => {
      const a = doc.data();
      const activeMentees = (await acceptedMentees(doc.id).count().get()).data().count;
      const capacity = a.mentorshipCapacity ?? 5;
      return {
        id: doc.id,
        name: a.name,
        category: a.category,
        department: a.department || '',
        skills: a.skills || '',
        bio: a.bio || '',
        company: a.company || '',
        jobTitle: a.jobTitle || '',
        capacity,
        activeMentees,
        help: a.mentorshipHelp || '',
        timings: a.mentorshipTimings || '',
        languages: a.mentorshipLanguages || '',
        mode: a.mentorshipMode || 'Flexible',
        available: a.mentorshipAvailable !== false && activeMentees < capacity,
      };
    })),
    cursor: result.size === 30 ? result.docs[result.size - 1].id : null,
  };
}
export async function setMentorshipAvailability(request) {
  const uid = requireUser(request);
  if (typeof request.data.available !== 'boolean') {
    throw new CampusError('invalid-argument', 'Choose availability.');
  }
  const settings = {};
  if (request.data.capacity !== undefined) {
    if (!Number.isInteger(request.data.capacity) || request.data.capacity < 1 || request.data.capacity > 20) {
      throw new CampusError('invalid-argument', 'Choose a mentee capacity from 1 to 20.');
    }
    settings.mentorshipCapacity = request.data.capacity;
  }
  for (const [key, limit] of [['help', 600], ['timings', 200], ['languages', 100]]) {
    if (request.data[key] !== undefined) {
      settings[`mentorship${key[0].toUpperCase()}${key.slice(1)}`] = text(request.data[key], limit);
    }
  }
  if (request.data.mode !== undefined) {
    if (!mentorshipModes.includes(request.data.mode)) {
      throw new CampusError('invalid-argument', 'Choose a valid meeting preference.');
    }
    settings.mentorshipMode = request.data.mode;
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`accounts/${uid}`);
    const account = await tx.get(ref);
    if (!account.exists || !mentorEligible(account.data())) {
      throw new CampusError('permission-denied', 'An active mentor account is required.');
    }
    const active = await tx.get(acceptedMentees(uid));
    if (settings.mentorshipCapacity !== undefined && settings.mentorshipCapacity < active.size) {
      throw new CampusError(
        'failed-precondition',
        `You have ${active.size} active mentees. Complete a mentorship before reducing capacity.`,
      );
    }
    tx.update(ref, { ...settings, mentorshipAvailable: request.data.available });
  });
  return { saved: true };
}
export async function requestMentorship(request) {
  const uid = requireUser(request);
  const mentorId = text(request.data.mentorId, 128);
  const message = text(request.data.message, 1000);
  const topic = request.data.topic ?? 'Other', mode = request.data.mode ?? 'Flexible';
  const goal = text(request.data.goal ?? message, 1000);
  if (!mentorshipTopics.includes(topic) || !mentorshipModes.includes(mode) || !goal) {
    throw new CampusError('invalid-argument', 'Choose a topic, meeting preference and mentorship goal.');
  }
  if (!mentorId || mentorId.includes('/') || mentorId === uid || !message) {
    throw new CampusError('invalid-argument', 'Choose another mentor and write a request message.');
  }
  const id = digest(`${uid}:${mentorId}`);
  await db.runTransaction(async (tx) => {
    const senderRef = db.doc(`accounts/${uid}`);
    const ref = db.doc(`mentorshipRequests/${id}`);
    const [sender, mentor, existing, pending] = await Promise.all([
      tx.get(senderRef),
      tx.get(db.doc(`accounts/${mentorId}`)),
      tx.get(ref),
      tx.get(
        db.collection('mentorshipRequests').where('requesterId', '==', uid).where('status', '==', 'Pending'),
      ),
    ]);
    if (
      !sender.exists || sender.data().status !== 'Active' ||
      !['Junior Student', 'Senior Student'].includes(sender.data().category)
    ) throw new CampusError('permission-denied', 'An active student account is required.');
    if (!mentor.exists || !mentorEligible(mentor.data()) || mentor.data().mentorshipAvailable === false) {
      throw new CampusError('failed-precondition', 'This mentor is currently unavailable.');
    }
    if (existing.exists && ['Pending', 'Accepted'].includes(existing.data().status)) {
      throw new CampusError(
        'already-exists',
        'You already have a pending or accepted request with this mentor.',
      );
    }
    if (
      existing.exists && existing.data().status === 'Rejected' &&
      Date.now() - existing.data().updatedAt.toMillis() < mentorshipCooldownMs
    ) throw new CampusError('failed-precondition', 'Please wait before requesting this mentor again.');
    const active = await tx.get(acceptedMentees(mentorId));
    if (active.size >= (mentor.data().mentorshipCapacity ?? 5)) {
      throw new CampusError('failed-precondition', 'This mentor has reached their mentee capacity.');
    }
    if (pending.size >= mentorshipLimit) {
      throw new CampusError('resource-exhausted', `You can have up to ${mentorshipLimit} pending requests.`);
    }
    tx.set(ref, {
      requesterId: uid,
      mentorId,
      requesterName: sender.data().name,
      mentorName: mentor.data().name,
      message,
      topic,
      goal,
      mode,
      requesterCategory: sender.data().category,
      mentorCategory: mentor.data().category,
      status: 'Pending',
      conversationAuthorized: false,
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
    // Serialize concurrent requests from one student, including requests to different mentors.
    tx.update(senderRef, { lastMentorshipRequestAt: Timestamp.now() });
    notifyEvent(
      tx,
      mentorId,
      uid,
      'mentorship',
      id,
      'New mentorship request',
      'A student has requested your guidance.',
    );
  });
  return { id };
}
export async function respondMentorship(request) {
  const uid = requireUser(request);
  const id = communityId(request.data.id);
  const action = request.data.action;
  if (!['accept', 'reject', 'cancel', 'complete'].includes(action)) {
    throw new CampusError('invalid-argument', 'Invalid action.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`mentorshipRequests/${id}`);
    const [account, record] = await Promise.all([tx.get(db.doc(`accounts/${uid}`)), tx.get(ref)]);
    if (!account.exists || account.data().status !== 'Active' || !record.exists) {
      throw new CampusError('permission-denied', 'Request unavailable.');
    }
    const data = record.data();
    if ((action === 'cancel' ? data.requesterId : data.mentorId) !== uid) {
      throw new CampusError('permission-denied', 'You cannot change this request.');
    }
    if (data.status !== (action === 'complete' ? 'Accepted' : 'Pending')) {
      throw new CampusError('failed-precondition', 'This request has already been resolved.');
    }
    if (action === 'complete' && !mentorEligible(account.data())) {
      throw new CampusError('permission-denied', 'An active mentor account is required.');
    }
    if (!['cancel', 'complete'].includes(action)) {
      const student = await tx.get(db.doc(`accounts/${data.requesterId}`));
      if (!mentorEligible(account.data()) || !student.exists || student.data().status !== 'Active') {
        throw new CampusError('failed-precondition', 'Both accounts must be eligible and active.');
      }
    }
    if (action === 'accept') {
      const active = await tx.get(acceptedMentees(uid));
      if (active.size >= (account.data().mentorshipCapacity ?? 5)) {
        throw new CampusError(
          'failed-precondition',
          'Your mentee capacity is full. Complete an active mentorship or increase capacity.',
        );
      }
    }
    if (action === 'complete') {
      const sessions = await tx.get(
        ref.collection('sessions').where('status', 'in', ['Proposed', 'Confirmed']).limit(1),
      );
      if (!sessions.empty) {
        throw new CampusError(
          'failed-precondition',
          'Complete or cancel outstanding sessions before completing this mentorship.',
        );
      }
    }
    // Lock the mentor account as well as the request to serialize competing accepts/settings.
    if (['accept', 'complete'].includes(action)) {
      tx.update(db.doc(`accounts/${uid}`), { mentorshipUpdatedAt: Timestamp.now() });
    }
    const status =
      { accept: 'Accepted', reject: 'Rejected', cancel: 'Cancelled', complete: 'Completed' }[action];
    tx.update(ref, {
      status,
      conversationAuthorized: ['accept', 'complete'].includes(action),
      updatedAt: Timestamp.now(),
    });
    notifyEvent(
      tx,
      action === 'cancel' ? data.mentorId : data.requesterId,
      uid,
      'mentorship',
      id,
      `Mentorship request ${status.toLowerCase()}`,
      'Open the request to see its current status.',
    );
  });
  return { saved: true };
}
