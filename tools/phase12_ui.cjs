// Production Flutter Web, synthetic session and owned loopback origin from the common launcher.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
module.exports=async({launch,auth,api,key,work,dir,label,input,page,group})=>{
  const f=JSON.parse(fs.readFileSync(path.join(work,'phase12-render.json')));
  const pass=fs.readFileSync(path.join(work,'fixture-password'),'utf8');
  const mode=group.slice(4),run=fs.mkdtempSync(path.join(dir,mode+'-'));
  const index=[],captureFailures=[];let role,step='sign in',overflow=0;
  const token={};
  async function sessionToken(who){
    if(!token[who]) token[who]=(await auth('/auth/v1/token?grant_type=password',{email:who==='admin'?'p03-admin@campconnect.invalid':f[who],password:pass})).access_token;
    return token[who];
  }
  async function edge(who,action,data,status=200){
    await sessionToken(who);
    const r=await fetch(new URL('/functions/v1/campus',api),{method:'POST',redirect:'error',headers:{apikey:key,authorization:'Bearer '+token[who],'content-type':'application/json'},body:JSON.stringify({action,data})});
    assert.equal(r.status,status,step+' '+action+' '+r.status);return r.json();
  }
  async function record(who,id){
    const r=await fetch(new URL('/rest/v1/campus_records?select=id,data&collection=eq.mentorshipRequests&id=eq.'+encodeURIComponent(id),api),{headers:{apikey:key,authorization:'Bearer '+await sessionToken(who)}});
    assert.equal(r.status,200);return (await r.json())[0]?.data;
  }
  const card=async who=>(await edge(who,'listMentors',{mentorId:f.mentorId})).mentors[0];
  async function countOpen(id){
    const pending=await edge('student','mentorshipWorkspace',{group:'Pending'});
    const active=await edge('student','mentorshipWorkspace',{group:'Active'});
    const pairs=[];
    for(const row of [...pending.rows,...active.rows])if((await record('student',row.id)).mentorId===f.mentorId)pairs.push(row.id);
    assert.deepEqual(pairs,[id]);console.log('PASSED exactly one open relationship with the selected mentor');
  }
  const resultFor=(action,kind)=>page().waitForResponse(r=>{
    if(r.request().method()!=='POST'||!r.url().endsWith('/functions/v1/campus'))return false;
    const op=r.request().postDataJSON();return op?.action===action&&(!kind||op.data?.kind===kind);
  });
  const start=async(who,large=false,intercept)=>{role=who;step='sign in '+role;await launch(f[who],large,async p=>{
    p.on('console',m=>{if(/overflowed by .*pixels|EXCEPTION CAUGHT BY WIDGETS LIBRARY/.test(m.text()))overflow++;});
    if(intercept)await intercept(p);
  });};
  const trace=s=>fs.writeFileSync('/tmp/camp12-browser-status.txt',mode+' '+s);
  const match=s=>page().getByText(s,{exact:true}).or(page().getByLabel(s,{exact:true})).first();
  const contains=s=>page().getByText(s,{exact:false}).or(page().getByLabel(s,{exact:false})).first();
  async function position(loc){
    for(let i=0;i<35;i++){
      const v=page().viewportSize();
      const rect=await loc.evaluate(e=>{const r=(e.closest('flt-semantics')||e).getBoundingClientRect();return {y:r.y,h:r.height};},null,{timeout:350}).catch(()=>null);
      if(rect&&rect.h>0&&rect.y>=0&&rect.y+Math.min(rect.h,40)<=v.height)return;
      await page().mouse.move(v.width*.63,v.height*.65);
      await page().mouse.wheel(0,rect?Math.max(-590,Math.min(590,rect.y-v.height*.3)):i===18?-16000:390);
      await page().waitForTimeout(110);
    }
    throw Error('Cannot position '+step);
  }
  async function tap(s,loc){step='open '+s;trace(step);loc=loc??label(s).or(match(s)).first();await position(loc);
    await loc.evaluate(e=>(e.closest('[role="button"],[role="radio"],[role="checkbox"],[role="switch"]')||e).click());}
  async function capture(name,marker,sizes=[[1440,960]]){
    step='capture '+name;trace(step);
    for(const [w,h] of sizes){
      await page().setViewportSize({width:w,height:h});await page().waitForTimeout(350);
      await position(marker);await page().waitForTimeout(250);
      const file=name+'-'+w+'.png';
      try{await page().screenshot({path:path.join(run,file),timeout:10000});}
      catch(e){captureFailures.push(file);console.log('FAILED screenshot',file,e.name);continue;}
      index.push({scenario:name,role,viewport:w+'×'+h,file});
    }
    await page().setViewportSize({width:1440,height:960});await page().waitForTimeout(350);
    console.log('Captured',name);fs.writeFileSync(path.join(run,'index.json'),JSON.stringify(index,null,2));
  }
  async function directory(){await tap('Mentorship');await contains('Search mentors').waitFor({state:'attached'});}
  const payload={mentorId:f.mentorId,categoryId:f.category,subject:'Campus capstone portfolio',purpose:'Prepare a portfolio for internship interviews.',guidance:'Review how I explain design decisions.'};
  async function clearPending(who,mentor=f.mentorId){
    for(const group of ['Pending','Active']){
      const rows=(await edge(who,'mentorshipWorkspace',{group})).rows;
      for(const row of rows){
        const r=await fetch(new URL('/rest/v1/campus_records?select=data&collection=eq.mentorshipRequests&id=eq.'+row.id,api),{headers:{apikey:key,authorization:'Bearer '+token[who]}});
        assert.equal(r.status,200);const [rec]=await r.json();
        if(rec.data.mentorId===mentor)await edge(who,'respondMentorship',{id:row.id,action:group==='Pending'?'cancel':'complete',revision:rec.data.revision});
      }
    }
  }
  async function selectMentor(name){
    step='filter mentor directory';trace(step);
    const term=name==='Areeba Khan'&&f.mentorSearch?f.mentorSearch:name;
    const search=page().getByRole('textbox',{name:/Search mentors/i}).first();
    const viewport=page().viewportSize();
    await page().mouse.move(viewport.width*.62,viewport.height*.55);
    await page().mouse.wheel(0,-16000);
    await position(search);
    const response=page().waitForResponse(r=>{
      if(r.request().method()!=='POST'||!r.url().endsWith('/functions/v1/campus'))return false;
      const op=r.request().postDataJSON();
      return op?.action==='listMentors'&&op?.data?.term===term&&r.status()===200;
    });
    // A pending response must not terminate the runner while a Flutter field
    // is mounting. Its original failure still propagates when awaited below.
    response.catch(()=>{});
    await writeField('Search mentors',term);
    const filtered=await (await response).json();
    if(name==='Areeba Khan'&&f.mentorSearch){
      assert.deepEqual(filtered.mentors.map(m=>m.id),[f.mentorId],'One mentor matches the professional search');
      // Flutter can merge the card's professional and academic text in semantics.
      // The unique company and single filtered server ID identify this fixture.
      await contains('Data Engineer · '+f.mentorSearch).waitFor({state:'attached'});
    }
    const profiles=page().getByRole('button',{name:'View profile',exact:true});
    await profiles.first().waitFor({state:'visible'});
    await profiles.nth(1).waitFor({state:'detached'});
    await contains(name).waitFor({state:'attached'});

  }
  async function workspace(who){await directory();await tap(who==='mentor'?'Incoming mentorships':'My mentorships');}
  async function review(action,id,state){
    await tap(action);
    const back=page().getByRole('button',{name:'Go back',exact:true});
    await back.waitFor({state:'visible'});
    const confirm=page().getByRole('button',{name:action,exact:true}).last();
    const response=resultFor('submitDraft','mentorshipDecision');
    await confirm.evaluate(e=>e.click());
    const reply=await response;assert.equal(reply.status(),200);assert.equal((await reply.json()).id,id);
    assert.equal((await record(role,id)).status,state);console.log('PASSED browser-confirmed transition',state);
    await back.waitFor({state:'detached'});
  }
  async function writeField(name,value){
    const field=page().getByRole('textbox',{name:new RegExp(name,'i')}).first();
    await position(field);await field.click();
    // Flutter installs its editable element on the frame after the semantic tap.
    await page().waitForFunction(()=>document.activeElement?.matches('textarea,input'));
    await page().waitForTimeout(140);
    await page().keyboard.press('ControlOrMeta+a');
    await page().keyboard.type(value);
    await page().waitForFunction(v=>document.activeElement?.value===v,value,{timeout:5000});
  }
  async function fillRequest(){
    await tap('Select mentorship category');
    await input('Search options','mentorship');
    const choice=page().getByRole('button',{name:/Test · mentorship/}).or(match('Test · mentorship')).first();
    await position(choice);
    await choice.click();
    await page().getByRole('textbox',{name:/Search options/}).waitFor({state:'detached'});
    for(const [field,text] of [['Subject',payload.subject],['Purpose',payload.purpose],['Expected guidance',payload.guidance]]){
      step='enter '+field;trace(step);await writeField(field,text);
    }
  }
  async function reload(){
    await page().reload();const enable=page().locator('flt-semantics-placeholder');
    await enable.waitFor({state:'attached'});await enable.evaluate(e=>e.click());
  }
  try{
    if(mode==='directory'){
      await edge('second','setMentorshipAvailability',{available:false});
      await start('student');await capture('student-home',contains('active'),[[1440,960]]);
      await directory();await label('View profile').waitFor({state:'attached'});await capture('mentor-directory',contains('Available only'),[[1440,960],[320,780],[360,800],[390,844],[768,1024]]);
      await input('Search mentors','Usman Tariq');await capture('unavailable-mentor',contains('Unavailable for new requests'));
      await selectMentor('Areeba Khan');await tap('Filters');await capture('mentor-filters',contains('Select mentorship category'));
      await tap('Filters');await tap('View profile');await capture('mentor-profile',contains('Available for mentorship'));
      await start('student',true);
      const rail=page().getByRole('tab',{name:/Mentorship/i})
        .or(page().getByRole('button',{name:/Mentorship/i}))
        .or(page().getByLabel(/Mentorship/i)).first();
      await rail.waitFor({state:'attached'});
      await rail.click();
      await contains('Search mentors').waitFor({state:'attached'});
      await label('View profile').waitFor({state:'attached'});await capture('large-text-directory',contains('Available only'),[[390,844],[1440,960]]);
    }else if(mode==='policy'){
      for(const [who,reason] of [['cap','pendingLimit'],['cooling','cooldown']]){
        await start(who);await directory();await selectMentor('Areeba Khan');
        const m=await card(who);
        assert.equal(m.requestRestriction,reason);assert.equal(m.canRequest,false);
        await capture(reason,contains(m.restrictionMessage),[[1440,900],[390,844]]);
        assert.equal(await label('Request mentorship').count(),0);
      }
    }else if(mode==='biography'){
      const initial=await edge('mentor','personalProfile',{});
      assert.equal(initial.bio,f.bioMarker);assert.equal(initial.showBio,false);
      async function readAbout(){
        const p=page(),heading=match('About');
        await position(heading);
        const bounds=await heading.evaluate(e=>(e.closest('flt-semantics')||e).getBoundingClientRect().toJSON());
        // Focus the selectable line immediately below its heading. Flutter exposes
        // its editable value only after focus in the Chromium canvas renderer.
        await p.context().grantPermissions(['clipboard-read','clipboard-write'],{origin:new URL(p.url()).origin});
        await p.evaluate(()=>navigator.clipboard.writeText(''));
        await p.mouse.click(bounds.x+12,bounds.bottom+12);
        await p.keyboard.press('ControlOrMeta+a');
        await p.keyboard.press('ControlOrMeta+c');
        await p.waitForFunction(async marker=>(await navigator.clipboard.readText())===marker,f.bioMarker,{timeout:6000});
        await p.evaluate(()=>navigator.clipboard.writeText(''));
        await p.keyboard.press('ArrowRight');
      }
      async function visibility(showBio){
        const owner=await edge('mentor','personalProfile',{});
        await edge('mentor','saveProfile',{revision:owner.revision,showBio});
      }
      try {
        for(const visible of [true,false]){
          await visibility(visible);
          await start('outsider');await directory();await selectMentor('Areeba Khan');
          assert.equal((await card('outsider')).bio,visible?f.bioMarker:'');
          const expected=visible?'visible':'hidden';
          const marker=contains(f.bioMarker);
          await marker.waitFor({state:visible?'attached':'detached'});
          await capture('bio-directory-'+expected,contains('Data Engineer · '+f.mentorSearch));
          const profileRead=page().waitForResponse(r=>{
            const url=new URL(r.url());
            return r.request().method()==='GET'&&url.pathname==='/rest/v1/campus_records'&&
              url.searchParams.get('collection')==='eq.profiles'&&url.searchParams.get('id')==='eq.'+f.mentorId;
          });
          profileRead.catch(()=>{});
          await tap('View profile');
          const delivered=await profileRead;
          assert.equal(delivered.status(),200);
          const body=await delivered.json(),row=Array.isArray(body)?body[0]:body;
          assert.ok(row?.data);
          assert.equal(row.data.bio??'',visible?f.bioMarker:'');
          await contains('Member profile').waitFor({state:'attached'});
          const profileSection=contains(visible?'About':'Education');
          await position(profileSection);
          if(!visible) {
            assert.equal(await contains('About').count(),0);
            await marker.waitFor({state:'detached'});
          }
          if(visible)await readAbout();
          await capture('bio-profile-'+expected,profileSection);
        }
        assert.equal((await edge('mentor','personalProfile',{})).bio,f.bioMarker);
        await start('mentor');await tap('Profile');
        await readAbout();
        const outsider=await edge('outsider','personalProfile',{});
        const next=await auth('/auth/v1/token?grant_type=password',{email:f.outsider,password:pass});
        await page().evaluate(session=>{
          const channel=new BroadcastChannel('sb-127-auth-token');
          channel.postMessage({event:'SIGNED_IN',session});channel.close();
        },next);
        await page().waitForFunction(id=>JSON.parse(localStorage.getItem('sb-127-auth-token')||'{}').user?.id===id,next.user.id);
        await contains('Areeba Khan').waitFor({state:'detached'});
        await contains('Campus feed').or(match('Welcome back')).or(contains(outsider.name)).first().waitFor({state:'attached'});
        await contains(f.bioMarker).waitFor({state:'detached'});
        assert.equal((await card('outsider')).bio,'');
        console.log('PASSED the same tab removes the owner-only biography when its authenticated account changes');
        console.log('PASSED owner retains private biography and unrelated viewer receives positive and negative directory and profile controls');
      }finally{if((await edge('mentor','personalProfile',{})).showBio)await visibility(false);}
    }else if(mode==='form'){
      await clearPending('student');await start('student');await directory();await selectMentor('Areeba Khan');
      await tap('View profile');await tap('Request mentorship');await capture('structured-request',contains('Your request to Areeba Khan'),[[390,844]]);
      await tap('Send request');await capture('required-fields',contains('Enter purpose.'));
      await fillRequest();
      const sent=resultFor('submitDraft','mentorship');
      await tap('Send request');
      const response=await sent;assert.equal(response.status(),200);
      assert.equal(response.request().postDataJSON().data.payload.mentorId,f.mentorId,'Selected mentor received F08');
      const receipt=await response.json();assert.ok(receipt.confirmed&&receipt.id);
      await contains('Request sent.').waitFor({state:'attached',timeout:18000});
      await capture('submission-confirmation',contains('Request sent.'),[[1440,960]]);
      await countOpen(receipt.id);assert.equal((await card('student')).relationshipId,receipt.id);
      await capture('profile-pending-action',match('View my request'));
      assert.equal(await label('Request mentorship').count(),0);
      await tap('Back');await capture('duplicate-prevention',match('View my request'),[[390,844]]);
      assert.equal(await label('Request mentorship').count(),0);
      await tap('My mentorships');await capture('student-pending',contains(payload.subject));
      await tap(payload.subject,contains(payload.subject));await capture('pending-detail',contains('Cancel request'));
      await reload();await directory();await selectMentor('Areeba Khan');await tap('View my request');
      await match('Cancel request').waitFor({state:'attached'});
      await edge('student','requestMentorship',payload,409);await countOpen(receipt.id);
      console.log('PASSED original receipt, pending actions on profile and directory, reload and duplicate rejection');
      await review('Cancel request',receipt.id,'Cancelled');await capture('student-cancellation',contains('Cancelled'));
    }else if(mode==='lifecycle'){
      await clearPending('student');
      const request=await edge('student','requestMentorship',payload);
      await start('mentor');await capture('alumni-home',contains('incoming'),[[1440,960]]);
      await workspace('mentor');await contains('Add mentorship topic').waitFor({state:'attached'});
      await contains(payload.subject).waitFor({state:'attached'});
      await capture('alumni-settings',contains('Available for new requests'));await capture('incoming-requests',contains(payload.subject));
      await tap(payload.subject,contains(payload.subject));await match('Expected guidance').waitFor({state:'attached'});
      const incoming=await record('mentor',request.id);assert.equal(incoming.purpose,payload.purpose);assert.equal(incoming.guidance,payload.guidance);
      await review('Accept request',request.id,'Accepted');await capture('active-mentorship',contains('Complete mentorship'),[[390,844]]);
      assert.equal((await record('student',request.id)).status,'Accepted');
      await review('End mentorship',request.id,'Ended');assert.equal((await edge('student','mentorshipContact',{peerId:f.mentorId})).allowed,true);
      await capture('ended-history',contains('Ended'));
      assert.equal((await edge('mentor','mentorshipWorkspace',{group:'History'})).rows.some(r=>r.id===request.id),true);
    }else if(mode==='history'){
      await clearPending('student');
      const prior=(await edge('student','mentorshipWorkspace',{group:'History'})).rows.find(r=>r.status==='Ended');
      assert.ok(prior);const original=await record('student',prior.id);
      const fresh=await edge('student','requestMentorship',payload);assert.notEqual(prior.id,fresh.id);
      await edge('mentor','respondMentorship',{id:fresh.id,revision:1,action:'accept'});
      await start('student');await workspace('student');await tap('Active');await capture('student-active',contains(payload.subject));
      await tap(payload.subject,contains(payload.subject));await review('Complete mentorship',fresh.id,'Completed');
      assert.equal((await edge('student','mentorshipContact',{peerId:f.mentorId})).allowed,true);
      assert.ok((await card('student')).canRequest);assert.deepEqual(await record('student',prior.id),original);
      await capture('completed-mentorship',contains('Completed'));
      await tap('Back');await tap('Completed');await capture('student-history',contains(payload.subject));
    }else if(mode==='reject'){
      // Preserve earlier rejected rows and their cooldown when repeating this workflow.
      let recipient=f.mentorId;
      if(!(await card('outsider')).canRequest){
        const previous=(await edge('outsider','listMentors',{term:'Sahiwal Research Studio',limit:50})).mentors;
        const eligible=previous.find(m=>m.name==='Areeba Khan'&&m.canRequest&&m.id!==f.secondId);
        assert.ok(eligible,'An eligible synthetic mentor is required for a fresh rejection');
        recipient=eligible.id; f.mentor='p12-'+recipient+'@campconnect.invalid';
      }
      assert.equal((await edge('outsider','mentorshipContact',{peerId:recipient})).allowed,false);
      const other=await edge('outsider','requestMentorship',{...payload,mentorId:recipient,subject:'Project planning feedback'});
      await start('mentor');await workspace('mentor');await tap('Project planning feedback',contains('Project planning feedback'));await review('Reject request',other.id,'Rejected');
      assert.equal((await record('outsider',other.id)).status,'Rejected');
      assert.equal((await edge('outsider','mentorshipContact',{peerId:recipient})).allowed,false);
      const independent=await edge('outsider','openConversation',{peerId:f.secondId});
      await edge('outsider','sendMessage',{id:independent.id,content:'Thank you for the earlier introduction.',operationId:require('node:crypto').randomUUID()});
      await capture('rejected-request',contains('Rejected'));console.log('PASSED rejection, no mentorship grant, independent conversation preserved');
    }else if(mode==='access'){
      await clearPending('student');await edge('mentor','setMentorshipAvailability',{available:true});
      const item=await edge('student','requestMentorship',{...payload,subject:'Recovering a mentorship decision'});
      let socket,disconnected=false;
      await start('student',false,async p=>p.routeWebSocket('**/realtime/v1/websocket*',ws=>{
        if(disconnected){ws.close({code:1012,reason:'Synthetic offline interval'});return;}socket=ws;ws.connectToServer();
      }));
      await workspace('student');await tap('Recovering a mentorship decision',contains('Recovering a mentorship decision'));
      await contains('Cancel request').waitFor({state:'attached'});assert.ok(socket);
      for(const who of ['student','mentor'])assert.equal((await record(who,item.id)).purpose,payload.purpose);
      for(const who of ['outsider','admin'])assert.equal(await record(who,item.id),undefined);
      disconnected=true;socket.close({code:1012,reason:'Synthetic missed event'});
      await edge('mentor','respondMentorship',{id:item.id,revision:1,action:'accept'});
      await contains('Complete mentorship').waitFor({state:'attached',timeout:85000});
      disconnected=false;await capture('recovered-lifecycle',contains('Complete mentorship'));
      const switched=await auth('/auth/v1/token?grant_type=password',{email:f.outsider,password:pass});
      await page().evaluate(session=>{const c=new BroadcastChannel('sb-127-auth-token');c.postMessage({event:'SIGNED_IN',session});c.close();},switched);
      await page().waitForFunction(()=>!document.body.innerText.includes('Recovering a mentorship decision')&&
        ![...document.querySelectorAll('[aria-label]')].some(e=>(e.getAttribute('aria-label')||'').includes('Recovering a mentorship decision')));
      await contains('Recovering a mentorship decision').waitFor({state:'detached'});
      role='outsider';
      const unavailable=contains('This mentorship is unavailable to this account.');
      await page().waitForFunction(id=>JSON.parse(localStorage.getItem('sb-127-auth-token')||'{}').user?.id===id,switched.user.id);
      const switchedScreen=unavailable.or(match('Welcome back')).or(contains('Campus feed')).first();
      await capture('account-switch',switchedScreen);
      console.log('PASSED missed invalidation, authorized participant reads, outsider and Admin isolation, account switch');
      await edge('mentor','respondMentorship',{id:item.id,revision:2,action:'complete'});
    }else if(mode==='notification'){
      await start('mentor');const bell=page().getByRole('button',{name:/Notifications/}).first();await tap('Notifications',bell);
      const notice=contains('New mentorship request');await tap('New mentorship request',notice);
      await capture('notification-destination',contains('Mentorship details'));
    }else if(mode==='unavailable'){
      await clearPending('student');const pending=await edge('student','requestMentorship',payload);
      await start('mentor');await workspace('mentor');
      async function change(){
        const toggle=page().getByRole('switch',{name:/Available for new requests/i}).or(contains('Available for new requests')).first();
        const saved=resultFor('setMentorshipAvailability');await tap('Available for new requests',toggle);
        assert.equal((await saved).status(),200);
      }
      await change();assert.equal((await card('student')).available,false);
      assert.equal((await record('student',pending.id)).status,'Pending');
      await edge('student','requestMentorship',payload,409);
      await edge('mentor','respondMentorship',{id:pending.id,revision:1,action:'accept'});
      assert.equal((await record('student',pending.id)).status,'Accepted');
      await start('student');await directory();await selectMentor('Areeba Khan');
      await capture('paused-directory',contains('Unavailable for new requests'));
      await tap('View profile');await capture('paused-profile',match('View mentorship'),[[390,844]]);
      await edge('student','respondMentorship',{id:pending.id,revision:2,action:'complete'});
      assert.equal((await card('student')).canRequest,false);
      await start('mentor');await workspace('mentor');await change();assert.ok((await card('student')).canRequest);
      console.log('PASSED paused availability preserves pending and accepted, re-enabling restores eligibility');
    }else if(mode==='denied'){
      await start('outsider');
      await tap('Notifications',page().getByRole('button',{name:/Notifications/}).first());
      await tap('Archived mentorship update',contains('Archived mentorship update'));
      await capture('unavailable-relationship',contains('This item was removed or you no longer have access.'));
    }else if(mode==='revoked'){
      await clearPending('student');const pending=await edge('student','requestMentorship',{...payload,subject:'Reviewing a portfolio plan'});
      await start('student');await workspace('student');await tap('Reviewing a portfolio plan',contains('Reviewing a portfolio plan'));
      await match('Cancel request').waitFor({state:'attached'});
      const bearer=await page().evaluate(()=>JSON.parse(localStorage.getItem('sb-127-auth-token')).access_token);
      const hdr={apikey:key,authorization:'Bearer '+bearer,'content-type':'application/json'};
      const signout=await fetch(new URL('/auth/v1/logout?scope=local',api),{method:'POST',headers:hdr});
      assert.equal(signout.status,204);
      const read=await fetch(new URL('/functions/v1/campus',api),{method:'POST',headers:hdr,body:JSON.stringify({action:'mentorshipWorkspace',data:{}})});
      assert.ok([401,403].includes(read.status));
      const privateRow=await fetch(new URL('/rest/v1/campus_records?select=id&collection=eq.mentorshipRequests&id=eq.'+pending.id,api),{headers:hdr});
      if(privateRow.status===200)assert.deepEqual(await privateRow.json(),[]);
      else assert.ok([401,403].includes(privateRow.status));
      assert.equal((await record('mentor',pending.id)).status,'Pending');
      console.log('PASSED signed-out session denied Edge and private REST data, other participant retains access');
      await tap('Refresh details');await match('Cancel request').waitFor({state:'detached'});
      await contains('Reviewing a portfolio plan').waitFor({state:'detached'});
      await capture('revoked-relationship',contains('This mentorship is unavailable to this account.'));
      await edge('student','respondMentorship',{id:pending.id,revision:1,action:'cancel'});
      console.log('PASSED revoked browser session denied, private detail removed');
    }else if(mode==='recovery'){
      await clearPending('student');let committed,frozen,hold=true,submits=0;
      await start('student',false,async p=>p.route('**/functions/v1/campus',async route=>{
        const req=route.request();
        if(req.method()!=='POST')return route.fallback();
        const op=req.postDataJSON();
        if(op.data?.kind!=='mentorship')return route.fallback();
        if(op.action==='submitDraft'){
          trace('observed real F08 submit');submits++;frozen=op.data;
          const upstream=await route.fetch();assert.equal(upstream.status(),200);
          committed=await upstream.json();assert.ok(committed.confirmed&&committed.id);
          console.log('PASSED real server committed before synthetic acknowledgement loss');
          return route.abort('failed');
        }
        if(op.action==='resolveDraft'&&committed){
          assert.deepEqual(op.data,frozen,'Original operation, owner, epoch and input');
          if(hold)return route.abort('failed');
        }
        return route.fallback();
      }));
      await directory();await selectMentor('Areeba Khan');await tap('Request mentorship');await fillRequest();
      await tap('Save draft');await contains('Draft saved on this device.').waitFor({state:'attached'});
      await reload();await workspace('student');await tap('Resume request to Areeba Khan');
      // The route appears before SQLite has restored the fields and enabled submission.
      await contains('Test · mentorship').waitFor({state:'attached'});
      const restoredSubmit=page().getByRole('button',{name:'Send request',exact:true,disabled:false});
      await restoredSubmit.waitFor({state:'visible'});
      await tap('Send request',restoredSubmit);
      await match('Check original submission').waitFor({state:'attached',timeout:40000});
      await countOpen(committed.id);assert.deepEqual(frozen.payload,payload);
      await edge('outsider','resolveDraft',frozen,403);
      assert.equal(await record('outsider',committed.id),undefined);
      console.log('PASSED second account denied frozen operation and committed details while owner was recovering');
      await capture('unconfirmed-submission',match('Check original submission'),[[390,844]]);
      hold=false;const recovered=resultFor('resolveDraft','mentorship');await tap('Check original submission');
      const ack=await recovered;assert.equal(ack.status(),200);assert.deepEqual(await ack.json(),committed);
      await contains('Request sent.').waitFor({state:'attached'});assert.equal(submits,1);
      await countOpen(committed.id);
      await capture('recovered-request',contains('Request sent.'));
      assert.equal(await record('outsider',committed.id),undefined);
      await edge('student','respondMentorship',{id:committed.id,revision:1,action:'cancel'});
      console.log('PASSED persisted F08, lost acknowledgement, original frozen operation, confirmed receipt and one commit');
    }else if(mode==='retry'){
      let fail=true;
      await start('student',false,async p=>p.route('**/functions/v1/campus',async r=>{
        if(fail&&r.request().method()==='POST'&&r.request().postDataJSON()?.action==='listMentors')
          return r.fulfill({status:503,contentType:'application/json',headers:{'access-control-allow-origin':'*'},body:'{"code":"unavailable"}'});
        return r.fallback();}));
      await directory();await capture('temporary-directory-failure',contains('Mentorship is unavailable.'));
      fail=false;await tap('Retry');await capture('recovered-directory',contains('View profile'));
    }else{throw Error('Unknown mentorship workflow '+mode);}
    assert.equal(overflow,0,'Flutter layout errors');assert.deepEqual(captureFailures,[],'Required captures');
    fs.writeFileSync(path.join(run,'passed.json'),JSON.stringify({mode,captures:index.length}));
  }catch(e){console.error('FAILED browser checkpoint',step,e.name,String(e.message).split('\n')[0].slice(0,140));
    console.error('FAILED runner location',e.stack?.match(/phase12_ui\.cjs:\d+/)?.[0]??'launcher');
    if(page())await page().screenshot({path:'/tmp/camp12-'+mode+'-diagnostic.png',timeout:8000}).catch(()=>{});
    throw e;}
};
