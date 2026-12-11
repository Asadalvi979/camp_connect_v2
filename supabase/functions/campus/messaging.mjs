import { CampusError, db, Timestamp } from './database.mjs';
import { createHash } from 'node:crypto';
import { notifyEvent } from './notifications.mjs';

const hash = (value) => createHash('sha256').update(value).digest('hex');
const uidOf = (request) => {
  if (!request.auth) throw new CampusError('unauthenticated', 'Sign in first.');
  return request.auth.uid;
};
const value = (input, max = 128) => {
  if (typeof input !== 'string' || !input.trim() || input.trim().length > max) {
    throw new CampusError('invalid-argument', 'Check the submitted fields.');
  }
  return input.trim();
};
const idOf = (input) => {
  const id = value(input);
  if (id.includes('/')) throw new CampusError('invalid-argument', 'Invalid identifier.');
  return id;
};
async function active(tx, uid) {
  const a = await tx.get(db.doc(`accounts/${uid}`));
  if (!a.exists || a.data().status !== 'Active' || !['Student','Alumni'].includes(a.data().category)) {
    throw new CampusError('permission-denied', 'An active campus account is required.');
  }
  return a.data();
}
async function conversation(tx, uid, id, requireAccepted = false) {
  await active(tx, uid);
  const ref = db.doc(`conversations/${id}`), doc = await tx.get(ref);
  if (!doc.exists || !doc.data().participants.includes(uid)) {
    throw new CampusError('permission-denied', 'Conversation unavailable.');
  }
  const data = doc.data(), peer = data.participants.find((p) => p !== uid);
  if (requireAccepted) {
    await active(tx, peer);
    if (data.status !== 'Accepted' || Object.values(data.blockedBy || {}).some(Boolean)) {
      throw new CampusError(
        'permission-denied',
        'Messaging requires acceptance and neither member may be blocked.',
      );
    }
  }
  return { ref, data, peer };
}
export async function getConversationContact(request) {
  const uid = uidOf(request), id = idOf(request.data?.id);
  return db.runTransaction(async (tx) => {
    const { peer } = await conversation(tx, uid, id);
    const account = await tx.get(db.doc(`accounts/${peer}`));
    const a = account.data();
    if (a?.status !== 'Active') throw new CampusError('not-found', 'Member profile unavailable.');
    const category = a.category;
    // Participant-only public projection: never expose email, CMS ID or verification data.
    return {
      name: a.name || 'Campus member',
      category: ['Student', 'Alumni'].includes(category)
        ? category
        : 'Campus member',
      department: a.department || '',
      bio: a.bio || '',
      skills: a.skills || '',
    };
  });
}
export async function listMessagingMembers(request) {
  const uid = uidOf(request);
  const a = await db.doc(`accounts/${uid}`).get();
  if (!a.exists || a.data().status !== 'Active' || !['Student','Alumni'].includes(a.data().category)) {
    throw new CampusError('permission-denied', 'Active account required.');
  }
  let query = db.collection('accounts').where('status', '==', 'Active').where('category','in',['Student','Alumni']).orderBy('__name__').limit(30);
  if (request.data?.cursor) query = query.startAfter(idOf(request.data.cursor));
  const docs = await query.get();
  return {
    members: docs.docs.map((d) => ({
      id: d.id,
      name: d.data().name,
      category: d.data().category,
      department: d.data().department || '',
    })),
    cursor: docs.size === 30 ? docs.docs.at(-1).id : null,
  };
}
export async function openConversation(request) {
  const uid = uidOf(request), peer = idOf(request.data.peerId);
  if (uid === peer) throw new CampusError('invalid-argument', 'Choose another member.');
  const id = hash([uid, peer].sort().join(':'));
  await db.runTransaction(async (tx) => {
    const [a, b] = await Promise.all([active(tx, uid), active(tx, peer)]);
    const ref = db.doc(`conversations/${id}`);
    const [existing, first, second] = await Promise.all([
      tx.get(ref),
      tx.get(db.doc(`mentorshipRequests/${hash(`${uid}:${peer}`)}`)),
      tx.get(db.doc(`mentorshipRequests/${hash(`${peer}:${uid}`)}`)),
    ]);
    const mentorship = [first, second].some((d) =>
      d.exists && ['Accepted', 'Completed'].includes(d.data().status) &&
      d.data().conversationAuthorized === true
    );
    if (existing.exists) {
      const data = existing.data();
      if (Object.values(data.blockedBy || {}).some(Boolean)) {
        throw new CampusError('permission-denied', 'This member cannot be contacted.');
      }
      if (mentorship && data.status !== 'Accepted') {
        tx.update(ref, { status: 'Accepted', authorization: 'Mentorship', updatedAt: Timestamp.now() });
      }
      return;
    }
    const intro = mentorship ? '' : value(request.data.intro, 500);
    tx.create(ref, {
      participants: [uid, peer].sort(),
      names: { [uid]: a.name, [peer]: b.name },
      requesterId: uid,
      recipientId: peer,
      status: mentorship ? 'Accepted' : 'Pending',
      authorization: mentorship ? 'Mentorship' : 'Message request',
      intro,
      blockedBy: {},
      sequence: 0,
      incomingTotals: { [uid]: 0, [peer]: 0 },
      readTotals: { [uid]: 0, [peer]: 0 },
      lastMessage: '',
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
    if (!mentorship) {
      notifyEvent(
        tx,
        peer,
        uid,
        'conversation',
        id,
        'New message request',
        'A campus member would like to start a conversation.',
      );
    }
  });
  return { id };
}
export async function respondMessageRequest(request) {
  const uid = uidOf(request), id = idOf(request.data.id), decision = request.data.decision;
  if (!['accept', 'reject'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Choose accept or reject.');
  }
  await db.runTransaction(async (tx) => {
    const { ref, data, peer } = await conversation(tx, uid, id);
    await active(tx, peer);
    if (
      data.recipientId !== uid || data.status !== 'Pending' || Object.values(data.blockedBy).some(Boolean)
    ) {
      throw new CampusError(
        'permission-denied',
        'Only the recipient can review an available pending request.',
      );
    }
    tx.update(ref, { status: decision === 'accept' ? 'Accepted' : 'Rejected', updatedAt: Timestamp.now() });
    notifyEvent(
      tx,
      peer,
      uid,
      'conversation',
      id,
      `Message request ${decision === 'accept' ? 'accepted' : 'declined'}`,
      'Open the conversation to see its current status.',
    );
  });
  return { saved: true };
}
export async function sendMessage(request) {
  const uid = uidOf(request),
    id = idOf(request.data.id),
    operationId = idOf(request.data.operationId),
    content = value(request.data.content, 3000);
  const replyTo = request.data.replyTo == null ? null : idOf(request.data.replyTo);
  const messageId = hash(`${uid}:${operationId}`);
  await db.runTransaction(async (tx) => {
    const { ref, data, peer } = await conversation(tx, uid, id, true);
    const msg = ref.collection('messages').doc(messageId);
    if ((await tx.get(msg)).exists) return;
    if (replyTo) {
      const original = await tx.get(ref.collection('messages').doc(replyTo));
      if (!original.exists || original.data().removed) {
        throw new CampusError(
          'failed-precondition',
          'The message you are replying to is no longer available.',
        );
      }
    }
    const sequence = data.sequence + 1, total = (data.incomingTotals[peer] || 0) + 1;
    tx.create(msg, {
      senderId: uid,
      content,
      replyTo,
      sequence,
      recipientSequence: total,
      createdAt: Timestamp.now(),
      removed: false,
    });
    tx.update(ref, {
      sequence,
      incomingTotals: { ...data.incomingTotals, [peer]: total },
      lastMessage: content.slice(0, 120),
      updatedAt: Timestamp.now(),
    });
    notifyEvent(
      tx,
      peer,
      uid,
      'conversation',
      id,
      'New private message',
      'You have a new message. Open the conversation to read it.',
    );
  });
  return { messageId };
}
export async function markConversationRead(request) {
  const uid = uidOf(request), id = idOf(request.data.id), seen = request.data.seen;
  if (!Number.isSafeInteger(seen) || seen < 0) {
    throw new CampusError('invalid-argument', 'Invalid read position.');
  }
  await db.runTransaction(async (tx) => {
    const { ref, data } = await conversation(tx, uid, id);
    const next = Math.max(data.readTotals[uid] || 0, Math.min(seen, data.incomingTotals[uid] || 0));
    tx.update(ref, { readTotals: { ...data.readTotals, [uid]: next } });
  });
  return { saved: true };
}
export async function setConversationBlock(request) {
  const uid = uidOf(request), id = idOf(request.data.id);
  if (typeof request.data.blocked !== 'boolean') {
    throw new CampusError('invalid-argument', 'Choose a block setting.');
  }
  await db.runTransaction(async (tx) => {
    const { ref, data } = await conversation(tx, uid, id);
    tx.update(ref, { blockedBy: { ...data.blockedBy, [uid]: request.data.blocked } });
  });
  return { saved: true };
}
export async function reportMessage(request) {
  const uid = uidOf(request),
    id = idOf(request.data.id),
    messageId = idOf(request.data.messageId),
    reason = value(request.data.reason, 200);
  await db.runTransaction(async (tx) => {
    const { ref } = await conversation(tx, uid, id);
    const msg = await tx.get(ref.collection('messages').doc(messageId));
    const report = db.doc(`reports/${hash(`message:${uid}:${id}:${messageId}`)}`),
      existing = await tx.get(report);
    if (!msg.exists || msg.data().removed) throw new CampusError('not-found', 'Message unavailable.');
    if (!existing.exists) {
      tx.create(report, {
        type: 'message',
        conversationId: id,
        messageId,
        reporterId: uid,
        authorId: msg.data().senderId,
        snapshot: msg.data().content,
        reason,
        status: 'Open',
        createdAt: Timestamp.now(),
      });
    }
  });
  return { submitted: true };
}
export async function moderateMessage(request) {
  const uid = uidOf(request);
  if (request.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access required.');
  }
  const id = idOf(request.data.reportId), decision = request.data.decision;
  if (!['dismiss', 'remove'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Invalid decision.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`reports/${id}`), report = await tx.get(ref);
    if (!report.exists || report.data().type !== 'message' || report.data().status !== 'Open') {
      throw new CampusError('failed-precondition', 'Report unavailable.');
    }
    const data = report.data(),
      chatRef = db.doc(`conversations/${data.conversationId}`),
      msgRef = chatRef.collection('messages').doc(data.messageId);
    const [msg, chat] = await Promise.all([tx.get(msgRef), tx.get(chatRef)]);
    if (decision === 'remove' && msg.exists) {
      tx.update(msgRef, { content: 'Message removed by moderation.', removed: true });
      if (chat.exists && chat.data().sequence === msg.data().sequence) {
        tx.update(chatRef, { lastMessage: 'Message removed by moderation.' });
      }
    }
    tx.update(ref, {
      status: decision === 'remove' ? 'Actioned' : 'Dismissed',
      resolvedBy: uid,
      resolvedAt: Timestamp.now(),
    });
    tx.create(db.collection('auditLog').doc(), {
      actor: uid,
      action: `message-report:${decision}`,
      target: id,
      timestamp: Timestamp.now(),
    });
  });
  return { reviewed: true };
}
