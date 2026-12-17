// Invoked by the existing production-entry runner after its loopback ownership checks.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
module.exports=async function({group,launch,label,input,page,work,dir,auth,api,key}){
  const mode=group.slice(4), student='p03-student@student.riphahsahiwal.edu.pk';
  // Keep each capture separate, including partial runs which end without an exit.
  dir=fs.mkdtempSync(path.join(dir,(mode==='range'?'11d-':'11b-')+mode+'-'));
  console.log('Evidence directory',path.basename(dir));
  let step='login',overflow=0;
  const stamp=(name,kind)=>path.join(dir,name+'-'+kind+'.png');
  let release,received;
  const blocked=new Promise(resolve=>received=resolve);
  const proceed=new Promise(resolve=>release=resolve);
  let dropped=false,unavailable=0,publication;
  const recoveryTitle='Seminar handout on data integrity '+path.basename(dir).slice(-6);
  const marker=name=>page().getByText(name,{exact:false}).or(page().getByLabel(name,{exact:false})).first();
  async function position(loc){
    const p=page(),v=p.viewportSize();
    for(let i=0;i<55;i++){
      const box=await loc.evaluate(el=>{const r=(el.closest('flt-semantics')||el).getBoundingClientRect();return {y:r.y,h:r.height};},null,{timeout:350}).catch(()=>null);
      if(box && box.h>0 && box.y>=0 && box.y < v.height-2)return;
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
      if(name==='resource-library'||name==='large-text-library'||name==='upload-form'){
        await loc.waitFor({state:'attached'});
        await page().mouse.move(w*.6,h*.5);
        await page().mouse.wheel(0,-20000);
        await page().waitForTimeout(450);
      }else{await position(loc);}
      await page().screenshot({path:stamp(name,kind)});
      console.log('PASSED capture',name,kind);
    }
    await page().setViewportSize({width:1440,height:960});await page().waitForTimeout(450);
  }
  async function select(name,option){
    await tap('Select '+name);
    step='choose '+name;
    // The synthetic catalog is shared across phases and can exceed one page.
    // Use the rendered search field just as a member would.
    await input('Search options',option);
    const loc=page().getByText(option,{exact:true}).or(page().getByRole('button',{name:option,exact:false})).or(page().getByLabel(option,{exact:false})).first();
    await loc.click();
    await page().getByRole('textbox',{name:/Search options/i}).waitFor({state:'detached'});

  }
  async function pick(file){
    const action=await page().getByRole('button',{name:'Replace file',exact:true}).count()?'Replace file':'Choose file';
    const [chooser]=await Promise.all([page().waitForEvent('filechooser',{timeout:12000}),tap(action)]);
    await chooser.setFiles(file);
  }
  try {
    await launch(mode.startsWith('admin')?'p03-admin@campconnect.invalid':student,mode==='large',async p=>{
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
            const envelope=request.postDataJSON().data;
            const upstream=await route.fetch({timeout:30000,maxRetries:0});
            assert.equal(upstream.status(),200);
            const receipt=await upstream.json();
            assert.equal(receipt.confirmed,true);
            assert.equal(receipt.id,envelope.operation);
            publication=envelope;
            console.log('PASSED upstream publication before simulated lost acknowledgement',receipt.id);
            dropped=true;await upstream.dispose();
            return route.fulfill({status:503,headers:{'access-control-allow-origin':'*','content-type':'application/json'},body:'{"code":"unavailable"}'});
          }
          if(mode==='recovery' && dropped && cmd==='resolveDraft'){
            assert.deepEqual(request.postDataJSON().data,publication);
            if(unavailable===2)return route.fallback();
            unavailable++;
            return route.fulfill({status:503,headers:{'access-control-allow-origin':'*','content-type':'application/json'},body:'{"code":"unavailable"}'});
          }
          return route.fallback();
        });
      }
      p.on('response',r=>{
        if(r.status()<500 || new URL(r.url()).pathname!=='/functions/v1/campus')return;
        const action=r.request().postDataJSON()?.action;
        if(typeof action==='string' && /^[a-zA-Z]{1,48}$/.test(action))console.log('Edge response',action,r.status());
      });
      p.on('console',m=>{if(/overflowed by .*pixels|EXCEPTION CAUGHT BY WIDGETS LIBRARY/.test(m.text()))overflow++;});
    });
    if(mode==='admin-history'){
      await tap('Reports');
      const history=label('Resource moderation history');
      await history.waitFor({state:'attached'});
      await history.evaluate(el=>(el.closest('[role="button"]')||el).click());
      const title=marker('Data systems seminar readings');
      await title.waitFor({state:'attached'});
      for(const [w,h,kind] of [[1440,960,'desktop'],[390,844,'mobile']]){
        await page().setViewportSize({width:w,height:h});
        await page().waitForTimeout(450);
        // The history is the first section in Reports. Keep its header in view
        // and the reviewed case immediately beneath it.
        await page().mouse.move(w*.65,h*.5);
        await page().mouse.wheel(0,-30000);
        await page().waitForTimeout(400);
        await page().screenshot({path:stamp('admin-reviewed-resource',kind)});
        console.log('PASSED rendered Admin history includes the reviewed sample',kind);
      }
      return;
    }
    if(mode==='admin'){
      await tap('Reports');await capture('admin-resource-review',marker('Resource moderation history'));return;
    }
    if(mode==='search'){
      await tap('Search campus');await tap('Resources');
      await input('Search campus','Campus study guide');
      await capture('campus-resource-search',marker('Campus study guide'));return;
    }
    if(mode==='home'){
      const radar=marker('On your radar');
      await capture('home-resource-entry',radar,[[1440,960,'desktop']]);
      const entry=page().getByText('resource',{exact:true}).or(page().getByRole('button',{name:/\bresource$/i})).first();
      await position(entry);await entry.evaluate(el=>(el.closest('[role="button"]')||el).click());
      await capture('home-open-resource',marker('Resource details'),[[1440,960,'desktop']]);return;
    }
    await tap('Resources');
    if(mode==='range') return await require('./phase11_range_ui.cjs')({p:page(),tap,position,input,marker,work,dir,auth,api,key});
    if(mode==='empty'){await input('Search resources','No such course reading 003730');await capture('empty-search',marker('No resources match'));return;}
    if(mode==='library'||mode==='large'){
      if(mode==='large'){
        await capture('large-text-library',marker('Academic resources'),[[768,1024,'tablet'],[390,844,'mobile']]);
        await launch(student);await tap('Resources');
        await capture('resource-library',marker('Academic resources'),[[1440,960,'desktop'],[768,1024,'tablet'],[360,800,'compact']]);
        return;
      }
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
      await input('Resource title',mode==='recovery'?recoveryTitle:'Database systems seminar handout');await input('Description','A local sample reading for the campus seminar.');
      await select('category','Test · resource');await select('department','Test · Computing');await select('degree program','Test · Software Engineering');
      await select('semester','Term 4');await select('subject / course','Test · Data Systems');
      await pick({name:'Seminar.pdf',mimeType:'application/pdf',buffer:bytes});
      await tap('I have permission to share this file with campus members.');
      await capture('completed-form',marker('Sharing permission'));
      await tap('Review and publish');await capture('review-publication',marker('Review resource'));
      await tap('Publish resource');
      await Promise.race([blocked,page().waitForTimeout(12000).then(()=>{throw Error('Upload did not start');})]);
      const unavailableLookup=response=>response.status()===503 && response.request().method()==='POST' &&
        new URL(response.url()).pathname==='/functions/v1/campus' && response.request().postDataJSON()?.action==='resolveDraft' && unavailable===2;
      try{await capture('upload-progress',marker('Uploading document'));}finally{release();}
      // The progress captures finish while upload is paused. Wait for the real
      // publication and both controlled lookup failures before seeking the UI.
      if(mode==='recovery')await page().waitForResponse(unavailableLookup,{timeout:75000});
      if(mode==='recovery'){
        await capture('publication-unconfirmed',marker('Check publication'));
        const confirmed=page().waitForResponse(r=>r.ok() && new URL(r.url()).pathname==='/functions/v1/campus' &&
          r.request().method()==='POST' && r.request().postDataJSON()?.action==='resolveDraft',{timeout:30000});
        await tap('Check publication');
        const receipt=await (await confirmed).json();
        assert.deepEqual(receipt,{id:publication.operation,confirmed:true});
        console.log('PASSED member recovered the original server receipt',receipt.id);
        await marker('Academic resources').waitFor({state:'attached'});
        await input('Search resources',recoveryTitle);
        await capture('recovered-publication',marker(recoveryTitle));return;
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
        const canvas=frame.locator('canvas');
        await canvas.evaluate(async el=>{
          for(let i=0;i<25;i++){
            if(el.width>0 && el.getBoundingClientRect().width<=el.ownerDocument.documentElement.clientWidth) return;
            await new Promise(r=>setTimeout(r,100));
          }
          throw Error('Preview did not refit the current viewport');
        });
        await page().screenshot({path:path.join(dir,'pdf-preview-'+k+'.png')});console.log('PASSED capture PDF',k);
      }
      return;
    }
    if(mode==='edit'){
      await tap('Edit resource');await capture('author-edit',marker('Resource details'));
      const bytes=Buffer.from(await (await import('../supabase/integration/academic-fixtures.mjs')).samplePdf(8192));
      await pick({name:'Revised seminar readings.pdf',mimeType:'application/pdf',buffer:bytes});
      await capture('selected-replacement',marker('Revised seminar readings.pdf'));
      const consent='I have permission to share this file with campus members.';
      const permitted=page().getByRole('checkbox',{name:consent,exact:true});
      if(!await permitted.isChecked())await tap(consent);
      await tap('Review and publish');await tap('Publish resource');
      await capture('replacement-confirmed',marker('Resource published.'),[[1440,960,'desktop']]);return;
    }
    if(mode==='report'){await tap('Report resource');await capture('report-form',marker('Problem'));
      await tap('Send report');await capture('report-confirmation',marker('Report recorded for administrator review'),[[1440,960,'desktop']]);console.log('PASSED report dialog closed after submission');return;}
    if(mode==='download'){
      await tap('Download to this device');
      await Promise.race([blocked,page().waitForTimeout(12000).then(()=>{throw Error('Download did not start');})]);
      try{await capture('download-progress',marker('Downloading document'));}finally{release();}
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
  }catch(e){if(page()) await page().screenshot({path:path.join(dir,'incomplete-viewport.png'),timeout:4000}).catch(()=>{});console.error('Phase 11 browser step',step,e.name,e.stack?.match(/phase11_ui.cjs:\d+/)?.[0]);throw e;}
  finally{release();if(overflow){console.error('Flutter layout exceptions',overflow);process.exitCode=1;}}
};
