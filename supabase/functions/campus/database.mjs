// Business actions use this repository on the server. Each mutation commits all
// its record, inbox and audit writes in a single serializable Postgres transaction.
import { AsyncLocalStorage } from 'node:async_hooks';
import { randomUUID } from 'node:crypto';

export class CampusError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

export class Timestamp {
  constructor(milliseconds) {
    this.value = milliseconds;
  }
  static now() {
    return new Timestamp(Date.now());
  }
  static fromMillis(value) {
    return new Timestamp(value);
  }
  static fromDate(value) {
    return new Timestamp(value.getTime());
  }
  toDate() {
    return new Date(this.value);
  }
  toMillis() {
    return this.value;
  }
  toJSON() {
    return this.value;
  }
}

const dateFields = new Set(['timestamp', 'applicationDeadline', 'startsAt']);
function snapshot(ref, data) {
  if (data) {
    for (const [key, value] of Object.entries(data)) {
      if (typeof value === 'number' && (key.endsWith('At') || dateFields.has(key))) {
        data[key] = Timestamp.fromMillis(value);
      }
    }
  }
  return { ref, id: ref.id, exists: data != null, data: () => data };
}

class RecordRef {
  constructor(group, id) {
    if (!id || id.includes('/')) throw new CampusError('invalid-argument', 'Invalid record ID.');
    this.group = group;
    this.id = id;
  }
  get path() {
    return this.group + '/' + this.id;
  }
  collection(name) {
    return db.collection(this.path + '/' + name);
  }
  async get(connection = current()) {
    const rows = await connection.query(
      'select data from campus_private.authorized_records where collection=$1 and id=$2',
      [this.group, this.id],
    );
    return snapshot(this, rows[0]?.data);
  }
  set(data, options) {
    return write(current(), options?.merge ? 'merge' : 'set', this, data);
  }
  update(data) {
    return write(current(), 'update', this, data);
  }
  create(data) {
    return write(current(), 'create', this, data);
  }
}

class RecordQuery {
  constructor(group, options = {}) {
    this.group = group;
    this.options = options;
  }
  with(changes) {
    return new RecordQuery(this.group, { ...this.options, ...changes });
  }
  doc(id = randomUUID()) {
    return new RecordRef(this.group, id);
  }
  where(key, operator, value) {
    return this.with({ filters: [...(this.options.filters || []), { key, operator, value }] });
  }
  orderBy(key, direction = 'asc') {
    return this.with({ key, direction });
  }
  startAfter(id) {
    return this.with({ cursor: id });
  }
  limit(limit) {
    return this.with({ limit });
  }
  count() {
    return this.with({ aggregate: true });
  }
  async get(connection = current()) {
    const params = [this.group];
    const parameter = (value) => {
      params.push(value);
      return '$' + params.length;
    };
    const field = (key) => {
      if (key === '__name__') return 'id';
      if (!/^[a-zA-Z][a-zA-Z0-9]*$/.test(key)) throw new Error('Unknown query field');
      return "(data->'" + key + "')";
    };
    const clauses = ['collection=$1'];
    for (const { key, operator, value } of this.options.filters || []) {
      const column = field(key);
      if (operator === 'in') {
        clauses.push(
          column + ' in (' + value.map((v) => parameter(JSON.stringify(v)) + '::text::jsonb').join(',') + ')',
        );
      } else if (operator === 'array-contains') {
        clauses.push(column + ' @> ' + parameter(JSON.stringify([value])) + '::text::jsonb');
      } else {
        const op = { '==': '=', '>=': '>=', '<=': '<=' }[operator];
        if (!op) throw new Error('Unsupported query operator');
        clauses.push(column + ' ' + op + ' ' + parameter(JSON.stringify(value)) + '::text::jsonb');
      }
    }
    if (this.options.cursor) clauses.push('id > ' + parameter(this.options.cursor));
    let sql = ' from campus_private.authorized_records where ' + clauses.join(' and ');
    if (this.options.aggregate) {
      const [row] = await connection.query('select count(*)::int as count' + sql, params);
      return { data: () => row };
    }
    const key = this.options.key || '__name__';
    sql += ' order by ' + field(key) +
      (this.options.direction === 'desc' ? ' desc nulls last' : ' asc nulls last');
    if (key !== '__name__') sql += ', id';
    if (this.options.limit != null) sql += ' limit ' + parameter(this.options.limit);
    const rows = await connection.query('select id,data' + sql, params);
    const docs = rows.map((row) => snapshot(this.doc(row.id), row.data));
    return { docs, size: docs.length, empty: docs.length === 0 };
  }
}

async function write(connection, mode, ref, data) {
  const args = [ref.group, ref.id];
  if (mode === 'delete') {
    return connection.query('delete from public.campus_records where collection=$1 and id=$2', args);
  }
  args.push(JSON.stringify(data));
  if (mode === 'update') {
    const rows = await connection.query(
      'update public.campus_records set data=data || $3::text::jsonb where collection=$1 and id=$2 returning id',
      args,
    );
    if (!rows.length) throw new CampusError('not-found', 'Record unavailable.');
    return;
  }
  let sql = 'insert into public.campus_records(collection,id,data) values($1,$2,$3::text::jsonb)';
  if (mode === 'set') sql += ' on conflict(collection,id) do update set data=excluded.data';
  if (mode === 'merge') {
    sql += ' on conflict(collection,id) do update set data=campus_records.data || excluded.data';
  }
  await connection.query(sql, args);
}

let driver;
const scope = new AsyncLocalStorage();
const current = () => scope.getStore() || driver;

const adminActions = new Set(['graduationQueue','reviewGraduation','assignReview','releaseCms','setMemberStatus','reviewAlumni','saveAnnouncement',
  'moderatePost','moderateResource','moderateProject','moderateMessage','createCommunity','updateCommunity','communityStatus','decideMembership','communityInviteCandidates','reviewSuggestion']);
