import { CampusError, db } from './database.mjs';
import { randomUUID } from 'node:crypto';

const invalid = (message) => new CampusError('invalid-argument', message);
const denied = () => new CampusError('permission-denied', 'This account cannot access that record.');
const conflict = () => new CampusError('aborted', 'This record changed. Refresh before submitting.');
function value(input, max, required = false) {
  if (typeof input !== 'string' || input.trim().length > max || (required && !input.trim()))
    throw invalid('Check the required fields and their length.');
  return input.trim();
}
const query = (...args) => db.accountQuery(...args);
async function own(uid) {
  const [r] = await query(
    "select data from public.campus_records where collection='accounts' and id=$1",
    [uid],
  );
  if (!r) throw denied();
  return r.data;
}
export async function personalProfile({ auth }) {
  const a = await own(auth.uid);
  const [pref] = await query('select * from campus_private.profile_preferences where uid=$1', [
    auth.uid,
  ]);
  const requests = await query(
    "select kind,state,personal_email from campus_private.account_requests where uid=$1 and state in ('Pending','Approved')",
    [auth.uid],
  );
  const academicSelection = await query(`
    select i.id, i.kind, i.name, i.parent_id as "parentId", i.available
    from campus_private.academic_assignments a join campus_private.catalog_availability i
    on i.id in (a.department_id,a.program_id,a.semester_id) where a.uid=$1`, [auth.uid]);
  return {
    ...a,
    academicSelection,
    bio: pref?.bio ?? a.bio ?? '',
    links: pref?.links ?? a.links ?? '',
    showBio: pref?.show_bio ?? true,
    showLinks: pref?.show_links ?? false,
    revision: Number(pref?.revision ?? 0),
    requests,
    academicRequests: await query('select decision,decision_reason as reason from campus_private.academic_requests where uid=$1 order by created_at desc limit 1',[auth.uid]),
  };
}
export async function saveProfile({ auth, data }) {
  const before = await personalProfile({ auth });
  const limits = {
    name: 100,

    bio: 1000,
    skills: 500,
    interests: 500,
    links: 1000,
  };
  if (before.category === 'Alumni')
    Object.assign(limits, { jobTitle: 100, company: 100, industry: 100 });
  const toggles = ['showBio', 'showLinks'];
  if (
    Object.keys(data).some(
      (k) =>
        !(
          Object.hasOwn(limits, k) ||
          toggles.includes(k) ||
          k === 'revision'
        ),
    )
  )
    throw invalid('Only editable profile fields may be changed.');
  if (data.revision !== before.revision) throw conflict();
  const fields = {};
  for (const [k, max] of Object.entries(limits)) fields[k] = value(data[k] ?? before[k] ?? '', max, k === 'name');
  for (const url of fields.links.split(/\s+/).filter(Boolean)) {
    try {
      const u = new URL(url);
      if (u.protocol !== 'https:' || !u.hostname.includes('.') || u.username || u.password)
        throw Error();
    } catch {
      throw invalid('Enter complete HTTPS links without credentials.');
    }
  }
  for (const k of toggles)
    if (k in data && typeof data[k] !== 'boolean') throw invalid('Choose a visibility setting.');
  const showBio = data.showBio ?? before.showBio,
    showLinks = data.showLinks ?? before.showLinks;
  await query(
    `insert into campus_private.profile_preferences as p (uid,bio,links,show_bio,show_links) values($1,$2,$3,$4,$5)
    on conflict(uid) do update set bio=excluded.bio,links=excluded.links,show_bio=excluded.show_bio,show_links=excluded.show_links,revision=p.revision+1`,
    [auth.uid, fields.bio, fields.links, showBio, showLinks],
  );
  fields.bio = showBio ? fields.bio : '';
  fields.links = showLinks ? fields.links : '';
  await db.runTransaction(async (tx) => {
    tx.update(db.doc('accounts/' + auth.uid), fields);
    tx.set(db.doc('profiles/' + auth.uid), {
      ...fields,
      department: before.department ?? '', degree: before.degree ?? '', semester: before.semester ?? null,
      category: before.category,
      ...(before.graduationYear ? { graduationYear: before.graduationYear } : {}),
      ...(before.avatarPath ? { avatarPath: before.avatarPath } : {}),
    });
  });
  return { saved: true };
}
export async function requestAccountReview({ auth, data }) {
  const { kind } = data;
  let email = null;
  if (kind === 'graduation') {
    const a = await own(auth.uid);
    email = value(data.email, 254, true).toLowerCase();
    if (
      a.category !== 'Student' ||
      !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email) ||
      email.endsWith('@student.riphahsahiwal.edu.pk')
    )
      throw invalid('Use your personal email for graduation review.');
  } else if (kind !== 'deletion') throw invalid('Choose a supported request.');
  await query(
    `insert into campus_private.account_requests(uid,kind,personal_email) values($1,$2,$3) on conflict do nothing`,
    [auth.uid, kind, email],
  );
  const [request] = await query(
    "select state,personal_email from campus_private.account_requests where uid=$1 and kind=$2 and state in ('Pending','Approved')",
    [auth.uid, kind],
  );
  if (request.personal_email !== email) throw conflict();
  return { state: request.state };
}
export async function graduationQueue({ auth }) {
  if (!auth.token.admin) throw denied();
  return {
    requests:
      await query(`select r.id::text,r.state,a.uid, p.data->>'name' as name from campus_private.account_requests r
    join campus_private.accounts a on a.uid=r.uid join public.campus_records p on p.collection='accounts' and p.id=a.uid::text
    where r.kind='graduation' and r.state='Pending' and a.status='Active' and a.role='Student' order by r.id limit 100`),
  };
}
export async function reviewGraduation({ auth, data }) {
  if (!auth.token.admin) throw denied();
  const reference = value(data.reference, 200, true);
  if (!/^\d{4}$/.test(data.year ?? '')) throw invalid('Enter the reviewed graduation year.');
  const rows = await query(
    `update campus_private.account_requests r set state='Approved',reviewer=$1,reviewed_at=now(),reference=$3,review_epoch=a.epoch,graduation_year=$4,reviewer_epoch=$5
    from campus_private.accounts a where r.id::text=$2 and a.uid=r.uid and a.role='Student' and a.status='Active'
    and r.kind='graduation' and r.state='Pending' returning r.id`,
    [auth.uid, data.id, reference, data.year, auth.epoch],
  );
  if (!rows.length) throw conflict();
  return { saved: true };
}
export async function reviewDetail({ auth, data }) {
  const target = value(data.uid, 36, true);
  const [a] = await query('select * from campus_private.accounts where uid::text=$1', [target]);
  if (!a || (a.uid !== auth.uid && !(auth.token.admin && a.reviewer === auth.uid))) throw denied();
  const [request] = await query(
    'select instructions,wants_fixture from campus_private.review_requests where uid=$1 and version=$2',
    [target, a.version],
  );
  const history = await query(
    'select action,to_status,version,happened_at from campus_private.identity_events where uid=$1 order by id desc limit 100',
    [target],
  );
  const [file] = await query(
    "select path,revision from campus_private.identity_files where uid=$1 and kind='evidence' and replaced_at is null",
    [target],
  );
  return {
    instructions: request?.instructions ?? '',
    fixtureRequested: request?.wants_fixture === true,
    history,
    evidence: ['Needs Information', 'Pending Admin Review'].includes(a.status) ? file?.path : null,
  };
}
export async function recordReviewRequest(uid, version, instructions, wantsFixture) {
  await query(
    'insert into campus_private.review_requests(uid,version,instructions,wants_fixture) values($1,$2,$3,$4)',
    [uid, version, value(instructions, 500, true), wantsFixture === true],
  );
}

