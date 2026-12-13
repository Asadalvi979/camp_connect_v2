import { CampusError, db, Timestamp } from './database.mjs';
import {notifyEvent} from './notifications.mjs';
import { createHash } from 'node:crypto';

function text(v, max) {
  if (typeof v !== 'string' || !v.trim() || v.trim().length > max) {
    throw new CampusError('invalid-argument', 'Complete all resource fields.');
  }
  return v.trim();
}
function id(v) {
  const s = text(v, 128);
  if (!/^[\w-]+$/.test(s)) throw new CampusError('invalid-argument', 'Invalid identifier.');
  return s;
}
function uid(r) {
  if (!r.auth) throw new CampusError('unauthenticated', 'Sign in first.');
  return r.auth.uid;
}
async function active(tx, user) {
  const a = await tx.get(db.doc(`accounts/${user}`));
  if (a.data()?.status !== 'Active') throw new CampusError('permission-denied', 'Active account required.');
  return a.data();
}
const visible = status => ['Published','Under Review'].includes(status);
export async function saveResource() {
  throw new CampusError('invalid-argument','Use the managed resource form and confirm the publication receipt.');
}
async function updateState(tx,ref,d,status) {
  const [row]=await db.accountQuery(`update campus_private.academic_resources set status=$2,
    revision=revision+1,updated_at=now() where id=$1 returning revision`,[ref.id,status]);
  tx.update(ref,{status,revision:row?.revision??(d.revision??0)+1,updatedAt:Timestamp.now()});
}
export async function removeResource(r) {
  const user = uid(r), ref = db.doc(`resources/${id(r.data.id)}`);
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const d = await tx.get(ref);
    if (!d.exists || d.data().authorId !== user) {
      throw new CampusError('permission-denied', 'Only the owner can remove this resource.');
    }
    if (!visible(d.data().status)) throw new CampusError('failed-precondition','Resource unavailable.');
    if(d.data().fileAvailable && d.data().revision!==r.data.expectedRevision)
      throw new CampusError('aborted','Refresh and review the latest revision before deletion.');
    await updateState(tx,ref,d.data(),'Removed');
    tx.create(db.collection('auditLog').doc(),{actor:user,action:'resource-owner-remove',target:ref.id,timestamp:Timestamp.now()});
  });
  return { removed: true };
}
export async function reportResource(r) {
  const user = uid(r), resourceId = id(r.data.id), reason = text(r.data.reason, 500);
  const reportId = createHash('sha256').update(`resource:${user}:${resourceId}`).digest('hex');
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const ref = db.doc(`reports/${reportId}`),
      d = await tx.get(db.doc(`resources/${resourceId}`)),
      prior = await tx.get(ref);
    if (!visible(d.data()?.status)) throw new CampusError('not-found', 'Resource unavailable.');
    if (!prior.exists || prior.data().status !== 'Open') {
      tx.set(ref, {
        type: 'resource',
        resourceId,
        reporterId: user,
        authorId: d.data().authorId,
        reason,
        snapshot: `${d.data().title}\n${d.data().description}`,
        status: 'Open',
        createdAt: Timestamp.now(),
      });
    }
  });
  return { submitted: true };
}
export async function moderateResource(r) {
  const user = uid(r), reportId = id(r.data.reportId), decision = r.data.decision;
  if (r.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access required.');
  }
  if (!['review','dismiss', 'restrict', 'restore', 'remove'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Invalid decision.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`reports/${reportId}`), report = await tx.get(ref);
    if (report.data()?.type !== 'resource' || (decision==='restore' ? report.data().status!=='Actioned' : report.data().status!=='Open')) {
      throw new CampusError('failed-precondition', 'Report unavailable or already reviewed.');
    }
    const resource = db.doc(`resources/${report.data().resourceId}`), d = await tx.get(resource);
    const reason=text(r.data.reason,500);
    if(!d.exists) throw new CampusError('not-found','Resource unavailable.');
    if(decision==='restore' && (!['Restricted','Removed'].includes(d.data().status) || report.data().decisionRevision!==d.data().revision))
      throw new CampusError('failed-precondition','Review the current resource decision.');
    if(decision==='review' && d.data().status!=='Published') throw new CampusError('failed-precondition','Only a published resource can enter review.');
    if(decision==='restore' && d.data().fileAvailable){
      const [file]=await db.accountQuery(`select 1 from campus_private.academic_resources r join campus_private.academic_files f on f.id=r.current_file
        join storage.objects o on o.bucket_id='academic-files' and o.name=f.object_key where r.id=$1 and f.state='attached'`,[resource.id]);
      if(!file)throw new CampusError('failed-precondition','A current verified file is required for restoration.');
    }
    const next={review:'Under Review',dismiss:d.data().status==='Under Review'?'Published':null,restrict:'Restricted',remove:'Removed',restore:'Published'}[decision];
    if(next) await updateState(tx,resource,d.data(),next);
    tx.update(ref, {
      status: decision==='review'?'Open':decision==='dismiss'?'Dismissed':decision==='restore'?'Restored':'Actioned',
      decision,reasonForDecision:reason,decisionRevision:(d.data().revision??0)+1,
      resolvedBy: user,
      resolvedAt: Timestamp.now(),
    });
    if(['restrict','remove'].includes(decision)){
      notifyEvent(tx,d.data().authorId,user,'resource',resource.id,'Academic resource update',
        decision==='restrict'?'Your academic resource has been restricted following review.':'Your academic resource has been removed following review.');
    }
    tx.create(db.collection('auditLog').doc(), {
      actor: user,
      action: `resource-report:${decision}`,
      target: reportId,resourceId:resource.id,reason,
      timestamp: Timestamp.now(),
    });
  });
  return { reviewed: true };
}

