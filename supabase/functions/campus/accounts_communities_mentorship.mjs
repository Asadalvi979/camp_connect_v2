import {maxImages,verifyPostImages} from './community_media.mjs';
import {communityCategory,requireCommunity, saveCommunity, joinCommunity} from './community_governance.mjs';
import { CampusError, db, Timestamp } from './database.mjs';
import { createHash } from 'node:crypto';

const digest = (value) => createHash('sha256').update(value).digest('hex');
function requireUser(request) {
  if (!request.auth) throw new CampusError('unauthenticated', 'Please sign in again.');
  return request.auth.uid;
}

function text(value, limit = 200) {
  if (typeof value !== 'string' || value.trim().length > limit) {
    throw new CampusError('invalid-argument', 'Please check the submitted fields.');
  }
  return value.trim();
}

export const createCommunity = r => saveCommunity(r);
export const setCommunityMembership = joinCommunity;

async function activeMember(uid) {
  const account = await db.doc(`accounts/${uid}`).get();
  if (!account.exists || account.data().status !== 'Active') {
    throw new CampusError('permission-denied', 'An active account is required.');
  }
  return account.data();
}

export async function communityAccess(uid, communityId) {
  await requireCommunity(uid, communityId);
  return activeMember(uid);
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
  if (!Array.isArray(photoPaths) || photoPaths.length > maxImages || new Set(photoPaths).size !== photoPaths.length) {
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
    if (existing.exists && (existing.data().categoryId ?? null) !== (request.data.categoryId ?? null)) {
      throw new CampusError('already-exists','This draft already has a different category.');
    }
    if (!existing.exists) {
      const categoryId=request.data.categoryId;
      const categoryName=categoryId==null?null:await communityCategory(categoryId);
      if (photoPaths.length && !(await tx.hasPostPhotos(uid, photoPaths))) {
        throw new CampusError('failed-precondition', 'A photo did not finish uploading. Try publishing again.');
      }
      await verifyPostImages(photoPaths);
      tx.create(ref, {
        ...(photoPaths.length ? { photoPaths } : {}),
        ...(categoryName ? {categoryId,categoryName} : {}),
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
  await requireCommunity(uid, id);
  const ref = db.doc(`communities/${id}/posts/${postId}`);
  const content = text(request.data.content, 3000);
  const title = request.data.remove === true ? '' : text(request.data.title, 150);
  await db.runTransaction(async (tx) => {
    const post = await tx.get(ref);
    if (!post.exists || post.data().authorId !== uid || post.data().status !== 'Published') {
      throw new CampusError('permission-denied', 'You can edit your own published post.');
    }
    if (request.data.expectedUpdate != null && post.data().updatedAt?.toMillis() !== request.data.expectedUpdate)
      throw new CampusError('aborted','This post changed. Reopen it before editing.');
    const old=post.data().photoPaths??[];
    const paths=request.data.photoPaths??old;
    const prefix=id+'/'+postId+'/'+uid+'/';
    if(!Array.isArray(paths)||paths.length>maxImages||new Set(paths).size!==paths.length ||
      paths.some(p=>typeof p!=='string'||!p.startsWith(prefix)||!/^[a-f0-9]{64}\.(png|jpg|webp)$/.test(p.slice(prefix.length))))
      throw new CampusError('invalid-argument','Check the selected post photos.');
    const added=paths.filter(path=>!old.includes(path));
    if(added.length && !await tx.hasPostPhotos(uid,added))throw new CampusError('failed-precondition','A replacement photo is unavailable.');
    await verifyPostImages(added);
    if (!content && !request.data.remove && !paths.length) {
      throw new CampusError('invalid-argument', 'Post content is required.');
    }
    const categoryChange={};
    if (!request.data.remove && Object.hasOwn(request.data,'categoryId') &&
        request.data.categoryId !== (post.data().categoryId ?? null)) {
      categoryChange.categoryId=request.data.categoryId;
      categoryChange.categoryName=request.data.categoryId===null?null:await communityCategory(request.data.categoryId);
    }
    tx.update(
      ref,
      request.data.remove
        ? { status: 'Removed', updatedAt: Timestamp.now() }
        : { title, content, ...categoryChange, photoPaths:paths, updatedAt: Timestamp.now() },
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
    const parentId = request.data.parentId == null ? null : communityId(request.data.parentId);
    if (parentId) {
      const parent = (await tx.get(db.doc(`communities/${id}/posts/${postId}/comments/${parentId}`))).data();
      if (parent?.status !== 'Published' || parent.parentId) throw new CampusError('invalid-argument','Choose a published top-level comment.');
    }
    const existing = await tx.get(ref);
    if (existing.exists && (existing.data().content !== content || (existing.data().parentId ?? null) !== parentId)) {
      throw new CampusError('already-exists','This reply was already submitted.');
    }
    if (!existing.exists) {
      tx.create(ref, {
        authorId: uid,
        authorName: author.name,
        parentId,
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
  await requireCommunity(uid, id);
  const content = text(request.data.content, 1500);
  if (!content && !request.data.remove) {
    throw new CampusError('invalid-argument', 'Comment content is required.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`communities/${id}/posts/${postId}/comments/${commentId}`);
    const post = await tx.get(db.doc(`communities/${id}/posts/${postId}`));
    if (post.data()?.status !== 'Published') throw new CampusError('not-found','Post unavailable.');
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
    let target = post.ref;
    if (request.data.commentId != null) {
      target = post.ref.collection('comments').doc(communityId(request.data.commentId));
      if ((await tx.get(target)).data()?.status !== 'Published') throw new CampusError('not-found','Comment unavailable.');
    }
    const ref = target.collection('reactions').doc(uid);
    if (request.data.helpful) tx.set(ref, { userId: uid, createdAt: Timestamp.now() });
    else tx.delete(ref);
  });
  return { saved: true };
}

export async function reportPost(request) {
  const uid = requireUser(request);
  const id = communityId(request.data.communityId);
  const postId = communityId(request.data.postId);
  await requireCommunity(uid, id);
  const reason = text(request.data.reason, 100);
  if (!reason) throw new CampusError('invalid-argument', 'Select a report reason.');
  const post = await db.doc(`communities/${id}/posts/${postId}`).get();
  if (!post.exists || post.data().status !== 'Published') {
    throw new CampusError('not-found', 'Post unavailable.');
  }
  const commentId = request.data.commentId == null ? null : communityId(request.data.commentId);
  const evidence = commentId ? (await post.ref.collection('comments').doc(commentId).get()).data() : post.data();
  if (evidence?.status !== 'Published') throw new CampusError('not-found','Content unavailable.');
  const reportId = digest([uid,id,postId,...(commentId ? [commentId] : [])].join(':'));
  await db.doc(`reports/${reportId}`).create({
    reporterId: uid,
    communityId: id,
    postId,
    reason,
    status: 'Open',
    ...(commentId ? {commentId} : {}),
    snapshot: evidence.content || evidence.title || 'Photo post',
    ...(evidence.photoPaths?.length ? { photoPaths: evidence.photoPaths } : {}),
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
  if (!['review','dismiss','restrict','remove'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Invalid decision.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`reports/${reportId}`);
    const report = await tx.get(ref);
    if (!report.exists || !['Open','In Review'].includes(report.data().status) || !report.data().communityId || !report.data().postId) {
      throw new CampusError('failed-precondition', 'Report already reviewed.');
    }
    const postRef = db.doc(`communities/${report.data().communityId}/posts/${report.data().postId}`);
    const reason = text(request.data.reason,500);
    if (!reason) throw new CampusError('invalid-argument','Record the review reason.');
    if (decision === 'remove' || decision === 'restrict') {
      const target = report.data().commentId ? postRef.collection('comments').doc(report.data().commentId) : postRef;
      if ((await tx.get(target)).exists) tx.update(target, { status: decision === 'remove' ? 'Removed':'Restricted', updatedAt: Timestamp.now() });
    }
    tx.update(ref, {
      status: decision === 'review' ? 'In Review' : decision === 'dismiss' ? 'Dismissed' : 'Actioned',
      reasonForDecision:reason,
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
