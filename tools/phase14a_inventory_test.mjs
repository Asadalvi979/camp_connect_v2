import test from 'node:test';
import assert from 'node:assert/strict';
import {parseTap} from '../supabase/tests/inventory.mjs';
test('independent TAP streams count nested leaves, directives and failures once',()=>{
  const first=parseTap('    ok 1 - nested\n    ok 2 - deferred # TODO design\n    1..2\nok 1 - suite\n1..1\n# tests 3\n# fail 0\n');
  const next=parseTap('not ok 1 - cancelled\n  ---\n  failureType: cancelledByParent\n  ...\nok 2 - optional # SKIP\n1..2\n# tests 2\n# fail 0\n');
  assert.ok(first.complete && next.complete);
  assert.deepEqual([...first.events,...next.events].filter(e=>!e.container).map(e=>e.status),['passed','todo','cancelled','skipped']);
});
test('interrupted output and missing process output cannot certify a suite',()=>{
  assert.equal(parseTap('').complete,false);
  assert.deepEqual(parseTap('ok 1 - first\nnot ok 2 - interrupted'),{complete:false,events:[
    {name:'first',nesting:0,container:false,status:'passed'},{name:'interrupted',nesting:0,container:false,status:'failed'}]});
});
