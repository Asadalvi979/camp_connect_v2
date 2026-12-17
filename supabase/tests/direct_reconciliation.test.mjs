import test from 'node:test';
import {assert,sql} from './database.mjs?directHistory';
test('FR-059,060,062,117 historical permission, server time and quarantine',async()=>{
  const rows=async query=>(await sql.query(query)).rows;
  assert.deepEqual(await rows("select id,granted,blocked from campus_private.direct_access group by 1,2,3 order by id"),
    [{id:'original',granted:true,blocked:true},{id:'unproven',granted:false,blocked:false}]);
  assert.deepEqual(await rows("select id,body,removed,extract(epoch from sent_at)::int seconds from campus_private.direct_messages order by seq"),
    [{id:'retained',body:'Historical message',removed:false,seconds:120},{id:'deleted',body:null,removed:true,seconds:120}]);
  assert.equal((await rows('select * from campus_private.direct_pair_holds')).length,1);
  assert.deepEqual((await rows("select id from campus_private.direct_lineage where disposition like 'held%' order by id")).map(r=>r.id),['duplicate','held','reverse']);
});