export async function dispatch(actions, name, auth, data) {
  for (let attempt=1;;attempt++) {
    try {
      return await driver.transaction(connection => scope.run(connection, async () => {
        const [a] = await connection.query('select role,status,epoch,campus_private.session_current(uid,$2) as fresh from campus_private.accounts where uid=$1 for share',[auth.uid,auth.sessionId||'']);
        if(a?.status==='Active' && !a.fresh) throw new CampusError('unauthenticated','Sign in again to renew account access.');
        const admin = a?.role === 'Admin' && a.status === 'Active';
        const member = ['Student','Alumni'].includes(a?.role) && a.status === 'Active';
        const caseAccess = ['reviewDetail','saveIdentityFile','readIdentityFile'].includes(name) && a && (member || admin || (a.role==='Alumni' && ['Pending Admin Review','Rejected','Needs Information'].includes(a.status)));
        if (!(name==='communityGovernance' && admin) && !caseAccess && name !== 'registerAccount' && name !== 'resubmitAlumni' && name !== 'markNotificationsRead' && !(adminActions.has(name) ? admin : member)) {
          throw new CampusError('permission-denied','Current account access does not allow this action.');
        }
        return actions.get(name)({auth:{...auth,epoch:Number(a?.epoch),token:{admin}},data});
      }));
    } catch (error) {
      if (!( ['40001','40P01'].includes(error.code) || (['submitDraft','requestMentorship'].includes(name) && error.code === '23505')) || attempt >= 5) throw error;
      await new Promise(resolve => setTimeout(resolve, attempt * 20));
    }
  }
}
export function configureDatabase(connection) {
  driver = connection;
}
export const db = {
  collection: (group) => new RecordQuery(group),
  doc(path) {
    const parts = path.split('/');
    if (parts.length % 2 || parts.some((p) => !p)) {
      throw new CampusError('invalid-argument', 'Invalid record path.');
    }
    return new RecordRef(parts.slice(0, -1).join('/'), parts.at(-1));
  },
  getAll(...refs) {
    return Promise.all(refs.map((ref) => ref.get()));
  },
  async unusedPostPhotos() {
    const rows = await driver.query(`
      select o.name from storage.objects o
      left join public.campus_records p
        on p.collection = 'communities/' || split_part(o.name,'/',1) || '/posts'
        and p.id = split_part(o.name,'/',2)
      where o.bucket_id = 'community-post-photos' and (
        p.data->>'status' = 'Removed' or
        (o.created_at < now() - interval '48 hours'
         and not coalesce((p.data->'photoPaths') ? o.name, false)))
      order by o.created_at limit 25`);
    return rows.map(row => row.name);
  },
  accountQuery(sql,values=[]) { return current().query(sql,values); },
  async identityCommand(name, values) {
    const signatures = { register_identity: '$1::uuid,$2::text::jsonb', change_identity:'$1::uuid,$2::uuid,$3,$4::bigint,$5::text::jsonb' };
    if (!Object.hasOwn(signatures,name)) throw new Error('Unknown identity command');
    try {
      const [row] = await current().query('select campus_private.'+name+'('+signatures[name]+') as result', values);
      return row.result;
    } catch (error) {
      const reasons = {'22023':['invalid-argument','Check the required identity fields and consent.'],
        '22P02':['invalid-argument','Invalid identity input.'], '23505':['already-exists',name === 'register_identity'
          ? 'Registration could not continue. Check your registration details or contact campus support.' : 'CMS identifier already reserved.'],
        '42501':['permission-denied','Identity operation denied.'], '55000':['failed-precondition','Identity state does not permit this action.'],
        '40003':['aborted','The account changed. Refresh and try again.']};
      if (reasons[error.code]) throw new CampusError(...reasons[error.code]);
      throw error;
    }
  },
  async runTransaction(action) {
    for (let attempt = 1;; attempt++) {
      try {
        const enclosing = scope.getStore();
        const run = enclosing ? fn => fn(enclosing) : fn => driver.transaction(fn);
        return await run(async (connection) => {
          const writes = [];
          const tx = {
            async hasPostPhotos(uid, paths) {
              const rows = await connection.query(
                `select name from storage.objects where bucket_id='community-post-photos' and owner_id=$1
                  and name in (select jsonb_array_elements_text($2::text::jsonb))
                  and created_at >= now() - interval '24 hours'
                  and (metadata->>'size')::bigint between 1 and 5242880
                  and metadata->>'mimetype' = case split_part(name,'.',2)
                    when 'jpg' then 'image/jpeg' when 'png' then 'image/png' when 'webp' then 'image/webp' end
                  for share`,
                [uid, JSON.stringify(paths)],
              );
              return rows.length === paths.length;
            },
            get: (ref) => ref.get(connection),
            getAll: (...refs) => Promise.all(refs.map((ref) => ref.get(connection))),
            create: (ref, data) => writes.push(['create', ref, data]),
            set: (ref, data, options) => writes.push([options?.merge ? 'merge' : 'set', ref, data]),
            update: (ref, data) => writes.push(['update', ref, data]),
            delete: (ref) => writes.push(['delete', ref]),
          };
          // Relational reads made by the action must share this transaction,
          // including when a local caller enters without an outer dispatch.
          const result = await scope.run(connection, action, tx);
          for (const [mode, ref, data] of writes) await write(connection, mode, ref, data);
          return result;
        });
      } catch (error) {
        if (scope.getStore() || attempt >= 5 || !['40001', '40P01', '23505'].includes(error.code)) throw error;
        await new Promise((resolve) => setTimeout(resolve, attempt * 15 + Math.random() * 20));
      }
    }
  },
};
