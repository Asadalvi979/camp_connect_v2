import test from 'node:test';
import {assert,sql} from './database.mjs?projectHistory';
import {historyOwner,historyMember} from './project-history-fixture.mjs';
test('historical project import preserves identities, acceptance and held originals',async()=>{
 const {rows}=await sql.query('select * from campus_private.projects');
 assert.equal(rows.length,1);assert.equal(rows[0].id,'valid');assert.equal(rows[0].owner_id,historyOwner);assert.equal(Number(rows[0].created_ms),100);
 assert.equal(rows[0].status,'Team Full');assert.equal(rows[0].difficulty,null);
 const team=(await sql.query('select member,application_id from campus_private.project_members order by member')).rows;
 assert.deepEqual(team,[{member:historyOwner,application_id:null},{member:historyMember,application_id:'evidence'}]);
 const held=(await sql.query("select id from campus_private.project_lineage where disposition='held for review' order by id")).rows.map(r=>r.id);
 assert.deepEqual(held,['duplicate-roster','legacy-file','oversold','unknown-owner','unproven']);
 assert.deepEqual((await sql.query('select id from campus_private.project_messages')).rows,[{id:'comment'}]);
 assert.equal((await sql.query("select original->>'fileUrl' as value from campus_private.project_lineage where id='legacy-file'")).rows[0].value,'legacy-private-locator');
});
