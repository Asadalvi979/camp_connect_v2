import {fixtureNumbers,cmsParts,studentSelection,seedSyntheticCatalog} from './synthetic-catalog.mjs';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { writeFile } from 'node:fs/promises';
import postgres from 'postgres';
import { localTarget, fixturePassword } from './local-target.mjs';
import { otpFor } from './transport.mjs';
import { syntheticEvidence } from '../functions/campus/account_management.mjs';

const cfg = await localTarget(),
  password = await fixturePassword();
const sql = postgres(cfg.DB_URL, { max: 3, prepare: false, onnotice() {} });
const tag = randomUUID().slice(0, 8);
const address = (label, student = false) =>
  'p07-' + tag + '-' + label + '@' + (student ? 'student.riphahsahiwal.edu.pk' : 'example.test');
const fixture = {};
const delay = (ms) => new Promise((r) => setTimeout(r, ms));
async function api(path, body, token, method) {
  return fetch(new URL(path, cfg.API_URL), {
    method: method ?? (body ? 'POST' : 'GET'),
    redirect: 'error',
    signal: AbortSignal.timeout(60000),
    headers: {
      apikey: cfg.PUBLISHABLE_KEY,
      ...(token ? { authorization: 'Bearer ' + token } : {}),
      ...(body ? { 'content-type': 'application/json' } : {}),
    },
    body: body && JSON.stringify(body),
  });
}
async function ok(r) {
  const res = await r;
  assert.ok(res.ok, 'HTTP ' + res.status);
  return res.json();
}
async function no(r, codes) {
  const res = await r;
  if (!codes.includes(res.status)) {
    const line = new Error().stack?.match(/at async main .*phase07\.mjs:(\d+)/)?.[1];
    console.error('Private fixture expectation', 'line', line ?? 'unknown', 'HTTP', res.status);
  }
  assert.ok(codes.includes(res.status), 'Unexpected HTTP ' + res.status);
  return res.status;
}
const login = (email, p = password) =>
  ok(api('/auth/v1/token?grant_type=password', { email, password: p }));
const edge = (who, action, data = {}) => api('/functions/v1/campus', { action, data }, who.access_token);
const directObject = (who, path) =>
  api('/storage/v1/object/authenticated/identity-files/' + path, null, who?.access_token);
const object = (who, path) => edge(who, 'readIdentityFile', { path });
const bytes = async (who, path) => Buffer.from((await ok(object(who, path))).content, 'base64');
const verify = (email, type, token) => api('/auth/v1/verify', { email, type, token });
const profile = (who, uid) =>
  ok(
    api(
      '/rest/v1/campus_records?collection=eq.profiles&id=eq.' + uid + '&select=data',
      null,
      who.access_token,
    ),
  );
const admin = await login('p03-admin@campconnect.invalid'),
  member = await login('p03-student@student.riphahsahiwal.edu.pk');
