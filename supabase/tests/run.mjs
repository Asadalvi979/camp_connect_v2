import { readdirSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { join, relative } from 'node:path';
import {parseTap} from './inventory.mjs';
import { createHash } from 'node:crypto';

const base = fileURLToPath(new URL('.', import.meta.url));
const files = readdirSync(base).filter(f => f.endsWith('.test.mjs')).sort();
const output = process.env.CAMPUS_TEST_INVENTORY;
const start = () => new Date().toISOString();
const count = () => ({passed:0, failed:0, skipped:0, cancelled:0, todo:0});
const hash = path => createHash('sha256').update(readFileSync(path)).digest('hex');
const inventory = {command: 'npm --prefix supabase test', started:start(), node:process.version,
  revision:spawnSync('git',['rev-parse','HEAD'],{encoding:'utf8'}).stdout.trim(),
  files, suites:[], totals:count(), exit:null};
if (output) {
  mkdirSync(output, {recursive:true});
  const root=fileURLToPath(new URL('../../',import.meta.url));
  inventory.sourceHashes={};
  for (const name of ['supabase/functions/campus','supabase/migrations','supabase/tests']) {
    const directory=join(root,name);
    for (const file of readdirSync(directory).sort()) {
      if (!/\.(?:sql|mjs|ts|json)$/.test(file)) continue;
      const input=join(directory,file);
      inventory.sourceHashes[relative(root,input)]=hash(input);
    }
  }
}
for (const file of files) {
  const source = join(base,file);
  const args = [source];
  const started = start();
  const child = spawnSync(process.execPath,args,{stdio:output?'pipe':'inherit',encoding:'utf8'});
  if (child.error || child.status !== 0) process.exitCode = 1;
  if (!output) continue;
  // Only TAP structure and test names enter the archive. Application console
  // output, assertion diagnostics and arbitrary stderr may contain fixture data.
  const outputText = (child.stdout||'') + (child.stderr||'');
  const lines = outputText.split('\n');
  const tap = lines.map(line => /^\s*(TAP version|# (?:Subtest:|tests |suites |pass |fail |cancelled |skipped |todo |duration_ms )|(?:not )?ok \d|\d+\.\.\d+|duration_ms:|type:|---$|\.\.\.$|$)/.test(line) ? line : '[diagnostic redacted]').join('\n');
  writeFileSync(join(output,file+'.tap'),tap);
  const suite = {file,sha256:hash(source),args,started,ended:start(),exit:child.status,
    signal:child.signal,spawnError:child.error?.code??null,events:[],totals:count()};
  const {events,complete} = parseTap(outputText);
  suite.events=events;
  suite.complete=complete;
  for (const e of suite.events.filter(e=>!e.container)) {
    suite.totals[e.status]++;
    inventory.totals[e.status]++;
  }
  if (!complete || !suite.events.length) process.exitCode=1;
  inventory.suites.push(suite);
  inventory.ended=start();
  inventory.exit=inventory.suites.length===files.length ? process.exitCode||0 : null;
  writeFileSync(join(output,'inventory.json'),JSON.stringify(inventory,null,2)+'\n');
  console.log(file,JSON.stringify(suite.totals),child.status);
}
