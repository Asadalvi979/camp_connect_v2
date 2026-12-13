// Invoked by the existing production-entry runner after its loopback ownership checks.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
module.exports=async function({group,launch,label,input,page,work,dir,auth,api,key}){
  const mode=group.slice(4), student='p03-student@student.riphahsahiwal.edu.pk';
  // Keep each capture separate, including partial runs which end without an exit.
  dir=fs.mkdtempSync(path.join(dir,'11b-'+mode+'-'));
  console.log('Evidence directory',path.basename(dir));
  let step='login',overflow=0;
  const stamp=(name,kind)=>path.join(dir,name+'-'+kind+'.png');
  let release,received;
  const blocked=new Promise(resolve=>received=resolve);
  const proceed=new Promise(resolve=>release=resolve);
  let dropped=false,unavailable=0;
  const marker=name=>page().getByText(name,{exact:false}).or(page().getByLabel(name,{exact:false})).first();
  async function position(loc){
    const p=page(),v=p.viewportSize();
    for(let i=0;i<55;i++){
      const box=await loc.evaluate(el=>{const r=(el.closest('flt-semantics')||el).getBoundingClientRect();return {y:r.y,h:r.height};},null,{timeout:350}).catch(()=>null);
      if(box&&box.y>=44&&box.y< v.height-45)return;
      const delta=box?Math.max(-520,Math.min(520,box.y-v.height*.35)):320;
      await p.mouse.move(v.width*.63,v.height*.69);await p.mouse.wheel(0,delta);await p.waitForTimeout(120);
      if(!box&&i===24)await p.mouse.wheel(0,-18000);
    }
    throw Error('Control outside rendered viewport');
  }
  async function tap(name){
    step='open '+name;
    const loc=label(name).or(page().getByRole('radio',{name,exact:true})).first();
    await position(loc);
    await loc.evaluate(el=>(el.closest('[role="button"],[role="checkbox"],[role="radio"]')||el).click());
  }
  async function capture(name,loc,sizes=[[1440,960,'desktop'],[390,844,'mobile']]){
    step='capture '+name;
    for(const [w,h,kind] of sizes){
      await page().setViewportSize({width:w,height:h});await page().waitForTimeout(450);
      await position(loc);
      await page().screenshot({path:stamp(name,kind)});
      console.log('PASSED capture',name,kind);
    }
    await page().setViewportSize({width:1440,height:960});await page().waitForTimeout(450);
  }
  async function select(name,option){
    await tap('Select '+name);
    const loc=marker(option);await position(loc);await loc.evaluate(el=>(el.closest('[role="button"]')||el).click());
  }
  async function pick(file){
    const action=await page().getByRole('button',{name:'Replace file',exact:true}).count()?'Replace file':'Choose file';
    const [chooser]=await Promise.all([page().waitForEvent('filechooser',{timeout:12000}),tap(action)]);
    await chooser.setFiles(file);
  }
  try {
    await launch(mode==='admin'?'p03-admin@campconnect.invalid':student,mode==='large',async p=>{
      if(['download','publish','recovery'].includes(mode)){
        await p.route('**/functions/v1/campus',async route=>{
          const request=route.request();
          if(request.method()!=='POST')return route.fallback();
          const cmd=request.postDataJSON()?.action;
          if((mode==='download' && cmd==='academicDelivery') ||
             (mode!=='download' && cmd==='beginAcademicUpload')){
            received();await proceed;
          }
          if(mode==='recovery' && cmd==='submitDraft' && !dropped){
            const upstream=await route.fetch();
            assert.equal(upstream.status(),200);
            dropped=true;await upstream.dispose();
            return route.fulfill({status:503,headers:{'access-control-allow-origin':'*','content-type':'application/json'},body:'{"code":"unavailable"}'});
          }
          if(mode==='recovery' && dropped && cmd==='resolveDraft' && unavailable++<2){
            return route.fulfill({status:503,headers:{'access-control-allow-origin':'*','content-type':'application/json'},body:'{"code":"unavailable"}'});
          }
          return route.fallback();
        });
      }
      p.on('console',m=>{if(/overflowed by .*pixels|EXCEPTION CAUGHT BY WIDGETS LIBRARY/.test(m.text()))overflow++;});
    });
    if(mode==='admin'){
      await tap('Reports');await capture('admin-resource-review',marker('Resource moderation history'));return;
    }
    if(mode==='search'){
      await tap('Search campus');await tap('Resources');
      await input('Search campus','Campus study guide');
      await capture('campus-resource-search',marker('Campus study guide'));return;
    }
    if(mode==='home'){
      await capture('home-resource-entry',marker('Academic resources').or(label('Resources')).first(),[[1440,960,'desktop']]);return;
    }
    await tap('Resources');
    if(mode==='empty'){await input('Search resources','No such course reading 003730');await capture('empty-search',marker('No resources match'));return;}
    if(mode==='library'||mode==='large'){
      if(mode==='large'){await capture('large-text-library',marker('Academic resources'),[[768,1024,'tablet']]);return;}
      await capture('resource-library',marker('Academic resources'),[[1440,960,'desktop'],[768,1024,'tablet'],[360,800,'compact'],[390,844,'mobile']]);
      await tap('Academic filters');await capture('academic-filters',marker('Select department'));
      await tap('Academic filters');await input('Search resources','study');await capture('library-search',marker('Search resources'));
      return;
    }
    if(mode==='form'||mode==='publish'||mode==='recovery'){
      await tap('Share a resource');
      await capture('upload-form',marker('Resource details'));
      const bytes=Buffer.from(await (await import('../supabase/integration/academic-fixtures.mjs')).samplePdf());
      if(mode==='form'){
        await pick({name:'large.pdf',mimeType:'application/pdf',buffer:Buffer.alloc(10000001)});
        await capture('oversize-file',marker('File is too large'));
        await pick({name:'notes.txt',mimeType:'text/plain',buffer:Buffer.from('Synthetic file')});
        await capture('unsupported-file',marker('Choose a nonempty'));
        await pick({name:'Field notes.pdf',mimeType:'application/pdf',buffer:bytes});
        await capture('selected-file',marker('Field notes.pdf'));return;
      }
      await input('Resource title',mode==='recovery'?'Seminar handout on data integrity':'Database systems seminar handout');await input('Description','A local sample reading for the campus seminar.');
      await select('category','Test · resource');await select('department','Test · Computing');await select('degree program','Test · Software Engineering');
      await select('semester','Term 4');await select('subject / course','Test · Data Systems');
      await pick({name:'Seminar.pdf',mimeType:'application/pdf',buffer:bytes});
      await tap('I have permission to share this file with campus members.');
      await capture('completed-form',marker('Sharing permission'));
      await tap('Review and publish');await capture('review-publication',marker('Review resource'));
      await tap('Publish resource');
      await Promise.race([blocked,page().waitForTimeout(12000).then(()=>{throw Error('Upload did not start');})]);
      try{await capture('upload-progress',marker('Uploading document'));}finally{release();}
      if(mode==='recovery'){
        await capture('publication-unconfirmed',marker('Check publication'));
        await tap('Check publication');
        await marker('Academic resources').waitFor({state:'attached'});
        await input('Search resources','Seminar handout on data integrity');
        await capture('recovered-publication',marker('Seminar handout on data integrity'));return;
      }
      await capture('publication-confirmed',marker('Resource published.'),[[1440,960,'desktop']]);return;
    }
    const fixture=JSON.parse(fs.readFileSync(path.join(work,'phase11b-render.json')));
    if(mode==='restricted'){
      await input('Search resources',fixture.title);
      const item=marker(fixture.title);
      await position(item);await item.evaluate(el=>(el.closest('[role="button"]')||el).click());
      await marker('Preview PDF').waitFor({state:'attached'});
      const password=fs.readFileSync(path.join(work,'fixture-password'),'utf8');
      const sign=email=>auth('/auth/v1/token?grant_type=password',{email,password});
      const reporter=await sign('p03-alumni@campconnect.invalid'),admin=await sign('p03-admin@campconnect.invalid');
      const send=async(actor,action,data)=>{
        const res=await fetch(new URL('/functions/v1/campus',api),{method:'POST',redirect:'error',headers:{apikey:key,authorization:'Bearer '+actor.access_token,'content-type':'application/json'},body:JSON.stringify({action,data})});
        assert.ok(res.ok,'Trusted review returned HTTP '+res.status);return res.json();
      };
      await send(reporter,'reportResource',{id:fixture.id,reason:'Review this synthetic seminar handout.'});
      const reportId=require('node:crypto').createHash('sha256').update('resource:'+reporter.user.id+':'+fixture.id).digest('hex');
      await send(admin,'moderateResource',{reportId,decision:'restrict',reason:'Temporary local review'});
      try{
        // A fresh broker request from the open detail must respect a new restriction.
        if(await label('Preview PDF').count())await tap('Preview PDF');
        const message=marker('This resource is unavailable').or(marker('File unavailable')).or(marker('Resource unavailable')).first();
        await capture('restricted-resource',message);
      }finally{await send(admin,'moderateResource',{reportId,decision:'restore',reason:'Local review complete'});}
      return;
    }
    if(mode==='saved'){
      await tap('Saved resources');await capture('saved-resources',marker(fixture.title));return;
    }
    await input('Search resources',fixture.title);
    const row=marker(fixture.title);await position(row);
    await row.evaluate(el=>(el.closest('[role="button"]')||el).click());
    await capture('resource-details',marker(fixture.title));
    if(mode==='detail'){
      await tap('Preview PDF');
      const frame=page().frameLocator('iframe[title="Academic PDF preview"]');
      await frame.getByText('Page 1 of 1').waitFor({timeout:18000});
      for(const [w,h,k] of [[1440,960,'desktop'],[390,844,'mobile']]){
        await page().setViewportSize({width:w,height:h});await page().waitForTimeout(400);
        await page().screenshot({path:path.join(dir,'pdf-preview-'+k+'.png')});console.log('PASSED capture PDF',k);
      }
      return;
    }
    if(mode==='edit'){
      await tap('Edit resource');await capture('author-edit',marker('Resource details'));
      const bytes=Buffer.from(await (await import('../supabase/integration/academic-fixtures.mjs')).samplePdf(8192));
      await pick({name:'Revised seminar readings.pdf',mimeType:'application/pdf',buffer:bytes});
      await capture('selected-replacement',marker('Revised seminar readings.pdf'));
      await tap('Review and publish');await tap('Publish resource');
      await capture('replacement-confirmed',marker('Resource published.'),[[1440,960,'desktop']]);return;
    }
    if(mode==='report'){await tap('Report resource');await capture('report-form',marker('Problem'));
      await tap('Send report');await capture('report-confirmation',marker('Report recorded for administrator review'),[[1440,960,'desktop']]);console.log('PASSED report dialog closed after submission');return;}
    if(mode==='download'){
      await tap('Download to this device');
      await Promise.race([blocked,page().waitForTimeout(12000).then(()=>{throw Error('Download did not start');})]);
      try{await capture('download-progress',page().getByRole('progressbar').first());}finally{release();}
      await marker('Download completed').waitFor({state:'attached',timeout:45000});
      await tap('Back');await tap('Downloads');await capture('managed-download',marker('Available on this device'));
      const deleted=await page().evaluate(async()=>{
        const managed=(await caches.keys()).filter(k=>k.startsWith('campconnect-media-'));
        let n=0;
        for(const name of managed){const cache=await caches.open(name);for(const key of await cache.keys()){
          if(new URL(key.url).pathname.startsWith('/.campconnect-managed/') && await cache.delete(key))n++;
        }}return n;
      });
      assert.equal(deleted,1);
      await tap('Library');await tap('Downloads');await capture('missing-local-file',marker('File missing on this device'));return;
    }
  }catch(e){console.error('Phase 11 browser step',step,e.name,e.stack?.match(/phase11_ui.cjs:\d+/)?.[0]);throw e;}
  finally{release();if(overflow){console.error('Flutter layout exceptions',overflow);process.exitCode=1;}}
};