await seedSyntheticCatalog((q,args)=>sql.unsafe(q,args));
const numbers=await fixtureNumbers(sql,7000);
const form = (role) => ({
  name: 'Synthetic ' + role,
  category: role,
  ...cmsParts(numbers.shift()),
  ...(role === 'Student' ? studentSelection(6) : { ...studentSelection(),semesterId:null,historicalAcademic:true,department:'Computing',degree:'Software Engineering',graduationYear: '2024' }),
  acceptPolicies: true,
});
let stage = '';
function passed() {
  console.log('PASSED', stage);
}
async function signup(role, label) {
  const email = address(label, role === 'Student'),
    fields = form(role),
    since = Date.now();
  await ok(api('/auth/v1/signup', { email, password, data: { registration: fields } }));
  const token = await otpFor(cfg, email, since, new Set());
  return { session: await ok(verify(email, 'signup', token)), email, fields };
}
async function verifyGraduation({ session: student, email: studentEmail, fields }) {
  const owner = student.user.id;
  stage = 'Graduation review, dual mailbox verification, preserved claim and revoked prior session';
  const personal = address('graduated');
  await ok(edge(student, 'requestAccountReview', { kind: 'graduation', email: personal }));
  const r = (await ok(edge(admin, 'graduationQueue'))).requests.find((r) => r.uid === owner);
  assert.ok(r);
  await no(edge(member, 'reviewGraduation', { id: r.id, reference: 'Test', year: '2026' }), [403]);
  await ok(edge(admin, 'reviewGraduation', { id: r.id, reference: 'Synthetic case', year: '2026' }));
  const since = Date.now(),
    seen = new Set();
  await ok(api('/auth/v1/user', { email: personal }, student.access_token, 'PUT'));
  const oldCode = await otpFor(cfg, studentEmail, since, seen),
    newCode = await otpFor(cfg, personal, since, seen);
  await ok(verify(studentEmail, 'email_change', oldCode));
  assert.equal((await ok(edge(student, 'personalProfile'))).category, 'Student');
  await ok(verify(personal, 'email_change', newCode));
  const graduate = await login(personal);
  assert.equal(graduate.user.id, owner);
  const after = await ok(edge(graduate, 'personalProfile'));
  assert.equal(after.category, 'Alumni');
  assert.equal(after.cmsId, fields.cmsId);
  assert.equal(after.graduationYear, '2026');
  const privateStatus = await no(edge(student, 'personalProfile'), [401, 403]);
  console.log('OBSERVED old session personalProfile HTTP', privateStatus);
  const protectedStatus = await no(edge(student, 'getHomeOverview'), [401, 403]);
  console.log('OBSERVED old session getHomeOverview HTTP', protectedStatus);
  const claims = await sql`select cms from campus_private.cms_claims where uid=${owner} and released_at is null`;
  assert.deepEqual(claims.map(row => row.cms), [fields.cmsId]);
  assert.equal((await ok(edge(graduate, 'personalProfile'))).cmsId, fields.cmsId);
  console.log('PASSED new Alumni session reads its own profile and retains one original canonical claim');
  passed();
  return personal;
}
async function main() {
  if (process.argv.includes('--profiles-graduation')) {
    await verifyGraduation(await signup('Student', 'graduation'));
    return;
  }
  stage = 'F01/F02 mandatory academic fields and Alumni OTP isolation';
  const bad = form('Student');
  delete bad.departmentId;
  await no(
    api('/auth/v1/signup', { email: address('missing', true), password, data: { registration: bad } }),
    [400, 422, 500],
  );
  const { session: applicant, email: appEmail } = await signup('Alumni', 'applicant');
  const uid = applicant.user.id;
  await no(edge(applicant, 'personalProfile'), [403]);
  assert.deepEqual(await profile(applicant, member.user.id), []);
  await ok(edge(admin, 'assignReview', { uid, version: 2 }));
  await ok(
    edge(admin, 'reviewAlumni', {
      uid,
      version: 3,
      decision: 'information',
      reason: 'Confirm your degree',
      instructions: 'Use the full degree name on your record.',
      fields: ['degree'],
      requestFixture: true,
    }),
  );
  assert.equal((await ok(edge(applicant, 'reviewDetail', { uid }))).fixtureRequested, true);
  passed();

  stage = 'Private fixture validation, assigned access, replacement and resubmission';
  const fixtureArgs = { kind: 'evidence', revision: 4, content: syntheticEvidence };
  await no(edge(applicant, 'saveIdentityFile', { ...fixtureArgs, content: 'unapproved' }), [400]);
  await no(edge(applicant, 'resubmitAlumni', { version: 4, degree: 'Software Engineering' }), [409]);
  const first = (await ok(edge(applicant, 'saveIdentityFile', fixtureArgs))).path;
  const current = (await ok(edge(applicant, 'saveIdentityFile', { ...fixtureArgs, previous: first })))
    .path;
  assert.equal((await bytes(admin, current)).toString(), syntheticEvidence);
  await no(directObject(admin, current), [400, 403, 404]);
  assert.equal((await bytes(applicant, current)).toString(), syntheticEvidence);
  await no(object(member, current), [400, 403, 404]);
  await no(directObject(null, current), [400, 401, 403, 404]);
  await no(object(admin, first), [400, 403, 404]);
  const reviewerEmail = address('second-reviewer'),
    reviewerSince = Date.now();
  await ok(api('/auth/v1/signup', { email: reviewerEmail, password }));
  const reviewer = await ok(
    verify(reviewerEmail, 'signup', await otpFor(cfg, reviewerEmail, reviewerSince, new Set())),
  );
  await sql`select campus_private.operator_admin(${reviewer.user.id},'Active',0,'Local test reviewer')`;
  await no(object(reviewer, current), [400, 403, 404]);
  await no(edge(reviewer, 'reviewDetail', { uid }), [403]);
  await no(
    edge(applicant, 'resubmitAlumni', { version: 4, role: 'Alumni', degree: 'Software Engineering' }),
    [400],
  );
  await ok(edge(applicant, 'resubmitAlumni', { version: 4, degree: 'Software Engineering' }));
  await no(
    edge(admin, 'reviewAlumni', { uid, version: 4, decision: 'approve', reason: 'Synthetic review' }),
    [409],
  );
  await ok(
    edge(admin, 'reviewAlumni', { uid, version: 5, decision: 'approve', reason: 'PRIVATE-FIXTURE-REF' }),
  );
  await no(object(applicant, current), [400, 403, 404]);
  const approved = await login(appEmail),
    detail = await ok(edge(approved, 'reviewDetail', { uid }));
  assert.ok(detail.history.length >= 5);
  assert.ok(!JSON.stringify(detail).includes('PRIVATE-FIXTURE-REF'));
  assert.equal(
    (await sql`select count(*)::int n from campus_private.review_mail where uid=${uid}`)[0].n,
    2,
  );
  passed();

  stage = 'Role-specific profile, visibility through REST, stale edit and protected-field denial';
  const { session: student, email: studentEmail, fields } = await signup('Student', 'student');
  const owner = student.user.id;
  for (const [actor, extra] of [
    [student, {}],
    [approved, { jobTitle: 'Engineer', company: 'Synthetic studio', industry: 'Software' }],
  ]) {
    await ok(
      edge(actor, 'saveProfile', {
        name: 'Synthetic member',
        bio: 'Private biography',
        links: 'https://example.test/member',
        showBio: false,
        showLinks: false,
        skills: 'Dart',
        interests: 'Accessibility',
        revision: 0,
        ...extra,
      }),
    );
    const privateData = await ok(edge(actor, 'personalProfile'));
    assert.equal(privateData.bio, 'Private biography');
    assert.equal(privateData.revision, 1);
    const [row] = await profile(member, actor.user.id);
    for (const k of ['email', 'cmsId', 'reviewReason', 'reviewerId']) assert.equal(k in row.data, false);
    assert.equal(row.data.bio, '');
    assert.equal(row.data.links, '');
    await no(edge(actor, 'saveProfile', { revision: 0, showBio: true }), [409]);
    await no(edge(actor, 'saveProfile', { revision: 1, role: 'Admin' }), [400]);
    await no(edge(actor, 'saveProfile', { revision: 1, links: 'javascript:void(0)' }), [400]);
    await ok(edge(actor, 'saveProfile', { revision: 1, showBio: true }));
    assert.equal((await profile(member, actor.user.id))[0].data.bio, 'Private biography');
  }
  passed();
  stage = 'Avatar normalization, private ownership, replacement, removal and physical cleanup';
  const content = Buffer.alloc(128 * 128 * 4, 142).toString('base64');
  await no(edge(student, 'saveIdentityFile', { kind: 'avatar', content: 'invalid' }), [400]);
  const a = (await ok(edge(student, 'saveIdentityFile', { kind: 'avatar', content }))).path;
  const png = await bytes(member, a);
  await no(directObject(member, a), [400, 403, 404]);
  assert.deepEqual([...png.subarray(0, 8)], [137, 80, 78, 71, 13, 10, 26, 10]);
  await no(edge(member, 'saveIdentityFile', { kind: 'avatar', previous: a, remove: true }), [409]);
  const b = (await ok(edge(student, 'saveIdentityFile', { kind: 'avatar', previous: a, content }))).path;
  await no(object(member, a), [400, 403, 404]);
  await ok(edge(student, 'saveIdentityFile', { kind: 'avatar', previous: b, remove: true }));
  await no(object(member, b), [400, 403, 404]);
  let count;
  for (let i = 0; i < 20; i++) {
    count = (
      await sql`select count(*)::int n from storage.objects where bucket_id='identity-files' and name in (${a},${b})`
    )[0].n;
    if (!count) break;
    await delay(400);
  }
  assert.equal(count, 0);
  passed();

  stage = 'Idempotent deletion request retains UID and associated data';
  for (let i = 0; i < 2; i++)
    assert.equal(
      (await ok(edge(student, 'requestAccountReview', { kind: 'deletion' }))).state,
      'Pending',
    );
  assert.equal(
    (
      await sql`select count(*)::int n from campus_private.account_requests where uid=${owner} and kind='deletion'`
    )[0].n,
    1,
  );
  assert.equal((await ok(edge(student, 'personalProfile'))).cmsId, fields.cmsId);
  passed();

  const personal = await verifyGraduation({ session: student, email: studentEmail, fields });

  stage = 'A07 captures use a separate case awaiting requested corrections';
  const { session: pending, email: pendingEmail } = await signup('Alumni', 'screens');
  const subject = pending.user.id;
  await ok(edge(admin, 'assignReview', { uid: subject, version: 2 }));
  await ok(
    edge(admin, 'reviewAlumni', {
      uid: subject,
      version: 3,
      decision: 'information',
      reason: 'Confirm your degree program.',
      instructions: 'Enter the full degree name and attach the development fixture.',
      fields: ['degree'],
      requestFixture: true,
    }),
  );
  await ok(
    edge(pending, 'saveIdentityFile', { kind: 'evidence', revision: 4, content: syntheticEvidence }),
  );
  Object.assign(fixture, {
    info: pendingEmail,
    approved: appEmail,
    graduate: personal,
    caseId: subject,
  });
  await writeFile('phase07-render.json', JSON.stringify(fixture), { mode: 0o600 });
  passed();
}
try {
  await main();
} catch (e) {
  console.error(
    'FAILED',
    stage,
    e.name,
    e.message.match(/^(HTTP|Unexpected HTTP) \d+$/)?.[0] ?? 'assertion or service response',
  );
  process.exitCode = 1;
} finally {
  await sql.end();
}
