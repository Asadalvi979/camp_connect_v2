// A process runs exactly one file. TAP result lines close each nested test
// after its children. The outer result records the group, not another case.
export function parseTap(output) {
  const events = [];
  const deeper = new Set();
  const lines = output.split(/\r?\n/);
  for (let i=0; i<lines.length; i++) {
    const m=lines[i].match(/^( *)(not ok|ok) \d+(?: -)? (.*?)(?:\s+# (SKIP|TODO)\b.*)?$/i);
    if (!m) continue;
    const nesting=m[1].length/4;
    const container=deeper.delete(nesting);
    if(nesting>0) deeper.add(nesting-1);
    const directive=m[4]?.toLowerCase();
    let status=directive==='skip'?'skipped':directive==='todo'?'todo':m[2]==='ok'?'passed':'failed';
    if(status==='failed'){
      for(let j=i+1;j<lines.length && !/^\s*(?:# Subtest|(?:not )?ok \d|\d+\.\.\d)/.test(lines[j]);j++){
        if(/failureType: ['"]?cancelledByParent/.test(lines[j])) status='cancelled';
      }
    }
    events.push({name:m[3],nesting,container,status});
  }
  return {events, complete: /^1\.\.\d+$/m.test(output) && /^# tests \d+$/m.test(output) && /^# fail \d+$/m.test(output)};
}
