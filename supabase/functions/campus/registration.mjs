import { CampusError, db } from './database.mjs';

function requireVersion(value) {
  if (!Number.isSafeInteger(value) || value < 1) {
    throw new CampusError('invalid-argument', 'Refresh the account before continuing.');
  }
  return value;
}

export async function registerAccount({ auth, data }) {
  if (!auth.emailConfirmed) throw new CampusError('failed-precondition', 'Verify your email first.');
  return db.identityCommand('register_identity', [auth.uid, JSON.stringify(data)]);
}

async function change(request, operation, target, args) {
  if (typeof target !== 'string' || !/^[0-9a-f-]{36}$/i.test(target)) {
    throw new CampusError('invalid-argument', 'Choose a valid account.');
  }
  return db.identityCommand('change_identity', [
    request.auth.uid, target, operation, requireVersion(request.data.version), JSON.stringify(args),
  ]);
}

export const assignReview = r => change(r, 'assign', r.data.uid, {});
export const reviewAlumni = r => {
  if (!['approve','reject','information'].includes(r.data.decision)) {
    throw new CampusError('invalid-argument', 'Choose a review decision.');
  }
  return change(r, r.data.decision, r.data.uid, {reason:r.data.reason, fields:r.data.fields});
};
export const setMemberStatus = r => change(r, 'status', r.data.uid, {status:r.data.status,reason:r.data.reason});
export const releaseCms = r => change(r, 'release', r.data.uid, {reason:r.data.reason,fraudReference:r.data.fraudReference});
export const resubmitAlumni = r => {
  const {version, ...fields} = r.data;
  if (Object.keys(fields).some(k => !['degree','graduationYear'].includes(k))) {
    throw new CampusError('invalid-argument','Only requested academic details may be changed.');
  }
  return change(r, 'resubmit', r.auth.uid, fields);
};
