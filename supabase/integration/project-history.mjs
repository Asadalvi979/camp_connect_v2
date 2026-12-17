// Execute only through the owner-checked disposable stack rehearsal.
import assert from 'node:assert/strict';
import postgres from 'postgres';
import {localTarget} from './local-target.mjs';
import {fixtureAccount} from './synthetic-account.mjs';
import {historyOwner,historyMember,seedProjectHistory} from '../tests/project-history-fixture.mjs';

const config=await localTarget();
const sql=postgres(config.DB_URL,{max:1,prepare:false,onnotice(){}});
try {
  if(process.argv[2]==='seed'){
    assert.equal((await sql`select to_regclass('campus_private.projects') as project`)[0].project,null);
    assert.equal((await sql`select count(*)::int as n from public.campus_records where collection='projects'`)[0].n,0);
    await sql.begin(tx=>seedProjectHistory({query:(text,values)=>tx.unsafe(text,values)},fixtureAccount));
    console.log('PASSED seeded independent pre-cutover PostgreSQL history');
  }else{
    assert.equal(process.argv[2],'verify');
    const [project]=await sql`select id,owner_id,created_ms,status from campus_private.projects`;
    assert.equal(project.id,'valid');assert.equal(project.owner_id,historyOwner);assert.equal(Number(project.created_ms),100);assert.equal(project.status,'Team Full');
    const team=await sql`select member,application_id from campus_private.project_members order by member`;
    assert.deepEqual(team.map(r=>[r.member,r.application_id]),[[historyOwner,null],[historyMember,'evidence']]);
    const held=await sql`select id from campus_private.project_lineage where disposition='held for review' order by id`;
    assert.deepEqual(held.map(r=>r.id),['duplicate-roster','legacy-file','oversold','unknown-owner','unproven']);
    assert.deepEqual((await sql`select id from campus_private.project_messages`).map(r=>r.id),['comment']);
    assert.equal((await sql`select count(*)::int as n from campus_private.project_attachments`)[0].n,0);
    console.log('PASSED historical IDs, corroborated seats, held rosters and private file lineage');
  }
}finally{await sql.end();}