// Bookmarks store identifiers only; saved listings always resolve current published data.
export async function setResourceSaved(r) {
  const user = uid(r), resourceId = id(r.data.id);
  if (typeof r.data.saved !== 'boolean') {
    throw new CampusError('invalid-argument', 'Choose whether to save this resource.');
  }
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const ref = db.doc(`accounts/${user}/savedResources/${resourceId}`), prior = await tx.get(ref);
    const resource = await tx.get(db.doc(`resources/${resourceId}`));
    if (r.data.saved && !visible(resource.data()?.status)) {
      throw new CampusError('not-found', 'Resource is no longer available.');
    }
    if (r.data.saved && !prior.exists) tx.create(ref, { resourceId, createdAt: Timestamp.now() });
    if (!r.data.saved && prior.exists) tx.delete(ref);
  });
  return { saved: r.data.saved };
}
export async function listSavedResources(r) {
  const user = uid(r);
  await db.runTransaction(async (tx) => active(tx, user));
  let query = db.collection(`accounts/${user}/savedResources`).orderBy('__name__').limit(30);
  if (r.data?.cursor) query = query.startAfter(id(r.data.cursor));
  const bookmarks = await query.get();
  const resources = bookmarks.empty
    ? []
    : await db.getAll(...bookmarks.docs.map((d) => db.doc(`resources/${d.id}`)));
  return {
    resources: resources.map((d) =>
      visible(d.data()?.status)
        ? {
          ...d.data(),
          id: d.id,
          createdAt: d.data().createdAt?.toMillis() ?? null,
          updatedAt: d.data().updatedAt?.toMillis() ?? null,
        }
        : { id: d.id, unavailable: true }
    ),
    cursor: bookmarks.size === 30 ? bookmarks.docs.at(-1).id : null,
  };
}
export async function getResourceAuthor(r) {
  const user = uid(r), resourceId = id(r.data.id);
  return db.runTransaction(async (tx) => {
    await active(tx, user);
    const resource = await tx.get(db.doc(`resources/${resourceId}`));
    if (!visible(resource.data()?.status)) throw new CampusError('not-found', 'Resource unavailable.');
    const account=await tx.get(db.doc(`accounts/${resource.data().authorId}`));
    const author=await tx.get(db.doc(`profiles/${resource.data().authorId}`));
    if (account.data()?.status !== 'Active' || !author.exists || author.data().privacy==='Private') {
      throw new CampusError('not-found', 'Uploader profile unavailable.');
    }
    const a = author.data();
    return {
      id: author.id,
      name: a.name,
      category: a.category,
      department: a.department || '',
      bio: a.bio || '',
      skills: a.skills || '',
      jobTitle: a.jobTitle || '',
      company: a.company || '',
    };
  });
}
