import { CampusError, db, Timestamp } from './database.mjs';
import { createHash } from 'node:crypto';
import { notifyEvent } from './notifications.mjs';

const hash = (s) => createHash('sha256').update(s).digest('hex');
function text(v, max) {
  if (typeof v !== 'string' || !v.trim() || v.trim().length > max) {
    throw new CampusError('invalid-argument', 'Complete all project fields within their limits.');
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
  if (a.data()?.status !== 'Active') {
    throw new CampusError('permission-denied', 'Active campus account required.');
  }
  return a.data();
}
async function project(tx, projectId) {
  const ref = db.doc(`projects/${projectId}`), doc = await tx.get(ref);
  if (!doc.exists || doc.data().visibility !== 'Published') {
    throw new CampusError('not-found', 'Project unavailable.');
  }
  return { ref, data: doc.data() };
}
function owner(data, user) {
  if (data.ownerId !== user) {
    throw new CampusError('permission-denied', 'Only the project owner can do this.');
  }
}
export async function saveProject(r) {
  const user = uid(r), input = r.data || {}, projectId = id(input.id);
  const fields = {
    title: text(input.title, 120),
    description: text(input.description, 2000),
    skills: text(input.skills, 300),
    roles: text(input.roles, 300),
    capacity: input.capacity,
    status: input.status,
  };
  const category = input.category ?? 'General';
  const projectType = input.projectType ?? 'Personal';
  if (
    !['General', 'Mobile App', 'Web Development', 'AI / Data Science', 'Design', 'Research', 'Other']
      .includes(category) || !['FYP', 'Semester', 'Personal'].includes(projectType)
  ) throw new CampusError('invalid-argument', 'Choose a valid category and project type.');
  const links = {};
  for (const key of ['githubUrl', 'figmaUrl', 'demoUrl']) {
    const value = input[key] ?? '';
    if (typeof value !== 'string' || value.length > 500) {
      throw new CampusError('invalid-argument', 'Use a valid HTTPS project link.');
    }
    if (value.trim()) {
      let url;
      try {
        url = new URL(value.trim());
      } catch (_) {
        throw new CampusError('invalid-argument', 'Use a valid HTTPS project link.');
      }
      if (url.protocol !== 'https:' || !url.hostname || url.username || url.password) {
        throw new CampusError('invalid-argument', 'Use a valid HTTPS project link.');
      }
    }
    links[key] = value.trim();
  }
  let applicationDeadline = null;
  if (input.applicationDeadline != null) {
    if (
      typeof input.applicationDeadline !== 'string' || !Number.isFinite(Date.parse(input.applicationDeadline))
    ) throw new CampusError('invalid-argument', 'Choose a valid application deadline.');
    applicationDeadline = Timestamp.fromDate(new Date(input.applicationDeadline));
  }
  if (
    !Number.isInteger(fields.capacity) || fields.capacity < 2 || fields.capacity > 20 ||
    !['Open', 'Closed', 'Completed'].includes(fields.status)
  ) throw new CampusError('invalid-argument', 'Choose team size 2–20 and a valid status.');
  await db.runTransaction(async (tx) => {
    const a = await active(tx, user), ref = db.doc(`projects/${projectId}`), doc = await tx.get(ref);
    const metadata = { category, projectType, ...links, applicationDeadline };
    // Preserve metadata when older clients edit the original project fields.
    for (const key of Object.keys(metadata)) {
      if (!(key in input) && doc.exists && key in doc.data()) metadata[key] = doc.data()[key];
    }
    if (
      applicationDeadline && applicationDeadline.toMillis() <= Date.now() &&
      applicationDeadline.toMillis() !== doc.data()?.applicationDeadline?.toMillis()
    ) throw new CampusError('invalid-argument', 'Choose a future application deadline.');
    if (doc.exists) {
      owner(doc.data(), user);
      if (doc.data().visibility !== 'Published') {
        throw new CampusError('permission-denied', 'Removed projects cannot be restored.');
      }
      if (fields.capacity < doc.data().members.length) {
        throw new CampusError('failed-precondition', 'Team size cannot be smaller than the current team.');
      }
      tx.update(ref, { ...fields, ...metadata, ownerCategory: a.category, updatedAt: Timestamp.now() });
    } else {
      tx.create(ref, {
        ...fields,
        ...metadata,
        ownerCategory: a.category,
        ownerId: user,
        ownerName: a.name,
        members: [user],
        memberNames: { [user]: a.name },
        visibility: 'Published',
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      });
    }
  });
  return { id: projectId };
}
export async function applyToProject(r) {
  const user = uid(r), projectId = id(r.data.id), message = text(r.data.message, 1000);
  const applicationId = hash(`${projectId}:${user}`);
  await db.runTransaction(async (tx) => {
    const a = await active(tx, user),
      { data } = await project(tx, projectId),
      ref = db.doc(`projectApplications/${applicationId}`),
      prior = await tx.get(ref);
    if (data.members.includes(user)) {
      throw new CampusError('failed-precondition', 'You are already on this team.');
    }
    if (data.status !== 'Open' || data.members.length >= data.capacity) {
      throw new CampusError('failed-precondition', 'This project is not accepting applications.');
    }
    if (prior.exists && prior.data().status === 'Pending') return;
    if (data.applicationDeadline && data.applicationDeadline.toMillis() <= Date.now()) {
      throw new CampusError('failed-precondition', 'The application deadline has passed.');
    }
    if (prior.exists && !['Withdrawn', 'Left'].includes(prior.data().status)) {
      throw new CampusError(
        'failed-precondition',
        'An application has already been reviewed for this project.',
      );
    }
    tx.set(ref, {
      projectId,
      projectTitle: data.title,
      ownerId: data.ownerId,
      applicantId: user,
      applicantName: a.name,
      message,
      status: 'Pending',
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
    notifyEvent(
      tx,
      data.ownerId,
      user,
      'project',
      projectId,
      'New project application',
      'A campus member has applied to join your project.',
    );
  });
  return { id: applicationId };
}
export async function reviewProjectApplication(r) {
  const user = uid(r), applicationId = id(r.data.id), decision = r.data.decision;
  if (!['accept', 'reject', 'withdraw'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Invalid decision.');
  }
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const ref = db.doc(`projectApplications/${applicationId}`), doc = await tx.get(ref);
    if (!doc.exists) throw new CampusError('not-found', 'Application unavailable.');
    const a = doc.data();
    if (decision === 'withdraw') {
      if (a.applicantId !== user) {
        throw new CampusError('permission-denied', 'Only the applicant can withdraw.');
      }
      if (a.status === 'Withdrawn') return;
      if (a.status !== 'Pending') {
        throw new CampusError('failed-precondition', 'Only pending applications can be withdrawn.');
      }
      tx.update(ref, { status: 'Withdrawn', updatedAt: Timestamp.now() });
      notifyEvent(
        tx,
        a.ownerId,
        user,
        'project',
        a.projectId,
        'Project application withdrawn',
        'An applicant has withdrawn their request.',
      );
      return;
    }
    const { ref: projectRef, data } = await project(tx, a.projectId);
    owner(data, user);
    const status = decision === 'accept' ? 'Accepted' : 'Rejected';
    if (a.status === status) return;
    if (a.status !== 'Pending') throw new CampusError('failed-precondition', 'Application already reviewed.');
    if (decision === 'accept') {
      await active(tx, a.applicantId);
      if (data.status !== 'Open' || data.members.length >= data.capacity) {
        throw new CampusError(
          'failed-precondition',
          'Open the project and ensure a team place is available.',
        );
      }
      tx.update(projectRef, {
        members: [...data.members, a.applicantId],
        memberNames: { ...data.memberNames, [a.applicantId]: a.applicantName },
        updatedAt: Timestamp.now(),
      });
    }
    tx.update(ref, { status, updatedAt: Timestamp.now() });
    notifyEvent(
      tx,
      a.applicantId,
      user,
      'project',
      a.projectId,
      `Project application ${status.toLowerCase()}`,
      'Open the project to see your application and team status.',
    );
  });
  return { saved: true };
}
export async function leaveProjectTeam(r) {
  const user = uid(r), projectId = id(r.data.id), member = r.data.memberId ? id(r.data.memberId) : user;
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const { ref, data } = await project(tx, projectId);
    if (member !== user) owner(data, user);
    if (member === data.ownerId) {
      throw new CampusError('failed-precondition', 'The owner cannot leave. Close the project instead.');
    }
    if (!data.members.includes(member)) return;
    const application = db.doc(`projectApplications/${hash(`${projectId}:${member}`)}`),
      prior = await tx.get(application);
    const names = { ...data.memberNames };
    delete names[member];
    tx.update(ref, {
      members: data.members.filter((m) => m !== member),
      memberNames: names,
      updatedAt: Timestamp.now(),
    });
    if (prior.exists) {
      tx.update(application, { status: user === member ? 'Left' : 'Removed', updatedAt: Timestamp.now() });
    }
    notifyEvent(
      tx,
      user === member ? data.ownerId : member,
      user,
      'project',
      projectId,
      user === member ? 'Member left your project' : 'Removed from project team',
      'The project team has changed. Open the project for current details.',
    );
  });
  return { saved: true };
}
export async function sendProjectMessage(r) {
  const user = uid(r),
    projectId = id(r.data.id),
    content = text(r.data.content, 3000),
    messageId = hash(`${user}:${id(r.data.operationId)}`);
  await db.runTransaction(async (tx) => {
    const a = await active(tx, user),
      { data } = await project(tx, projectId),
      ref = db.doc(`projects/${projectId}/messages/${messageId}`),
      prior = await tx.get(ref);
    if (!data.members.includes(user)) {
      throw new CampusError('permission-denied', 'Only the project team can use this discussion.');
    }
    if (data.status === 'Completed') {
      throw new CampusError('failed-precondition', 'Completed project discussions are read-only.');
    }
    if (!prior.exists) {
      tx.create(ref, { authorId: user, authorName: a.name, content, createdAt: Timestamp.now() });
      for (const member of data.members) {
        notifyEvent(
          tx,
          member,
          user,
          'projectDiscussion',
          projectId,
          'New team message',
          'There is a new message in your private project discussion.',
        );
      }
    }
  });
  return { id: messageId };
}
export async function reportProject(r) {
  const user = uid(r),
    projectId = id(r.data.id),
    reason = text(r.data.reason, 500),
    reportId = hash(`project:${user}:${projectId}`);
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const { data } = await project(tx, projectId),
      ref = db.doc(`reports/${reportId}`),
      prior = await tx.get(ref);
    if (!prior.exists) {
      tx.create(ref, {
        type: 'project',
        projectId,
        reporterId: user,
        authorId: data.ownerId,
        reason,
        snapshot: `${data.title}\n${data.description}\nSkills: ${data.skills}\nRoles: ${data.roles}`,
        status: 'Open',
        createdAt: Timestamp.now(),
      });
    }
  });
  return { submitted: true };
}
export async function moderateProject(r) {
  const user = uid(r), reportId = id(r.data.reportId), decision = r.data.decision;
  if (r.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access required.');
  }
  if (!['dismiss', 'remove'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Invalid decision.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`reports/${reportId}`), report = await tx.get(ref);
    if (report.data()?.type !== 'project' || report.data().status !== 'Open') {
      throw new CampusError('failed-precondition', 'Report unavailable or already reviewed.');
    }
    const projectRef = db.doc(`projects/${report.data().projectId}`), doc = await tx.get(projectRef);
    if (decision === 'remove' && doc.exists) {
      tx.update(projectRef, { visibility: 'Removed', updatedAt: Timestamp.now() });
    }
    tx.update(ref, {
      status: decision === 'remove' ? 'Actioned' : 'Dismissed',
      resolvedBy: user,
      resolvedAt: Timestamp.now(),
    });
    tx.create(db.collection('auditLog').doc(), {
      actor: user,
      action: `project-report:${decision}`,
      target: reportId,
      timestamp: Timestamp.now(),
    });
  });
  return { reviewed: true };
}
