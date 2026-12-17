// Called from the guarded production-entry browser runner with synthetic identities.
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
module.exports=async function({p,tap,position,input,marker,work,dir,auth,api,key}) {
  const fixture=JSON.parse(fs.readFileSync(path.join(work,'phase11d-render.json'),'utf8'));
  const password=fs.readFileSync(path.join(work,'fixture-password'),'utf8');
  const login=email=>auth('/auth/v1/token?grant_type=password',{email,password});
  const admin=await login('p03-admin@campconnect.invalid');
  const reporter=await login('p03-outsider@student.riphahsahiwal.edu.pk');
  const reportId=require('node:crypto').createHash('sha256').update('resource:'+reporter.user.id+':'+fixture.id).digest('hex');
  const report=async()=>{
    const response=await fetch(new URL('/functions/v1/campus',api),{method:'POST',redirect:'error',
      headers:{apikey:key,authorization:'Bearer '+reporter.access_token,'content-type':'application/json'},
      body:JSON.stringify({action:'reportResource',data:{id:fixture.id,reason:'Local preview eligibility change'}})});
    assert.ok(response.ok,'Report HTTP '+response.status);
  };
  const review=async decision=>{
    const response=await fetch(new URL('/functions/v1/campus',api),{method:'POST',redirect:'error',
      headers:{apikey:key,authorization:'Bearer '+admin.access_token,'content-type':'application/json'},
      body:JSON.stringify({action:'moderateResource',data:{reportId,decision,reason:'Local PDF viewer qualification'}})});
    assert.ok(response.ok,'Review HTTP '+response.status);
  };
  const net=[],pending=new Set();
  const target=u=>new URL(u).pathname==='/functions/v1/campus/academic-preview';
  // Chromium interceptors can synthesize OPTIONS. Exercise the real gateway in
  // a separate same-origin browser tab without any Playwright request routing.
  async function verifyPreflight() {
    const tab=await p.context().browser().newPage();
    const cdp=await tab.context().newCDPSession(tab);
    try {
      const options=new Set();
      cdp.on('Network.requestWillBeSent',e=>{
        if(target(e.request.url) && e.request.method==='OPTIONS')options.add(e.requestId);
      });
      cdp.on('Network.responseReceived',e=>{
        if(!options.has(e.requestId))return;
        const h=Object.fromEntries(Object.entries(e.response.headers).map(([k,v])=>[k.toLowerCase(),v]));
        net.push({method:'OPTIONS',status:e.response.status,allowed:h['access-control-allow-methods'],
          allowedHeaders:h['access-control-allow-headers'],exposed:h['access-control-expose-headers']});
      });
      await cdp.send('Network.enable');
      await tab.goto(new URL('/phase11d-preflight-probe',p.url()).href);
      const url=new URL('/functions/v1/campus/academic-preview',api);
      url.search=new URLSearchParams({id:fixture.id,version:fixture.version});
      const read=await tab.evaluate(async({url,key,token})=>{
        const r=await fetch(url,{credentials:'omit',redirect:'error',
          headers:{apikey:key,Authorization:'Bearer '+token,Range:'bytes=0-15'}});
        return {status:r.status,length:(await r.arrayBuffer()).byteLength,range:r.headers.get('content-range'),
          accepts:r.headers.get('accept-ranges'),type:r.headers.get('content-type'),lengthHeader:r.headers.get('content-length')};
      },{url:url.href,key,token:reporter.access_token});
      assert.deepEqual(read,{status:206,length:16,range:'bytes 0-15/'+fixture.size,accepts:'bytes',type:'application/pdf',lengthHeader:'16'});
      const preflight=net.find(x=>x.method==='OPTIONS');
      assert.ok(preflight && preflight.status>=200 && preflight.status<300);
      assert.match(preflight.allowed,/GET/i);assert.match(preflight.allowedHeaders,/authorization/i);
      console.log('PASSED un-intercepted browser CORS preflight and exposed range headers');
    }finally{await cdp.detach();await tab.close();}
  }
  p.on('response',res=>{
    if(!target(res.url())||res.request().method()!=='GET')return;
    const job=(async()=>{
      const h=res.headers();const range=res.request().headers().range;
      const item={method:'GET',range,status:res.status(),contentRange:h['content-range'],length:Number(h['content-length'])};
      net.push(item);
      try{item.measuredBytes=(await res.body()).length;}catch{item.cancelled=true;}
    })();
    pending.add(job);job.finally(()=>pending.delete(job));
  });
  const frame=p.frameLocator('iframe[title="Academic PDF preview"]');
  const pageNumber=n=>frame.getByText('Page '+n+' of 3',{exact:true}).waitFor({timeout:30000});
  const png=async name=>{await p.screenshot({path:path.join(dir,name+'.png')});console.log('PASSED capture',name);};
  let restricted=false, step='browser preflight';
  try {
    await verifyPreflight();
    step='open resource';
    await input('Search resources',fixture.title);
    const item=marker(fixture.title);await position(item);
    await item.evaluate(el=>(el.closest('[role="button"]')||el).click());
    step='open viewer';
    await tap('Preview PDF');await pageNumber(1);
    assert.ok((await frame.locator('#words').textContent()).includes('Reading 1'));
    await png('pdf-range-desktop');
    await frame.getByRole('button',{name:'Next'}).click();await pageNumber(2);
    assert.ok((await frame.locator('#words').textContent()).includes('Reading 2'));
    await png('pdf-range-page-two');
    step='mobile fit';
    await p.setViewportSize({width:390,height:844});
    const canvas=frame.locator('canvas');
    await canvas.evaluate(async c=>{for(let i=0;i<40;i++){if(c.width>0 && c.width<=c.ownerDocument.documentElement.clientWidth)return; await new Promise(r=>setTimeout(r,100));}throw Error('Mobile fit');});
    await pageNumber(2);await png('pdf-range-mobile');
    const width=await canvas.evaluate(c=>c.width);
    step='zoom';
    await frame.getByRole('button',{name:'Zoom in'}).click();
    await canvas.evaluate(async(c,width)=>{for(let i=0;i<30;i++){if(c.width>width)return;await new Promise(r=>setTimeout(r,100));}throw Error('Zoom');},width);
    await pageNumber(2);
    step='network retry';
    await p.route('**/campus/academic-preview?**',r=>r.abort('connectionfailed'),{times:1});
    await frame.getByRole('button',{name:'Next'}).click();
    await frame.getByRole('button',{name:'Retry preview'}).click();await pageNumber(1);
    step='restriction';
    await report();await review('restrict');restricted=true;
    await frame.getByRole('button',{name:'Next'}).click();
    await frame.getByText('This PDF version is unavailable. Reopen the resource to check access or find a replacement.').waitFor({timeout:30000});
    assert.equal(await canvas.evaluate(c=>c.width),0);
    await png('pdf-range-revoked-mobile');
    await review('restore');restricted=false;
    // Delay a real authorized response at the browser boundary. Closing the
    // viewer or changing the live SDK session must suppress that late response.
    const selector='iframe[title="Academic PDF preview"]';
    step='return from restricted viewer';
    await tap('Back');
    for(const scenario of ['close','switch']) {
      await tap('Preview PDF');await pageNumber(1);
    step='in-flight delivery';
      const received=Promise.withResolvers(), release=Promise.withResolvers();
      await p.route('**/campus/academic-preview?**',async route=>{
        try {
          const upstream=await route.fetch();
          assert.equal(upstream.status(),206);
          received.resolve();
          await release.promise;
          await route.fulfill({response:upstream}).catch(()=>{});
        }catch(e){received.reject(e);}
      },{times:1});
      await frame.getByRole('button',{name:'Next'}).click();
      try {
        await Promise.race([received.promise,new Promise((_,reject)=>{const t=setTimeout(()=>reject(Error('Delayed range unavailable')),15000);t.unref();})]);
        if(scenario==='close') {
          await tap('Back');await p.locator(selector).waitFor({state:'detached'});
        }else{
          // Feed a genuine second login through the Flutter Auth SDK's normal
          // cross-tab sign-in event. Session contents stay local to this test.
          await p.evaluate(session=>{
            const channel=new BroadcastChannel('sb-127-auth-token');
            channel.postMessage({event:'SIGNED_IN',session});channel.close();
          },reporter);
          await p.waitForFunction(sel=>{
            const doc=document.querySelector(sel)?.contentDocument;
            return !doc || (doc.getElementById('page')?.width===0 &&
              doc.getElementById('status')?.textContent.includes('no longer available'));
          },selector,{timeout:15000});
        }
      }finally{release.resolve();}
      await p.waitForTimeout(200);
      assert.ok(await p.evaluate(sel=>!document.querySelector(sel) || document.querySelector(sel).contentDocument?.getElementById('page')?.width===0,selector));
      console.log('PASSED in-flight PDF range fenced after',scenario);
    }
    await Promise.all([...pending]);
    assert.ok(net.some(v=>v.status===206 && v.range==='bytes=0-15' && v.measuredBytes===16));
    assert.ok(net.some(v=>v.status===206 && v.measuredBytes>16 && v.measuredBytes<fixture.size));
    assert.ok(net.some(v=>v.status===404));
    console.log('PASSED production PDF navigation, zoom, mobile fit, retry and revocation');
  } catch(error) {
    const boundary=await frame.locator('#status').textContent({timeout:700}).catch(()=>null);
    console.log('FAILED browser checkpoint',step,error.name,'viewer status',boundary??'absent',
      'line',error.stack?.match(/phase11_range_ui\.cjs:\d+/)?.[0]??'unknown');
    throw error;
  } finally {
    if(restricted)await review('restore');
    fs.writeFileSync(path.join(dir,'network.json'),JSON.stringify({fixtureBytes:fixture.size,requests:net},null,2)+'\n');
  }
};
