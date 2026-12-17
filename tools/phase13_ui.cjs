// Normal Flutter entry, synthetic project actors, owned local services only.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
module.exports=async function({projectReview,group,launch,auth,api,key,work,dir,label,page}){
  const fixture=JSON.parse(fs.readFileSync(path.join(work,'phase13-render.json')));
  const after=projectReview==='13a-after' || projectReview==='13a-final';
  const who=group.slice(4),role=({create:'owner',entry:'owner',states:'owner',team:'owner',history:fixture.history?'history':'out',removal:'member',home:'owner',mine:'owner',filters:'member',upload:'member',large:'member',recovery:'owner'})[who]??who;
  const run=fs.mkdtempSync(path.join(dir,who+'-')),index=[];
  const buildSha256=require('node:crypto').createHash('sha256').update(fs.readFileSync(projectReview==='13a-final'?'build/phase13a-verified/main.dart.js':projectReview?'build/phase13a-web/main.dart.js':'build/phase13-web/main.dart.js')).digest('hex');
  const viewport=[[1440,960],[800,1000],[390,844]];
  const text=s=>page().getByText(s,{exact:true}).or(page().getByLabel(s,{exact:true})).first();
  const tokens=new Map(), password=fs.readFileSync(path.join(work,'fixture-password'),'utf8');
  async function edge(actor,action,data){
    if(!tokens.has(actor))tokens.set(actor,(await auth('/auth/v1/token?grant_type=password',{email:fixture[actor],password})).access_token);
    const res=await fetch(new URL('/functions/v1/campus',api),{method:'POST',redirect:'error',headers:{apikey:key,authorization:'Bearer '+tokens.get(actor),'content-type':'application/json'},body:JSON.stringify({action,data})});
    assert.equal(res.status,200,'Fixture '+action+' HTTP '+res.status);return res.json();
  }
  const part=s=>page().getByText(s,{exact:false}).or(page().getByLabel(s,{exact:false})).first();
  const form=id=>({id,skills:'Surveying',preferredRole:'Researcher',experience:'A prior campus survey.',reason:'Help review the campus map.'});
  async function makeProject(title,capacity=2,roles='Researcher'){
    const id=require('node:crypto').randomUUID();
    await edge('owner','saveProject',{id,title,categoryId:'08000000-0000-4000-8000-000000000051',description:'Review accessible routes around the campus.',skills:'Surveying',roles,outcome:'A checked accessibility map.',difficulty:'Beginner',capacity});return id;
  }
  async function findProject(title,id){
    const v=page().viewportSize();await page().mouse.move(v.width*.72,v.height*.48);
    await page().mouse.wheel(0,-16000);await page().waitForTimeout(350);
    const response=page().waitForResponse(r=>{try{if(r.request().method()!=='POST'||!r.url().endsWith('/functions/v1/campus'))return false;const op=r.request().postDataJSON();return op?.action==='listProjects'&&op.data.term===title&&r.status()===200;}catch{return false;}},{timeout:30000});
    response.catch(()=>{});
    await fill('Search projects',title);
    checkpoint='filtered directory response';const data=await (await response).json();assert.deepEqual(data.rows.map(r=>r.id),[id]);
    checkpoint='filtered directory card';await visible(label('View project'));
  }
  async function inspectWorkspace(message){
    const response=page().waitForResponse(r=>{try{return r.request().postDataJSON()?.action==='projectWorkspace'&&r.status()===200;}catch{return false;}});
    response.catch(()=>{});await tap('Open private workspace');
    const payload=await (await response).json();assert.ok(payload.rows.some(row=>row.body===message));
    await visible(label('Send message'));await visible(part('Sara Ali').or(part('Zara Khan')).first());
  }
  let checkpoint='launch',overflows=0;
  async function visible(loc){
    let scanned=false,lastBox;
    for(let i=0;i<48;i++){
      const p=page(),v=p.viewportSize(),b=await loc.first().evaluate(e=>{
        const native=e.getBoundingClientRect();
        const box=native.width>0 && native.height>=8 ? native : e.closest('flt-semantics')?.getBoundingClientRect();
        return box && box.height>=8 && box.width>0 ? {y:box.y,height:box.height} : null;
      },null,{timeout:300}).catch(()=>null);
      lastBox=b;
      if(b && b.y>=-2 && b.y+Math.min(26,b.height)<v.height)return;
      await p.mouse.move(v.width*.58,v.height*.62);
      const step=b?Math.max(-600,Math.min(600,b.y-v.height*.40)):scanned?Math.min(320,v.height/3):-16000;
      if(!b)scanned=true;
      await p.mouse.wheel(0,step);await p.waitForTimeout(145);
    }
    throw Error('Control outside viewport '+JSON.stringify(lastBox));
  }
  async function tap(name){checkpoint='open '+name;
    if(after && ['Difficulty (required)','Preferred role (required)','Manage applicants'].includes(name)){
      const button=page().getByRole('button',{name,exact:true}).first();await visible(button);await button.click();return;
    }
    const el=(name==='Back'?page().getByRole('button',{name:/^Back/i}).or(label(name)):label(name).or(text(name))).first();await visible(el);await el.evaluate(e=>(e.closest('[role=button],[role=radio],[role=checkbox],[role=combobox]')||e).click());}
  async function fill(name,value,paste=false){
    checkpoint='enter '+name;
    const input=page().getByRole('textbox',{name:new RegExp(name,'i')}).first();await visible(input);await input.click();
    await page().waitForFunction(()=>document.activeElement?.matches('input,textarea'));
    await page().waitForTimeout(160);await page().keyboard.press('ControlOrMeta+a');
    if(paste)await page().keyboard.insertText(value);else await page().keyboard.type(value);
    await page().waitForFunction(v=>document.activeElement?.value===v,value);
  }
  async function addTerms(name, values) {
    await fill(name,values.join(', '),true);
    checkpoint='commit '+name;
    await page().keyboard.press('Enter');
    await page().waitForTimeout(160);
  }
  async function shot(s,mark,sizes=[viewport[0]]){
    if(after && (s==='directory' && who!=='member' || s==='project-detail' && who!=='owner' || s==='directory-filters' && who!=='member')) return;
    checkpoint='capture '+s;
    for(const [w,h] of sizes){await page().setViewportSize({width:w,height:h});await page().waitForTimeout(350);
      await visible(mark);
      if(s==='editable-skills-and-roles'){
        const box=await mark.boundingBox();
        await page().mouse.move(w*.52,h*.50);
        await page().mouse.wheel(0,Math.max(0,box.y-h*.45));
        await page().waitForTimeout(350);
      }
      if(s==='directory-enlarged-keyboard'){
        const button=page().getByRole('button',{name:'View project',exact:true}).first();
        const box=await button.boundingBox();
        if(box && box.y+box.height>h-110){
          await page().mouse.move(w*.5,h*.47);
          await page().mouse.wheel(0,box.y+box.height-(h-145));
          await page().waitForTimeout(350);
        }
        await button.focus();
        const target=await button.boundingBox();
        assert.ok(target && target.height>=48 && target.y>=0 && target.y+target.height<=h-70);
      }
      await page().waitForTimeout(160);
      const file=s+'-'+w+'.png';await page().screenshot({path:path.join(run,file)});
      index.push({scenario:s,role,viewport:w+'x'+h,file,buildSha256});}
    await page().setViewportSize({width:1440,height:960});await page().waitForTimeout(500);
  }
  try{
    let lost=null,frozen=null,hold=true,submissionCount=0,missedRealtime=false;
    await launch(fixture[role],who==='large',async p=>{
      p.on('console',m=>{if(/overflowed by .*pixels|EXCEPTION CAUGHT BY WIDGETS LIBRARY/.test(m.text()))overflows++;});
      if(who==='removal')await p.routeWebSocket(/\/realtime\/v1\/websocket/,ws=>{
        missedRealtime=true;ws.close({code:1000,reason:'Synthetic missed invalidation'});
      });
      if(who==='recovery')await p.route('**/functions/v1/campus',async route=>{
        if(route.request().method()!=='POST')return route.fallback();
        const op=route.request().postDataJSON();
        if(op?.data?.kind!=='project')return route.fallback();
        if(op.action==='submitDraft'){
          frozen=op.data;submissionCount++;
          const up=await route.fetch();assert.equal(up.status(),200);lost=await up.json();
          assert.ok(lost.confirmed && lost.id);return route.abort('failed');
        }
        if(op.action==='resolveDraft' && lost){
          assert.deepEqual(op.data,frozen);if(hold)return route.abort('failed');
        }
        return route.fallback();
      });
    });
    if(who==='home'){
      await shot('home-project-entry',part('On your radar'));
      await tap('Search campus');await tap('Projects');await fill('Search campus',fixture.title);
      await shot('campus-search-project',part(fixture.title));await tap('Back');
      await tap('Notifications');await shot('project-notifications',part('project application'));
    }else{
    if(who==='large'){
      const rail=page().getByRole('button',{name:/^Projects(?:$|[,\s])/}).first();
      await rail.waitFor({state:'attached'});await rail.evaluate(e=>e.click());
    }else await tap('Projects');
    await visible(text('Project opportunities'));
    if(who==='entry'){
      await tap('Create project');
      await addTerms('Required skills',['Surveying','Flutter']);
      await addTerms('Available team roles',['Developer','Researcher']);
      await shot('editable-skills-and-roles',page().getByRole('textbox',{name:/Available team roles/i}),[viewport[0],viewport[2]]);
    }else if(who==='create'||who==='recovery'){
      const create=label('Create project');await visible(create);
      const height=await create.evaluate(e=>(e.closest('[role=button]')||e).getBoundingClientRect().height);
      assert.ok(height>=48,'Create project target is '+height+' CSS pixels');
      await tap('Create project');await shot('creation-form',page().getByRole('textbox',{name:/Project title/i}),viewport);
      await tap('Preview project');await shot('required-validation',text('Enter project title.'));
      await tap('Select project category (required)');
      if(after) {
        const anchor=page().getByRole('button',{name:/Select project category/i}).first();
        const menu=page().locator('[flt-semantics-identifier="registration-category-menu"]').first();
        const trigger=await anchor.boundingBox();
        const rect=await menu.boundingBox({timeout:5000});
        assert.ok(rect && trigger && Math.abs(rect.x-trigger.x)<5 && Math.abs(rect.width-trigger.width)<6);
        assert.ok(rect.y>=trigger.y+trigger.height-4 || rect.y+rect.height<=trigger.y+4);
        console.log('PASSED category menu aligned with field in production Web',Math.round(rect.width),'px');
      }
      await shot('managed-category',text('Test · project'));await tap('Test · project');
      const title='Student route survey '+Date.now().toString().slice(-7);await fill('Project title',title);
      await fill('Description','Map and review the campus walking routes.');
      await fill('Expected outcome','A campus map with checked routes.');
      if(after)await addTerms('Required skills',['Surveying','Flutter']);else await fill('Required skills','Surveying, Flutter');
      if(after)await addTerms('Available team roles',['Developer','Researcher']);else await fill('Available team roles','Developer, Researcher');
      if(after){await shot('skills-and-roles',page().getByRole('textbox',{name:/Available team roles/i}));}await tap('Difficulty (required)');await tap('Intermediate');
      if(who==='recovery'){
        await tap('Save and exit');await visible(text('Project opportunities'));await tap('Create project');
        await shot('restored-project-draft',part('Project title'));
      }
      await tap('Preview project');await shot('publication-preview',label('Publish project'));await tap('Publish project');
      if(who==='recovery'){
        await shot('unconfirmed-publication',text('Check original submission'));assert.ok(lost);
        const confirmed=page().waitForResponse(r=>{try{return r.request().postDataJSON()?.action==='resolveDraft'&&r.status()===200;}catch{return false;}});
        confirmed.catch(()=>{});hold=false;await tap('Check original submission');assert.deepEqual(await (await confirmed).json(),lost);assert.equal(submissionCount,1);
      }
      await visible(text('Project opportunities'));
      const result=await edge('owner','listProjects',{scope:'Created',term:title});
      assert.equal(result.rows.length,1);
      if(after){
        const published=await edge('owner','projectDetail',{id:result.rows[0].id});
        for(const [key,expected] of [['skills',['Surveying','Flutter']],['roles',['Developer','Researcher']]]){
          const values=Array.isArray(published[key])?published[key]:String(published[key]).split(',').map(v=>v.trim());
          assert.deepEqual(values,expected);
        }
      }
      await findProject(title,result.rows[0].id);await shot('confirmed-publication',part(title));
    }else if(['states','team','history','removal'].includes(who)){
      const title='Accessible routes '+Date.now().toString().slice(-7);
      const id=await makeProject(title);
      const join=async actor=>(await edge(actor,'applyToProject',form(id))).id;
      const accept=async actor=>edge('owner','reviewProjectApplication',{id:await join(actor),decision:'accept',revision:1});
      if(['states','removal','team'].includes(who))await accept('member');
      if(who==='history')await join(role);
      await findProject(title,id);await tap('View project');
      if(who==='team'){
        await shot('team-roster',label('Remove'));
        const receipt=page().waitForResponse(r=>{try{const op=r.request().postDataJSON();return op?.data?.kind==='projectMembership' && op.action==='submitDraft' && r.status()===200;}catch{return false;}});
        receipt.catch(()=>{});await tap('Remove');await tap('Confirm');assert.ok((await (await receipt).json()).confirmed);
        const current=await edge('owner','projectDetail',{id});
        assert.equal(current.memberCount,1);assert.equal(current.team.length,1);
        const former=await edge('member','projectDetail',{id});assert.equal(former.member,false);
        console.log('PASSED confirmed creator removal through Flutter, one remaining creator and former member has no membership');
      }else if(who==='states'){
        await shot('team-full',part('2/2 members'));await tap('Start project');await tap('Confirm');
        await shot('in-progress',part('In Progress'));await tap('Complete project');await tap('Confirm');
        await shot('completed',part('Completed'));
        if(after){await tap('Open private workspace');await shot('terminal-workspace',text('This project discussion is read-only.'));
          assert.equal(await label('Send message').count(),0);await tap('Back');}await tap('Back');
        const other=title+' second',oid=await makeProject(other);
        await findProject(other,oid);await tap('View project');await tap('Cancel project');await tap('Confirm');await shot('cancelled',part('Cancelled'));
      }else if(who==='history'){
        await shot('duplicate-prevention',part('Your application · Pending'));assert.equal(await label('Apply to join').count(),0);
        await tap('Back');await tap('My applications');await visible(part(title));
        const own=await edge(role,'projectApplications',{});
        assert.deepEqual(own.rows.filter(a=>a.state==='Pending').map(a=>a.projectId),[id]);
        await tap('Withdraw');await tap('Confirm');
        await shot('withdrawn-history',after?part('Withdrawn'):part('Researcher · Withdrawn'));
        const again=await join(role);await edge('owner','reviewProjectApplication',{id:again,decision:'reject',revision:1});
        await tap('Back');await tap('My applications');await shot('rejected-history',after?part('Rejected'):part('Researcher · Rejected'));
      }else{
        const message='The survey notes are available to this team.';
        await edge('owner','sendProjectMessage',{id,operationId:require('node:crypto').randomUUID(),content:message});
        await inspectWorkspace(message);await shot('authorized-discussion',label('Send message'));
        const detail=await edge('owner','projectDetail',{id});
        await edge('owner','leaveProjectTeam',{id,memberId:detail.team.find(m=>m.id!==detail.ownerId).id,revision:detail.revision});
        await page().evaluate(()=>window.dispatchEvent(new Event('focus')));
        const denial=part('You cannot access this project operation');
        await denial.waitFor({state:'attached',timeout:85000});assert.ok(missedRealtime);await shot('removed-member-denial',denial);
        assert.equal(await label('Send message').count(),0);console.log('PASSED private discussion cleared after a missed membership invalidation');
      }
    }else if(who==='upload'){
      await findProject(fixture.title,fixture.id);await tap('View project');
      await inspectWorkspace('The first route survey is ready for review.');
      const {PDFDocument}=require(require.resolve('pdf-lib',{paths:[path.resolve('supabase')]}));
      const doc=await PDFDocument.create();doc.addPage();
      const bytes=Buffer.from(await doc.save({useObjectStreams:false}));
      async function pickFile(){
        const [chooser]=await Promise.all([page().waitForEvent('filechooser'),tap('Attach PDF or image')]);
        await chooser.setFiles({name:'Survey checklist.pdf',mimeType:'application/pdf',buffer:bytes});
        await visible(text('Survey checklist.pdf'));
      }
      await pickFile();await tap('Remove file');await visible(label('Attach PDF or image'));
      await pickFile();await shot('selected-project-file',label('Remove file'));
      await fill('Message your team','The updated route checklist is attached.');
      const [sent]=await Promise.all([page().waitForResponse(r=>{
        try{return r.request().postDataJSON()?.action==='sendProjectMessage' && r.status()===200;}catch{return false;}
      }),tap('Send message')]);
      const receipt=await sent.json();assert.ok(receipt.id);
      const current=await edge('member','projectWorkspace',{id:fixture.id});
      const stored=current.rows.find(row=>row.id===receipt.id);
      assert.ok(stored?.own && stored.fileSize===bytes.length && stored.fileType==='application/pdf');
      console.log('PASSED selection, removal, reselection and guarded upload from the Flutter discussion');
    }else if(who==='filters'){
      const project=await edge('member','projectDetail',{id:fixture.id});
      await findProject(fixture.title,fixture.id);
      await tap('Filters');
      const choices=page().getByRole('button',{name:'Any',exact:true});
      await choices.first().waitFor({state:'attached'});
      const positions=await choices.evaluateAll(els=>els.map(e=>e.getBoundingClientRect().y));
      assert.equal(positions.length,2);
      const difficulty=choices.nth(positions.indexOf(Math.max(...positions)));
      await visible(difficulty);await difficulty.evaluate(e=>e.click());
      checkpoint='open difficulty menu';
      const option=label(project.difficulty);
      await option.waitFor({state:'attached',timeout:6000});
      async function filterResult(select, predicate){
        const [response]=await Promise.all([page().waitForResponse(r=>{
          try{
            const op=r.request().postDataJSON();
            return r.status()===200 && op?.action==='listProjects' && predicate(op.data);
          }catch{return false;}
        }),select()]);
        return (await response.json()).rows;
      }
      const selected=await filterResult(()=>option.evaluate(e=>e.click()),data=>data.difficulty===project.difficulty && data.term===fixture.title);
      assert.deepEqual(selected.map(row=>row.id),[fixture.id]);
      const cleared=await filterResult(()=>tap('Clear filters'),data=>!data.difficulty && !data.term && data.scope==='All');
      assert.ok(cleared.length>0);
      console.log('PASSED directory difficulty filter, selected project and reset verified against server responses');
    }else if(who==='mine'){
      await tap('Created');await label('View project').waitFor({state:'attached'});await shot('my-created-projects',text('Project opportunities'));
      await tap('History');await label('View project').waitFor({state:'attached'});await shot('my-project-history',text('History'));
    }else if(who==='large'){
      assert.ok(await page().evaluate(()=>parseFloat(getComputedStyle(document.documentElement).fontSize)>=32));
      await page().keyboard.press('Tab');await shot('directory-enlarged-keyboard',label('View project'),[viewport[2]]);
    }else{
      const independentApplication=after && who==='out';
      const listingTitle=independentApplication?'Student survey team '+Date.now().toString().slice(-7):fixture.title;
      const listingId=independentApplication?await makeProject(listingTitle,3,'Field researcher'):fixture.id;
      await label('View project').waitFor({state:'attached'});await shot('directory',text('Project opportunities'),after && who==='member'?[[1440,960],[1920,1080],[1024,900],[768,1024],[390,844],[360,800]]:viewport);
      await findProject(listingTitle,listingId);await tap('Filters');
      await shot('directory-filters',text('Clear filters'));await tap('Filters');
      await tap('View project');await shot('project-detail',part(listingTitle),[viewport[0],viewport[2]]); if(after && who==='owner')await shot('team-management',text('Team'));
      if(who==='owner'){
        const before=await edge('owner','projectApplications',{id:fixture.id});
        if(before.rows.filter(a=>a.state==='Pending').length<2){
          const outsider=await edge('out','projectDetail',{id:fixture.id});
          if(outsider.canApply)await edge('out','applyToProject',{...form(fixture.id),preferredRole:'Field researcher'});
        }
        await tap('Manage applicants');await shot('manage-applicants',label('Accept'),[viewport[0],viewport[2]]);
        const result=page().waitForResponse(r=>{try{const op=r.request().postDataJSON();return op?.action==='submitDraft'&&op.data.kind==='projectDecision'&&r.status()===200;}catch{return false;}});
        result.catch(()=>{});await tap('Accept');await tap('Confirm');
        const receipt=await (await result).json();assert.ok(receipt.confirmed);
        const approved=await edge('owner','projectApplications',{id:fixture.id});
        assert.equal(approved.rows.find(a=>a.id===receipt.id)?.state,'Accepted');
        await shot('application-decision',after?part('Accepted'):part('· Accepted'));
        if(approved.rows.some(a=>a.state==='Pending')){
          const rejected=page().waitForResponse(r=>{try{const op=r.request().postDataJSON();return op?.action==='submitDraft'&&op.data.kind==='projectDecision'&&r.status()===200;}catch{return false;}});
          rejected.catch(()=>{});await tap('Reject');await tap('Confirm');assert.ok((await (await rejected).json()).confirmed);
          await shot('creator-rejection',after?part('Rejected'):part('· Rejected'));
        }
      }else if(who==='member'){
        await inspectWorkspace('The first route survey is ready for review.');await shot('private-workspace',label('Send message'),[viewport[0],viewport[2]]);
        if(after) {
          await visible(text(fixture.title));
          await visible(part('· You'));
          const download=page().getByRole('button',{name:/Download PDF/i}).first();
          await shot('protected-attachment',download);
          const bytes=page().waitForResponse(r=>{try{return r.request().postDataJSON()?.action==='projectFileDelivery' && r.status()===200;}catch{return false;}});
          bytes.catch(()=>{});await download.click();
          assert.equal(require('node:crypto').createHash('sha256').update(await (await bytes).body()).digest('hex'),fixture.fileDigest);
          await shot('authorized-retrieval',download);
          console.log('PASSED protected file retrieved through Flutter; SHA-256 matches original PDF');
        }
      }else if(who==='out'){
        await tap('Apply to join');await shot('application-form',label('Submit application'),[viewport[0],viewport[2]]);
        await tap('Preferred role (required)');await tap('Field researcher');
        if(after)await addTerms('Relevant skills',['Surveying']);else await fill('Relevant skills','Surveying');await fill('Relevant experience','Surveyed accessible paths for a class.');
        await fill('Reason for joining','Help verify the accessible route map.');
        const [submitted]=await Promise.all([page().waitForResponse(r=>{
          try{const op=r.request().postDataJSON();return op?.action==='submitDraft' && op.data.kind==='projectApplication';}catch{return false;}
        }),tap('Submit application')]);
        assert.equal(submitted.status(),200);assert.ok((await submitted.json()).confirmed);
        const detail=await edge('out','projectDetail',{id:listingId});assert.equal(detail.application.state,'Pending');
        await shot('pending-application',part('Your application · Pending'));
      }
    }
    }
    assert.equal(overflows,0);fs.writeFileSync(path.join(run,'index.json'),JSON.stringify(index,null,2));
    console.log('PASSED rendered',group,index.length,'captures');
  }catch(e){await page().screenshot({path:path.join(require('node:os').tmpdir(),'camp13-ui-diagnostic-'+who+'.png'),timeout:6000}).catch(()=>{});const markers=await page().evaluate(()=>[...document.querySelectorAll('flt-semantics,[role=textbox]')].flatMap(e=>{const names=['Search projects','Project opportunities','Check your connection','No projects match','Retry','View project','Select project category','Difficulty','Preferred role','Private workspace','Search campus','Home','Projects','Required','Preview project'];const s=[e.getAttribute('aria-label'),e.getAttribute('placeholder'),e.innerText].filter(Boolean).join(' ');return names.filter(n=>s.length<300&&s.includes(n)).map(n=>[n,e.getAttribute('role')||e.tagName,e.getBoundingClientRect().height]);}).slice(-32)).catch(()=>[]);console.log('FAILED rendered',group,checkpoint,e.name,String(e.message).split('\n')[0].replace(/p13-[\w@.-]+/g,'synthetic actor').slice(0,110),JSON.stringify(markers));throw e;}
};
