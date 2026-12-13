import {recordReviewRequest, reviewDetail} from './account_management.mjs';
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
export const reviewAlumni = async r => {
  if (!['approve','reject','information'].includes(r.data.decision)) {
    throw new CampusError('invalid-argument', 'Choose a review decision.');
  }
  const result = await change(r, r.data.decision, r.data.uid, {reason:r.data.reason, fields:r.data.fields});
  if(r.data.decision==='information') await recordReviewRequest(r.data.uid,r.data.version+1,r.data.instructions ?? r.data.reason,r.data.requestFixture);
  return result;
};
export const setMemberStatus = r => change(r, 'status', r.data.uid, {status:r.data.status,reason:r.data.reason});
export const releaseCms = r => change(r, 'release', r.data.uid, {reason:r.data.reason,fraudReference:r.data.fraudReference});
export const resubmitAlumni = async r => {
  const {version, academicSelection, ...fields} = r.data;
  if (Object.keys(fields).some(k => !['degree','graduationYear'].includes(k))) {
    throw new CampusError('invalid-argument','Only requested academic details may be changed.');
  }
  const detail=await reviewDetail({auth:r.auth,data:{uid:r.auth.uid}});
  if(detail.fixtureRequested){
    const [file]=await db.accountQuery("select 1 from campus_private.identity_files where uid=$1 and kind='evidence' and revision=$2 and replaced_at is null",[r.auth.uid,version]);
    if(!file) throw new CampusError('failed-precondition','Attach the requested fixture first.');
  }
  let labels;
  if(academicSelection){
    if('degree' in fields || academicSelection.semesterId) throw new CampusError('invalid-argument','Select an Alumni program.');
    const [row]=await db.accountQuery('select campus_private.academic_labels($1,$2,null,false) as labels',[academicSelection.departmentId,academicSelection.programId]);
    labels=row.labels; fields.degree=labels.degree;
  } else if('degree' in fields){
    const [assignment]=await db.accountQuery('select 1 from campus_private.academic_assignments where uid=$1',[r.auth.uid]);
    if(assignment) throw new CampusError('invalid-argument','Select a catalog program for this correction.');
  }
  const result=await change(r,'resubmit',r.auth.uid,fields);
  if(labels){
    await db.accountQuery(`insert into campus_private.academic_assignments(uid,department_id,program_id) values($1,$2,$3)
      on conflict(uid) do update set department_id=excluded.department_id,program_id=excluded.program_id,semester_id=null,verified_by=null,changed_at=now()`,
      [r.auth.uid,labels.departmentId,labels.programId]);
    await db.accountQuery('select campus_private.project_identity($1,$2::text::jsonb)',[r.auth.uid,JSON.stringify(labels)]);
  }
  return result;
};
