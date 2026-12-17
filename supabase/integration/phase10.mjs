// Guarded synthetic actors and only the persisted, owned loopback database.
import assert from 'node:assert/strict';
import { createHash, randomUUID } from 'node:crypto';
import { readFile, writeFile } from 'node:fs/promises';
import postgres from 'postgres';
import { localTarget, fixturePassword } from './local-target.mjs';
import { catalogIds } from './synthetic-catalog.mjs';
const cfg = await localTarget(),
  password = await fixturePassword();
const db = postgres(cfg.DB_URL, {
  max: 1,
  onnotice() {},
  connect_timeout: 12
});
const tag = randomUUID().slice(0, 8);
let stage = 'startup';
const pass = name => console.log('PASSED', name);
async function request(path, token, body, bytes = false) {
  return fetch(new URL(path, cfg.API_URL), {
    method: body === undefined ? 'GET' : 'POST',
    redirect: 'error',
    signal: AbortSignal.timeout(30000),
    headers: {
      apikey: cfg.PUBLISHABLE_KEY,
      ...(token ? {
        authorization: 'Bearer ' + token
      } : {}),
      'content-type': bytes ? 'image/png' : 'application/json'
    },
    body: body === undefined ? undefined : bytes ? body : JSON.stringify(body)
  });
}
async function json(p) {
  const res = await p;
  if (!res.ok) {
    const e = await res.json().catch(() => ({}));
    console.error('Service status', res.status, 'code', /^[a-zA-Z0-9_-]{1,24}$/.test(e.code) ? e.code : 'unclassified', 'request', /^[a-f0-9-]{36}$/i.test(e.requestId) ? e.requestId : 'unavailable');
    throw Error('service');
  }
  return res.json();
}
async function actor(email) {
  const s = await json(request('/auth/v1/token?grant_type=password', null, {
    email,
    password
  }));
  const [r] = await db`select epoch from campus_private.accounts where uid=${s.user.id}`;
  return {
    id: s.user.id,
    epoch: Number(r.epoch),
    token: s.access_token
  };
}
const rpc = (method, a, body) => request('/rest/v1/rpc/' + method, a?.token, body);
const feed = (a, body = {}) => json(rpc('campus_home_feed', a, {
  page_size: 50,
  ...body
}));
const search = (a, section, term = '', args = {}) => json(rpc('campus_search', a, {
  section,
  term,
  page_size: 50,
  ...args
}));
const action = (a, name, data) => json(request('/functions/v1/campus', a.token, {
  action: name,
  data
}));
const cursor = r => ({
  after_ms: r.stamp,
  after_kind: r.kind,
  after_group: r.group,
  after_id: r.id
});
const includes = (list, id) => list.some(r => r.id === id);
const sha = x => createHash('sha256').update(x).digest('hex');
try {
  const owner = await actor('p03-student@student.riphahsahiwal.edu.pk'),
    peer = await actor('p03-alumni@campconnect.invalid'),
    outsider = await actor('p03-outsider@student.riphahsahiwal.edu.pk'),
    pending = await actor('p03-pending@campconnect.invalid'),
    admin = await actor('p03-admin@campconnect.invalid');
  const label = 'Courtyard field journal ' + tag;
  const group = async (privacy, audience = 'Campus') => (await action(admin, 'createCommunity', {
    operationId: randomUUID(),
    name: label + ' ' + privacy + ' ' + audience,
    audience,
    privacy,
    ...(audience === 'Department' ? {
      departmentId: catalogIds.department
    } : {}),
    categoryId: '08000000-0000-4000-8000-000000000052',
    description: 'Synthetic student photography and field notes.',
    rules: 'Share your own work.'
  })).id;
  const priv = await group('Private'),
    open = await group('General'),
    dept = await group('Private', 'Department');
  const join = (a, id, value = true) => action(a, 'setCommunityMembership', {
    communityId: id,
    join: value
  });
  async function decide(a, id, decision) {
    const members = (await action(admin, 'communityGovernance', {})).memberships;
    const m = members.find(r => r.communityId === id && r.memberId === a.id);
    assert.ok(m);
    await action(admin, 'decideMembership', {
      communityId: id,
      memberId: a.id,
      revision: m.revision,
      decision,
      reason: 'Synthetic field journal review.'
    });
  }
  for (const a of [owner, peer]) {
    await join(a, priv);
    await decide(a, priv, 'approve');
  }
  await join(owner, open);
  await join(owner, dept);
  await decide(owner, dept, 'approve');
  async function publish(id, title, images = []) {
    const operation = randomUUID(),
      entity = sha(owner.id + ':' + operation),
      paths = [];
    for (const file of images) {
      const bytes = await readFile(new URL('fixtures/' + file + '.png', import.meta.url));
      const path = [id, entity, owner.id, sha(bytes) + '.png'].join('/');
      assert.ok((await request('/storage/v1/object/community-post-photos/' + path, owner.token, bytes, true)).ok);
      paths.push(path);
    }
    const envelope = {
      kind: 'post',
      operation,
      owner: owner.id,
      epoch: owner.epoch,
      payload: {
        communityId: id,
        title,
        content: 'A study of light and space on campus.',
        ...(paths.length ? {
          photoPaths: paths
        } : {})
      }
    };
    await writeFile('phase10-' + operation + '.json', JSON.stringify(envelope), {
      flag: 'wx',
      mode: 0o600
    });
    assert.deepEqual(await action(owner, 'resolveDraft', envelope), {
      confirmed: false
    });
    stage = 'submitDraft ' + operation.slice(0, 8);
    try {
      await action(owner, 'submitDraft', envelope);
    } catch (e) {
      const result = await action(owner, 'resolveDraft', envelope);
      console.error('Uncertain receipt', operation.slice(0, 8), result.confirmed);
      throw e;
    }
    assert.deepEqual(await action(owner, 'resolveDraft', envelope), {
      confirmed: true,
      id: entity
    });
    return entity;
  }
  const campus = await publish('general-campus-system', 'Afternoon on campus'),
    opened = await publish(open, 'Open studio hours'),
    department = await publish(dept, 'Department exhibition'),
    privateTitle = 'Members field notes ' + tag,
    privatePost = await publish(priv, privateTitle);
  stage = 'feed success controls';
  const first = await feed(owner);
  for (const id of [campus, opened, department, privatePost]) assert.ok(includes(first, id));
  assert.ok(includes(await feed(peer), privatePost));
  pass('default, joined open, approved private and verified department inclusion');
  assert.ok(!includes(await feed(outsider), privatePost));
  assert.ok(!includes(await feed(outsider), opened));
  assert.ok(!includes(await feed(peer), department));
  pass('unjoined communities and mismatched department absent');
  assert.ok(!includes(await feed(owner, {
    feed_filter: 'joined'
  }), campus));
  assert.ok(includes(await feed(owner, {
    feed_filter: 'joined'
  }), opened));
  for (const a of [pending, admin, null]) for (const [method, args] of [['campus_home_feed', {}], ['campus_search', {
    section: 'People'
  }]]) assert.ok([401, 403].includes((await rpc(method, a, args)).status));
  pass('direct RPC denies pending, admin and unauthenticated actors');
  assert.equal((await rpc('campus_home_feed', owner, {
    after_ms: 100
  })).status, 400);
  assert.equal((await rpc('campus_search', owner, {
    section: 'People',
    page_size: 1000
  })).status, 400);
  pass('invalid cursors and unbounded pages rejected');
  stage = 'search privacy';
  assert.ok(includes(await search(outsider, 'Communities', label), priv));
  assert.ok(!includes(await search(outsider, 'Joined', label), priv));
  for (const section of ['People', 'Communities', 'Resources', 'Projects']) assert.deepEqual(await search(outsider, section, privateTitle), []);
  const [details] = await db`select data from public.campus_records where collection='accounts' and id=${owner.id}`;
  const profiles = await search(peer, 'People', details.data.name);
  assert.ok(includes(profiles, owner.id));
  assert.ok(includes(await search(peer, 'People', details.data.name, {
    department: catalogIds.department,
    program: catalogIds.program,
    member_role: 'Student'
  }), owner.id));
  for (const secret of [details.data.email, details.data.cmsId].filter(Boolean)) assert.deepEqual(await search(peer, 'People', secret), []);
  for (const r of profiles) assert.ok(!['bio', 'links', 'email', 'cmsId', 'reviewer', 'status', 'contact'].some(k => Object.hasOwn(r, k)));
  pass('member directory filters and public fields, confidential snippets and private post search isolation');
  const groups = await search(owner, 'Communities', label, {
    page_size: 1
  });
  assert.equal(groups.length, 1);
  const second = await search(owner, 'Communities', label, {
    page_size: 1,
    after_id: groups[0].id
  });
  assert.equal(second.length, 1);
  assert.ok(second[0].id > groups[0].id);
  assert.deepEqual(await search(owner, 'Communities', label, {
    page_size: 1,
    after_id: groups[0].id
  }), second);
  assert.ok(!includes(await search(peer, 'People', details.data.name, {
    member_role: 'Alumni'
  }), owner.id));
  pass('search pages repeat deterministically and role filters exclude other roles');
  stage = 'published resource and project discovery';
  const resourceTitle = 'Field journal photography notes';
  const projectTitle = 'Campus photo archive';
  // FR-040 retires URL-based publication. Keep the historical metadata search control.
  const resource={id:'phase10-photography-notes'};
  await db`insert into public.campus_records(collection,id,data) values ('resources',${resource.id},${db.json({
    title:resourceTitle,description:'A synthetic guide to documenting campus events.',subject:'Photography',
    course:'PHOTO',semester:4,type:'Notes',status:'Published',authorId:owner.id,fileAvailable:false
  })}) on conflict(collection,id) do update set data=excluded.data`;
  // Receipt identity includes the account epoch. A new test epoch needs its own
  // fixture, while repeated discovery within an epoch must resolve the same ID.
  const fixtureHash = createHash('sha256').update('phase10-discovery-f04:'+owner.id+':'+owner.epoch).digest('hex');
  const projectOperation = [fixtureHash.slice(0,8),fixtureHash.slice(8,12),'4'+fixtureHash.slice(13,16),
    '8'+fixtureHash.slice(17,20),fixtureHash.slice(20,32)].join('-');
  const project = {
    owner: owner.id, epoch: owner.epoch, kind: 'project', operation: projectOperation,
    payload: {title: projectTitle, description: 'Document the campus exhibition for the student archive.',
      outcome: 'A curated photo archive of the campus exhibition.', categoryId:'08000000-0000-4000-8000-000000000051',
      skills: 'Photography and editing', roles: 'Student photographer', capacity: 4, difficulty: 'Beginner'}
  };
  const prior = await action(owner, 'resolveDraft', project);
  if (!prior.confirmed) await action(owner, 'submitDraft', project);
  assert.deepEqual(await action(owner, 'resolveDraft', project), {confirmed:true, id:project.operation});
  for (const [section, term, id] of [['Resources', resourceTitle, resource.id], ['Projects', projectTitle, project.operation]]) {
    const row=(await search(peer, section, term)).find(item=>item.id===id);
    assert.ok(row);assert.equal(row.name,term);
    assert.ok(!['url','memberNames','members','authorId','ownerId'].some(field=>Object.hasOwn(row,field)));
  }
  pass('published resource and project are discoverable through safe member search projections');
  const context = await action(owner, 'getHomeOverview', {
    contextOnly: true
  });
  assert.deepEqual(context.activity, []);
  assert.ok(Array.isArray(context.actions) && Array.isArray(context.projects));
  pass('production overview reuses role-aware work and excludes the duplicate timeline');
  stage = 'ordering';
  const before = await feed(owner, {
    page_size: 2
  });
  assert.equal(before.length, 2);
  const saved = cursor(before.at(-1));
  const next = await feed(owner, {
    ...saved,
    page_size: 2
  });
  assert.deepEqual(await feed(owner, {
    ...saved,
    page_size: 2
  }), next);
  const newer = await publish(priv, 'Newer observation');
  assert.deepEqual(await feed(owner, {
    ...saved,
    page_size: 2
  }), next);
  assert.ok(!next.some(r => includes(before, r.id)));
  pass('stable repeated cursor and concurrent newer publication');
  await action(peer, 'reportPost', {
    communityId: priv,
    postId: newer,
    reason: 'Synthetic moderation check'
  });
  assert.ok(includes(await feed(peer), newer));
  await action(peer, 'setPostReaction', {
    communityId: priv,
    postId: newer,
    helpful: true
  });
  await action(peer, 'addComment', {
    communityId: priv,
    postId: newer,
    operationId: randomUUID(),
    content: 'Thanks for sharing the field notes.'
  });
  const reacted = (await feed(peer)).find(r => r.id === newer);
  assert.ok(reacted.helpful);
  assert.equal(reacted.commentCount, 1);
  pass('report retains publication and author-scoped reactions and counts reconcile');
  await join(peer, priv, false);
  assert.ok(!includes(await feed(peer), newer));
  assert.ok(!(await feed(peer, saved)).some(r => r.group === priv));
  await join(peer, priv);
  await decide(peer, priv, 'approve');
  assert.ok(includes(await feed(peer), newer));
  await decide(peer, priv, 'remove');
  assert.ok(!(await feed(peer)).some(r => r.group === priv));
  pass('leave, fresh approval and removal fenced across current and older feed pages');
  const albumTitle = 'Courtyard in two frames · ' + tag,
    singleTitle = 'Light on the library steps · ' + tag,
    textTitle = 'Field journal reading room · ' + tag,
    noticeTitle = 'Campus field journal exhibition · ' + tag;
  const textPost = await publish(priv, textTitle);
  const album = await publish(priv, albumTitle, ['morning', 'evening']);
  const single = await publish(priv, singleTitle, ['morning']);
  const media = (await feed(owner)).find(r => r.id === album).photoPaths;
  assert.equal(media.length, 2);
  for (const path of media) {
    assert.ok((await request('/storage/v1/object/community-post-photos/' + path, owner.token)).ok);
    assert.ok(!(await request('/storage/v1/object/community-post-photos/' + path, outsider.token)).ok);
  }
  pass('ordered private carousel and current Storage membership controls');
  stage = 'fixture timeline';
  // Deterministic ties in synthetic records only. Relational creation time is
  // immutable under the production write path, so seed the test index explicitly.
  await db`update campus_private.community_posts set created_ms=123456789 where community_id=${priv} and id in (${privatePost},${newer})`;
  const tied = await feed(owner, {
    after_ms: 123456790,
    after_kind: 'post',
    after_group: 'z',
    after_id: 'z'
  });
  assert.deepEqual(tied.filter(r => r.stamp === 123456789 && r.group === priv).map(r => r.id), [newer, privatePost].sort().reverse());
  pass('timestamp ties use stable community and post identifiers');
  stage = 'transaction-scoped access transitions';
  // These transitions deliberately roll back. They use a fixture identity already
  // proven to read the department post. No other test's reviewed assignment changes.
  const claims = JSON.parse(Buffer.from(owner.token.split('.')[1], 'base64url'));
  const rollback = Symbol('finished');
  async function withTransition(change, verify) {
    try {
      await db.begin(async tx => {
        await change(tx);
        await tx`select set_config('request.jwt.claims',${JSON.stringify({
          sub: owner.id,
          role: 'authenticated',
          session_id: claims.session_id
        })},true)`;
        await tx`set local role authenticated`;
        await verify(tx);
        throw rollback;
      });
    } catch (e) {
      if (e !== rollback) throw e;
    }
  }
  const absent = async tx => {
    const rows = await tx`select result from public.campus_home_feed('all',50) result`;
    assert.ok(!rows.some(r => r.result.group === dept));
    assert.ok(rows.some(r => r.result.id === single));
  };
  await withTransition(tx => tx`update campus_private.academic_assignments set verified_by=null where uid=${owner.id}`, absent);
  await withTransition(tx => tx`update campus_private.academic_assignments set department_id=${catalogIds.otherDepartment},
   program_id=${catalogIds.otherProgram},semester_id='08000000-0000-4000-8000-000000000040' where uid=${owner.id}`, absent);
  pass('unverified and changed academic assignments remove department feed while campus control stays visible');
  const suspended = async tx => {
    await tx`update campus_private.accounts set status='Suspended',epoch=epoch+1,version=version+1 where uid=${owner.id}`;
  };
  for (const query of ["select * from public.campus_home_feed()", "select * from public.campus_search('People')"]) {
    let denied = false;
    try {
      await withTransition(suspended, tx => tx.unsafe(query));
    } catch (e) {
      denied = e.code === '42501';
    }
    assert.ok(denied);
  }
  pass('suspended synthetic actor gets explicit authorization error on feed and directory');
  stage = 'archive and author deletion';
  await action(admin, 'communityStatus', {
    communityId: open,
    revision: 1,
    status: 'Archived',
    reason: 'Synthetic exhibition ended.'
  });
  assert.ok(!includes(await feed(owner), opened));
  const [toDelete] = await db`select data from public.campus_records where collection=${'communities/' + priv + '/posts'} and id=${newer}`;
  await action(owner, 'editPost', {
    communityId: priv,
    postId: newer,
    remove: true,
    content: '',
    expectedUpdate: toDelete.data.updatedAt
  });
  assert.ok(!includes(await feed(owner), newer));
  assert.ok(!includes(await feed(owner, saved), newer));
  pass('community archive and author deletion removed from current and cursor reads');
  stage = 'notice audience';
  const notice = await action(admin, 'saveAnnouncement', {
    id: randomUUID(),
    operationId: randomUUID(),
    version: 0,
    status: 'Published',
    audience: ['Student'],
    title: noticeTitle,
    body: 'Student work is on display in the library.',
    type: 'Event'
  });
  const notices = await feed(owner, {
    feed_filter: 'notices'
  });
  assert.ok(notices.some(r => r.title === noticeTitle));
  assert.ok((await feed(peer, {
    feed_filter: 'notices'
  })).every(r => r.title !== noticeTitle));
  pass('role-addressed published notices follow Home permissions');
  const started = performance.now();
  await feed(owner);
  console.log('Local authenticated feed HTTP ms', Math.round(performance.now() - started));
  // Populate a known older page on this synthetic group for the production UI.
  await db`insert into public.campus_records(collection,id,data)
 select ${'communities/' + priv + '/posts'},'p10-field-'||i,
   jsonb_build_object('authorId',${owner.id}::text,'authorName','Campus field studio','title','Archive study '||i,
   'content','Notes from the campus field journal.','createdAt',1000000+i,'updatedAt',1000000+i,'status','Published')
 from generate_series(1,22) i on conflict do nothing`;
  const [plan] = await db`explain (analyze,format json) select p.id from campus_private.community_posts p where state='Published'
  and campus_private.community_access(${owner.id}::uuid,p.community_id,true) order by created_ms desc,community_id desc,id desc limit 21`;
  console.log('Feed eligibility and ordering plan', plan['QUERY PLAN'][0].Plan['Node Type'], 'execution ms', plan['QUERY PLAN'][0]['Execution Time']);
  const [searchPlan] = await db`explain (analyze,format json) select id from public.campus_records where collection='profiles' and strpos(lower(data->>'name'),'test')>0 order by id limit 21`;
  console.log('Directory candidate plan', searchPlan['QUERY PLAN'][0].Plan['Node Type'], 'execution ms', searchPlan['QUERY PLAN'][0]['Execution Time']);
  await db.begin(async tx => {
    await tx`select set_config('request.jwt.claims',${JSON.stringify({
      sub: owner.id,
      role: 'authenticated',
      session_id: claims.session_id
    })},true)`;
    await tx`set local role authenticated`;
    for (const [name, run] of [['feed', () => tx`explain (analyze,buffers,format json) select * from public.campus_home_feed('all',21)`], ['people', () => tx`explain (analyze,buffers,format json) select * from public.campus_search('People','test',null,21)`]]) {
      const [row] = await run(),
        plan = row['QUERY PLAN'][0];
      console.log('Authenticated RPC plan', name, plan.Plan['Node Type'], 'rows', plan.Plan['Actual Rows'], 'shared hits', plan.Plan['Shared Hit Blocks'], 'ms', plan['Execution Time']);
    }
  });
  await writeFile('phase10-render.json', JSON.stringify({
    priv,
    open,
    label,
    album,
    single,
    textPost,
    textTitle,
    albumTitle,
    singleTitle,
    noticeTitle,
    owner: owner.id,
    peer: peer.id
  }), {
    mode: 0o600
  });
} catch (e) {
  console.error('FAILED', stage, e.name, typeof e.code === 'string' && /^[A-Za-z0-9_]{1,24}$/.test(e.code) ? e.code : '', String(e.stack).match(/phase10.mjs:\d+/)?.[0] ?? '');
  process.exitCode = 1;
} finally {
  await db.end();
}
