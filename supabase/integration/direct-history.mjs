// Only the guarded pre-cutover disposable workspace may receive these records.
import assert from 'node:assert/strict';
import postgres from 'postgres';
import {localTarget} from './local-target.mjs';
import {fixtureAccount} from './synthetic-account.mjs';
import {seedDirectHistory} from '../tests/direct-history-fixture.mjs';

const settings = await localTarget();
const sql = postgres(settings.DB_URL, {max: 1, prepare: false, onnotice() {}});
try {
  if (process.argv[2] === 'seed') {
    const [state] = await sql`select to_regclass('campus_private.direct_pairs') as pairs,
      (select count(*)::int from public.campus_records where collection='conversations') as existing`;
    assert.deepEqual({...state}, {pairs: null, existing: 0});
    await sql.begin(tx => seedDirectHistory({query: (text, args) => tx.unsafe(text, args)}, fixtureAccount));
    console.log('PASSED seeded representative pre-cutover PostgreSQL records');
  } else {
    assert.equal(process.argv[2], 'verify');
    const rows = await sql`select distinct id, granted, blocked from campus_private.direct_access order by id`;
    assert.deepEqual(rows.map(r => [r.id, r.granted, r.blocked]), [['original', true, true], ['unproven', false, false]]);
    const messages = await sql`select id, body, removed, extract(epoch from sent_at)::int stamp from campus_private.direct_messages order by seq`;
    assert.deepEqual(messages.map(r => [r.id,r.body,r.removed,r.stamp]), [['retained','Historical message',false,120],['deleted',null,true,120]]);
    const held = await sql`select id from campus_private.direct_lineage where disposition like 'held%' order by id`;
    assert.deepEqual(held.map(r=>r.id), ['duplicate','held','reverse']);
    const [state] = await sql`select (select count(*)::int from campus_private.direct_files) as files,
      (select count(*)::int from campus_private.direct_pair_holds) as held,
      (select count(*)::int from supabase_migrations.schema_migrations) as migrations`;
    assert.deepEqual({...state}, {files:0, held:1, migrations:31});
    console.log('PASSED 31 native migrations, retained identifiers and timestamps, closed unproven grants and held duplicate/file history');
  }
} finally {
  await sql.end();
}
