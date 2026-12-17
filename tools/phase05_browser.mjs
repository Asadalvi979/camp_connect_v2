// Node 22, Dart and Chrome. All content is synthetic. Use a new temporary profile.
import assert from 'node:assert/strict';
import {spawn,execFileSync} from 'node:child_process';
import {createServer} from 'node:http';
import {mkdtemp,readFile,rm,cp,writeFile} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {once} from 'node:events';
import {setTimeout as delay} from 'node:timers/promises';
const root=await mkdtemp(join(tmpdir(),'camp05-browser-')),profile=join(root,'profile');
const chrome=process.env.CHROME_EXECUTABLE||'google-chrome';
const server=createServer(async(req,res)=>{
  const name=req.url.split('?')[0].slice(1)||'index.html';
  if(!['index.html','app.js','sqflite_sw.js','sqlite3.wasm'].includes(name)){res.writeHead(404);res.end();return;}
  res.setHeader('Content-Type',name.endsWith('.js')?'application/javascript':name.endsWith('.wasm')?'application/wasm':'text/html');
  res.end(await readFile(join(root,name)));
});
let proc,port;
const clients=new Set();
async function start(extra=[]){
  proc=spawn(chrome,['--headless=new','--disable-dev-shm-usage','--no-first-run','--no-default-browser-check',
    '--remote-debugging-address=127.0.0.1','--remote-debugging-port=0','--user-data-dir='+profile,...extra,'about:blank'],{stdio:'ignore'});
  for(let i=0;i<150;i++){
    try{port=(await readFile(join(profile,'DevToolsActivePort'),'utf8')).split('\n')[0];if((await fetch('http://127.0.0.1:'+port+'/json/version')).ok)return;}catch{}
    if(proc.exitCode!==null)throw Error('Chrome exited '+proc.exitCode);
    await delay(100);
  }throw Error('Chrome unavailable');
}
async function stop(){
  for(const c of clients)c.close();clients.clear();
  if(proc && proc.exitCode===null){const end=once(proc,'exit');proc.kill('SIGTERM');await end;}
  proc=null;
}
let origin;
async function connect(url){
  const ws=new WebSocket(url);clients.add(ws);
  await new Promise((r,j)=>{ws.onopen=r;ws.onerror=j});
  let seq=0;const pending=new Map();
  ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.id && pending.has(m.id)){pending.get(m.id)(m);pending.delete(m.id);}};
  const send=(method,params={})=>new Promise((resolve,reject)=>{
    const id=++seq;const t=setTimeout(()=>{pending.delete(id);reject(Error(method+' timeout'));},30000);
    pending.set(id,m=>{clearTimeout(t);m.error?reject(Error(m.error.message)):resolve(m.result);});
    ws.send(JSON.stringify({id,method,params}));
  });
  return send;
}
async function tab(preload, targetId){
  const endpoint='http://127.0.0.1:'+port;
  const target=targetId?(await (await fetch(endpoint+'/json/list')).json()).find(t=>t.id===targetId):await (await fetch('http://127.0.0.1:'+port+'/json/new?about:blank',{method:'PUT'})).json();
  const send=await connect(target.webSocketDebuggerUrl);
  async function js(expression){
    const r=await send('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});
    if(r.exceptionDetails)throw Error('Browser evaluation failed: '+r.exceptionDetails.text);
    return r.result.value;
  }
  await send('Page.enable');
  if(preload)await send('Page.addScriptToEvaluateOnNewDocument',{source:preload});
  async function load(){
    await send('Page.navigate',{url:origin});
    for(let i=0;i<100;i++){if(await js("document.title==='ready'"))return;await delay(100);}
    throw Error('Page did not initialize');
  }
  await load();
  return {send,js,load,run:(action,arg='')=>js('campProbe('+JSON.stringify(action)+','+JSON.stringify(arg)+')')};
}
const pass=s=>console.log('PASSED',s);
try{
  execFileSync('dart',['compile','js','-O1','tools/phase05_browser.dart','-o',join(root,'app.js')],{stdio:'inherit'});
  await Promise.all(['sqflite_sw.js','sqlite3.wasm'].map(f=>cp('web/'+f,join(root,f))));
  await writeFile(join(root,'index.html'),'<title>loading</title><script defer src="app.js"></script>');
  server.listen(0,'127.0.0.1');await once(server,'listening');origin='http://127.0.0.1:'+server.address().port;
  await start();
  let a=await tab();
  assert.equal(await a.run('legacy'),'v1');
  let b=await tab();
  assert.deepEqual(await Promise.all([a.run('open','A'),b.run('open','A')]),['open','open']);
  // F09 and FR-052 add account-owned application drafts in SQLite version five.
  assert.equal(await a.run('version'),'6');pass('schema upgrade and concurrent initialization');
  const saves=await Promise.all([a.run('draft','0'),b.run('draft','0')]);
  assert.deepEqual(saves.sort(),['error:conflict','saved']);pass('same-owner conflicting edits preserve one revision');
  assert.deepEqual(await Promise.all([a.run('bookmark','one'),b.run('bookmark','two')]),['saved','saved']);
  const ops=await Promise.all([a.run('claim'),b.run('claim')]);
  assert.equal(ops.filter(s=>s==='error:pending').length,1);assert.ok(ops.some(s=>s.length===36));pass('concurrent bookmarks and single operation lease');
  assert.equal(await a.run('projectApplicationDraft'),'saved');
  assert.equal(await a.run('mentorshipDraft'),'saved');
  assert.equal(await a.run('directDrafts'),'saved');
  await a.load();assert.equal(await a.run('open','A'),'open');assert.equal(await a.run('projectApplicationReason'),'Verify campus routes');assert.equal(await a.run('mentorshipPurpose'),'Review my project');assert.equal(await a.run('read'),'1:4,2');pass('reload recovers ordered media and fields');
  assert.equal(await a.run('directDraftText'),'Compare our seminar notes?|Thursday at the library.');pass('F14 private composition resumes from the original device account');
  await stop();await start();a=await tab();assert.equal(await a.run('open','A'),'open');
  assert.equal(await a.run('read'),'1:4,2');assert.deepEqual(JSON.parse(await a.run('list')).sort(),['one','two']);pass('Chrome restart with persistent profile');
  b=await tab();assert.equal(await b.run('open','B'),'open');
  assert.equal(await a.run('bookmark','old'),'error:fenced');assert.equal(await b.run('list'),'[]');
  assert.equal(await b.run('directDraftText'),'|');pass('F14 introduction and message drafts are isolated after an account switch');
  assert.equal(await b.run('projectApplicationReason'),'absent');assert.equal(await b.run('mentorshipPurpose'),'absent');pass('F08 and F09 drafts survive reload and are isolated after an account switch');
  assert.equal(await a.run('open','A'),'error:fenced');pass('account switch fences old tab and retired session');
  await b.js("Cache.prototype.put=async()=>{throw new DOMException('quota exceeded','QuotaExceededError')}");
  assert.equal(await b.run('draft','0'),'error:capacity');assert.equal(await b.run('read'),'null:null');pass('injected media quota rolls back SQLite revision');
  const denied=await tab("Object.defineProperty(globalThis,'SharedWorker',{value:undefined,configurable:true});");
  assert.equal(await denied.run('open','C'),'error:unavailable');pass('unsupported shared worker fails closed');
  const noStorage=await tab("Object.defineProperty(globalThis,'indexedDB',{get(){throw new DOMException('storage denied','SecurityError')}})");
  assert.equal(await noStorage.run('open','C'),'error:unavailable');pass('denied IndexedDB initialization fails closed');
  const browserInfo=await (await fetch('http://127.0.0.1:'+port+'/json/version')).json();
  const browser=await connect(browserInfo.webSocketDebuggerUrl);
  async function privateTab(){
    const {browserContextId}=await browser('Target.createBrowserContext');
    const {targetId}=await browser('Target.createTarget',{url:'about:blank',browserContextId});
    return [browserContextId,await tab(null,targetId)];
  }
  const [privateId,ephemeral]=await privateTab();
  assert.equal(await ephemeral.run('open','P'),'open');assert.equal(await ephemeral.run('bookmark','temporary'),'saved');
  await browser('Target.disposeBrowserContext',{browserContextId:privateId});
  const [anotherId,another]=await privateTab();
  assert.equal(await another.run('open','P'),'open');assert.equal(await another.run('list'),'[]');
  await browser('Target.disposeBrowserContext',{browserContextId:anotherId});pass('private contexts discard device bookmarks when closed');
  await b.send('Storage.clearDataForOrigin',{origin,storageTypes:'all'});await stop();await start();a=await tab();
  assert.equal(await a.run('open','A'),'open');assert.equal(await a.run('read'),'null:null');pass('clearing browser data removes local draft and file');
}finally{await stop();server.close();await rm(root,{recursive:true,force:true});}