export const syntheticEvidence =
  'CampConnect development fixture v1\nNo personal or institutional documents.\n';
let storeFile, fetchFile;
export function configureIdentityStorage(write, read) {
  storeFile = write;
  fetchFile = read;
}
export async function readIdentityFile({ auth, data }) {
  const path = value(data.path, 120, true);
  const [{ allowed }] = await query('select campus_private.authorize_file_read($1,$2,$3) as allowed', [
    auth.uid,
    auth.sessionId,
    path,
  ]);
  if (!allowed) throw denied();
  return { content: await fetchFile(path) };
}
export async function saveIdentityFile({ auth, data }) {
  const a = await own(auth.uid),
    evidence = data.kind === 'evidence';
  if (!evidence && data.kind !== 'avatar') throw invalid('Unknown file category.');
  if (evidence) {
    const detail = await reviewDetail({ auth, data: { uid: auth.uid } });
    if (
      a.category !== 'Alumni' ||
      a.status !== 'Needs Information' ||
      !detail.fixtureRequested ||
      data.revision !== a.statusVersion
    )
      throw denied();
    if (data.content !== syntheticEvidence || data.remove)
      throw invalid('Only the exact development fixture is accepted.');
  } else if (a.status !== 'Active' || !['Alumni', 'Student'].includes(a.category)) throw denied();
  const [current] = await query(
    'select path from campus_private.identity_files where uid=$1 and kind=$2 and replaced_at is null for update',
    [auth.uid, data.kind],
  );
  if ((data.previous ?? null) !== (current?.path ?? null)) throw conflict();
  const path = auth.uid + '/' + randomUUID() + (evidence ? '.txt' : '.png');
  if (!data.remove) {
    if (!storeFile) throw new CampusError('failed-precondition', 'Storage is unavailable.');
    await storeFile(path, data.kind, data.content);
  }
  await query(
    'update campus_private.identity_files set replaced_at=now() where uid=$1 and kind=$2 and replaced_at is null',
    [auth.uid, data.kind],
  );
  if (!data.remove)
    await query(
      'insert into campus_private.identity_files(path,uid,kind,revision) values($1,$2,$3,$4)',
      [path, auth.uid, data.kind, a.statusVersion],
    );
  if (!evidence) {
    await query(
      "update public.campus_records set data=data||jsonb_build_object('avatarPath',$2::text) where id=$1 and collection in ('profiles','accounts')",
      [auth.uid, data.remove ? null : path],
    );
  }
  return { path: data.remove ? null : path };
}
