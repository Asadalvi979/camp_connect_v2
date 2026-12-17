// Production Flutter entry and independent live Auth sessions on the guarded
// stack. Persist a capture only after its scenario assertion succeeds.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
module.exports=async function({group,launch,label,input,auth,password,api,key,work,dir,page,browser}){
 const fixture=JSON.parse(fs.readFileSync(path.join(work,group==='p14-files'?'phase14-file-review.json':'phase14-review.json')));
 const role=['p14-empty','p14-denial'].includes(group)?'fresh':group==='p14-outgoing'?'requestActor':'sender';
 const out=fs.mkdtempSync(path.join(dir,group+'-')),entries=[];
 const digest=bytes=>crypto.createHash('sha256').update(bytes).digest('hex');
 const source=digest(fs.readFileSync('build/phase14-web/main.dart.js'));
 let state='launch',broadcasts=0,overflow=false,failedRequests=[],personalTopic;
 await launch(fixture[role],group==='p14-large',async p=>{
   p.on('response',response=>{if(response.status()>=400){const url=new URL(response.url());failedRequests.push([url.pathname.split('/').slice(-1)[0].slice(0,35),response.status()]);}});
   p.on('console',m=>{if(m.text().includes('A RenderFlex overflowed'))overflow=true;});
   p.on('websocket',s=>s.on('framereceived',({payload})=>{
     try {
       // Flutter's Realtime library also receives the binary Broadcast frame.
       if(Buffer.isBuffer(payload)&&payload.length>=5&&payload[0]===4){
         const topicEnd=5+payload[1],eventEnd=topicEnd+payload[2];
         if(eventEnd<=payload.length&&payload.toString('utf8',5,topicEnd)===personalTopic&&
            payload.toString('utf8',topicEnd,eventEnd)==='changed')broadcasts++;
         return;
       }
       const frame=JSON.parse(String(payload));
       const topic=Array.isArray(frame)?frame[2]:frame.topic;
       const event=Array.isArray(frame)?frame[3]:frame.event;
       const body=Array.isArray(frame)?frame[4]:frame.payload;
       if(topic===personalTopic&&event==='broadcast'&&body?.event==='changed')broadcasts++;
     } catch { /* Non-JSON control frame. */ }
   }));
 });
 const p=page();p.setDefaultTimeout(22000);
 personalTopic='realtime:campus-user-'+await p.evaluate(()=>JSON.parse(localStorage.getItem('sb-127-auth-token')).user.id);
 if(group==='p14-large') assert.ok(await p.evaluate(()=>parseFloat(getComputedStyle(document.documentElement).fontSize)>=32));
 const part=text=>{
   const value=JSON.stringify(text);
   return p.getByText(text,{exact:false}).or(p.getByLabel(text,{exact:false})).or(p.locator('[aria-valuetext*='+value+'],[value*='+value+']')).first();
 };
 const btn=text=>p.getByRole('button',{name:text}).first();
 async function tap(loc){await loc.waitFor({state:'attached'});await loc.evaluate(el=>(el.closest('[role=button],[role=menuitem]')||el).click());}
 async function capture(name,marker,width,height){
   state=name;await p.setViewportSize({width,height});
   await marker.waitFor({state:'attached'});
   if(width>=1100&&['enlarged-conversation','private-conversation'].includes(name)){
     await part('Sana Mir').or(part('Mariam Zahid')).first().waitFor({state:'attached'});
   }
   await p.waitForTimeout(500);await marker.waitFor({state:'visible'});
   assert.ok(!overflow,'Flutter reported overflow in '+name);
   const file=name+'-'+width+'.png';await p.screenshot({path:path.join(out,file)});
   entries.push({scenario:name,role:role==='requestActor'?'Alumni':'Student',viewport:[width,height],file,sha256:digest(fs.readFileSync(path.join(out,file))),webSha256:source,
     assertion:'Production entry exposed the expected '+name+' control or content after the live operation.'});
   fs.writeFileSync(path.join(out,'index.json'),JSON.stringify(entries,null,2));console.log('PASSED rendered '+name+' '+width);
 }
 async function inbox(){
   state='open Inbox';
   await tap(p.getByRole('button',{name:/Messages/i}).or(label('Messages')).or(p.getByLabel(/Messages/i)).first());
   await label('Inbox').waitFor({state:'attached'});
 }
 async function thread(name){state='open '+name;await tap(part(name));await btn(/Conversation actions/).waitFor({state:'attached'});}
 try{
   if(group==='p14-denial'){
     await tap(btn(/^Notifications/));await tap(part('Earlier conversation update'));
     await capture('unauthorized-conversation-denial',part('This item was removed or you no longer have access.'),390,844);
     assert.equal(await part('Here is the poster for our review.').count(),0);return;
   }
   await inbox();
   if(group==='p14-empty'){
     await capture('empty-inbox',part('Your inbox is empty'),390,844);await tap(label('New message'));
     await part('Choose a recipient').waitFor({state:'visible'});
     await capture('choose-recipient',part('Student ·').or(part('Alumni ·')).first(),390,844);return;
   }
   if(group==='p14-outgoing'){
     await thread('Amina Qureshi');await capture('outgoing-pending',part('Withdraw request'),390,844);
     assert.equal(await btn(/^Send message/).count(),0);console.log('PASSED pending introduction suppresses the composer');return;
   }
   if(group==='p14-requests'){
     await tap(label('Requests'));await thread('Hira Shah');
     await capture('incoming-request',part('Accept request'),390,844);
     await tap(label('Accept request'));await capture('accepted-request',part('No messages yet'),390,844);
     await tap(btn(/^Back/));await thread('Ali Zaman');await tap(label('Reject request'));
     await capture('rejected-request',part('Rejected'),390,844);return;
   }
   await capture('inbox',part('Omar Raza'),1440,900);await capture('inbox',part('Omar Raza'),390,844);
   if(group==='p14-deletion'){
     // This thread has only one older, expired message and one current sender message.
     await thread('Mariam Zahid');
     const token=await p.evaluate(()=>JSON.parse(localStorage.getItem('sb-127-auth-token')).access_token);
     async function own(action,data){
       const response=await fetch(new URL('/functions/v1/campus',api),{method:'POST',headers:{apikey:key,Authorization:'Bearer '+token,'Content-Type':'application/json'},body:JSON.stringify({action,data})});
       assert.equal(response.status,200,action+' HTTP '+response.status);return response.json();
     }
     const page=await own('listDirectConversations',{term:'Mariam Zahid'});assert.equal(page.rows.length,1);
     const id=page.rows[0].id, text='I have reserved the seminar room for section '+String(Date.now()).slice(-6)+'.';
     const message=await own('sendMessage',{id,content:text,operationId:crypto.randomUUID()});
     await part(text).waitFor({state:'visible'});
     async function openMenu(action){
       const buttons=p.getByRole('button',{name:/Message options/});
       const count=await buttons.count();
       for(let i=0;i<count;i++){
         await tap(buttons.nth(i));await part('Delete for me').waitFor({state:'visible'});
         // Only the newly sent message is deletable by everyone. A tombstone has no Reply.
         const target=action==='everyone' ? await part('Delete for everyone').count()>0 : await part('Reply').count()===0;
         if(target)return;
         await p.keyboard.press('Escape');await part('Delete for me').waitFor({state:'detached'});
       }
       throw Error('Expected message menu unavailable');
     }
     await openMenu('everyone');await tap(part('Delete for everyone'));
     await capture('confirm-delete-for-everyone',part('removed from this conversation'),390,844);
     await tap(label('Confirm'));await part('Message deleted').waitFor({state:'visible'});
     const removed=(await own('directHistory',{id})).rows.find(r=>r.id===message.id);
     assert.ok(removed?.removed&&removed.body===null&&!removed.files.length);
     await capture('deleted-for-everyone',part('Message deleted'),390,844);
     await openMenu('me');await tap(part('Delete for me'));
     await capture('confirm-delete-for-me',part('from your own devices'),390,844);
     await tap(label('Confirm'));await part('Message deleted').waitFor({state:'detached'});
     assert.ok(!(await own('directHistory',{id})).rows.some(r=>r.id===message.id));
     console.log('PASSED matching authoritative tombstone and account hide after both confirmations');return;
   }
   if(group==='p14-expiry'){
     await thread('Mariam Zahid');await part('We finished the literature review last week.').waitFor({state:'attached'});
     await tap(btn(/Message options/));await part('Delete for me').waitFor({state:'attached'});
     assert.equal(await part('Delete for everyone').count(),0);
     await capture('expired-sender-deletion-window',part('Delete for me'),390,844);return;
   }
   if(group==='p14-inbox-update'){
     const peer=await auth('/auth/v1/token?grant_type=password',{email:fixture.recipient,password});
     const text='The reading group meets in the library at noon.';
     const before=broadcasts,started=Date.now();
     const send=await fetch(new URL('/functions/v1/campus',api),{method:'POST',headers:{apikey:key,Authorization:'Bearer '+peer.access_token,'Content-Type':'application/json'},body:JSON.stringify({action:'sendMessage',data:{id:fixture.id,operationId:crypto.randomUUID(),content:text}})});
     assert.equal(send.status,200);await send.body.cancel();
     await part(text).waitFor({state:'attached',timeout:15000});assert.ok(broadcasts>before);
     await capture('live-conversation-list-update',part(text),390,844);
     console.log('PASSED incoming inbox preview '+(Date.now()-started)+' ms');return;
   }
   if(group==='p14-layout'){
     await tap(label('Unread'));await part('Sana Mir').waitFor({state:'attached'});
     await capture('multiple-unread-conversations',part('Omar Raza'),390,844);
     await tap(label('All'));
     const field=p.getByRole('textbox',{name:/Search conversations/}).first();await field.click();await p.keyboard.insertText('Sana');
     await part('Omar Raza').waitFor({state:'detached'});await capture('conversation-search',part('Sana Mir'),390,844);
     await thread('Sana Mir');await capture('mentorship-conversation',btn(/Conversation actions/),390,844);
     await tap(btn(/Message options/));await tap(part('Report message'));
     await tap(part('Include this message text as evidence'));
     await capture('report-selected-evidence',part('Let us review the research question'),390,844);
     await tap(label('Cancel'));
     await tap(btn(/^Back/));await field.click();await p.keyboard.press('ControlOrMeta+a');await p.keyboard.press('Backspace');
   }
   await thread('Omar Raza');
   const initial=part('Here is the poster for our review.');
   if(['p14-layout','p14-large','p14-pdf'].includes(group)){
     await capture('private-conversation',part('Research poster.pdf'),390,844);
   }
   if(group==='p14-pdf'){
     await tap(btn(/^Preview/));
     const viewer=p.frameLocator('iframe[title="Protected PDF preview"]');
     await viewer.locator('#status').filter({hasText:'Page 1 of 1'}).waitFor({state:'visible',timeout:30000});
     assert.ok(await viewer.locator('#page').evaluate(canvas=>canvas.width>0&&canvas.height>0));
     assert.ok((await viewer.locator('#words').textContent()).includes('CampConnect'));
     await capture('authenticated-pdf-preview',viewer.locator('#page'),390,844);
     return;
   }
   if(['p14-recovery','p14-account','p14-restart','p14-evidence'].includes(group)){
     const session=await auth('/auth/v1/token?grant_type=password',{email:fixture.recipient,password});
     const endpoint=new URL('/functions/v1/campus',api).href;
     const peerAction=async(action,data)=>{
       const r=await fetch(endpoint,{method:'POST',headers:{apikey:key,Authorization:'Bearer '+session.access_token,'Content-Type':'application/json'},body:JSON.stringify({action,data}),signal:AbortSignal.timeout(30000)});
       assert.equal(r.status,200,action+' HTTP '+r.status);return r.json();
     };
     const send=text=>peerAction('sendMessage',{id:fixture.id,content:text,operationId:crypto.randomUUID()});
     const change=async(field,value)=>{await field.click();await p.waitForFunction(()=>document.activeElement?.matches('input,textarea'));await p.keyboard.press('ControlOrMeta+a');await p.keyboard.insertText(value);await p.waitForFunction(v=>document.activeElement?.value===v,value);};
     if(group==='p14-account'){
       // Delay a real read while the first user leaves the thread and signs out.
       const marker='The compact shelving plan is ready for section '+String(Date.now()).slice(-4)+'.';
       let holding=false,release;
       const gate=new Promise(done=>release=done);
       await p.route('**/functions/v1/campus',async route=>{
         let op;try{op=route.request().postDataJSON();}catch{}
         if(op?.action!=='directHistory'||holding)return route.fallback();
         const response=await route.fetch();
         if(response.ok()&&(await response.json()).rows.some(row=>row.body===marker)){holding=true;await gate;}
         await route.fulfill({response}).catch(()=>{});
       });
       try{
       await send(marker);
       for(let i=0;i<150&&!holding;i++)await p.waitForTimeout(150);
       assert.ok(holding,'Original participant response held for account switch');
       await tap(btn(/^Back/));await p.setViewportSize({width:1440,height:900});await tap(label('Settings'));await tap(part('Log out'));
       state='sign in second account';
       await input('Email address',fixture.fresh);await input('Password',password);
       await p.keyboard.press('Tab');
       const [login]=await Promise.all([
         p.waitForResponse(r=>{const u=new URL(r.url());return u.origin===api.origin&&u.pathname==='/auth/v1/token'&&r.request().method()==='POST';}),
         tap(label('Log in'))
       ]);
       assert.equal(login.status(),200);
       assert.ok(login.request().postDataJSON().email===fixture.fresh);
       await inbox();
       await part('Your inbox is empty').waitFor({state:'attached'});
       }finally{release();}
       await capture('switched-account-inbox',part('Your inbox is empty'),390,844);
       assert.equal(await part('Here is the poster for our review.').count(),0);
       assert.equal(await part(marker).count(),0);console.log('PASSED original-account response excluded after switching accounts');return;
     }
     if(group==='p14-restart'){
       const cli=require('node:util').promisify(require('node:child_process').execFile);
       const args=['tools/phase03.py'];const stack=path.basename(work);
       const start=Date.now();
       await cli('python3',[...args,'stage-functions',stack],{timeout:45000});
       await cli('python3',[...args,'stop',stack],{timeout:120000});
       await cli('python3',[...args,'start-review',stack],{timeout:120000});
       const text='The reading room has reopened.';await send(text);
       await part(text).waitFor({state:'attached',timeout:85000});
       await capture('original-session-after-restart',part(text),390,844);
       console.log('PASSED service restart through original-session recovery '+(Date.now()-start)+' ms');return;
     }
     if(group==='p14-evidence'){
       const token=await p.evaluate(()=>JSON.parse(localStorage.getItem('sb-127-auth-token')).access_token);
       const unseen='Please keep the seminar workbook for group '+String(Date.now()).slice(-4)+'.';
       let holding=false,release;
       const gate=new Promise(resolve=>release=resolve);
       await p.route('**/functions/v1/campus',async route=>{
         let op;try{op=route.request().postDataJSON();}catch{}
         if(op?.action!=='directHistory'||holding)return route.fallback();
         const response=await route.fetch();
         if(response.ok()&&(await response.json()).rows.some(row=>row.body===unseen)){
           holding=true;
           await gate;
         }
         await route.fulfill({response}).catch(()=>{});
       });
       await p.evaluate(marker=>{
         window.phase14SawStale=false;
         new MutationObserver(()=>{
           const labels=[...document.querySelectorAll('[aria-label],[aria-valuetext]')];
           if(document.body.innerText.includes(marker)||labels.some(el=>[el.ariaLabel,el.getAttribute('aria-valuetext')].some(v=>v?.includes(marker)))) window.phase14SawStale=true;
         }).observe(document.body,{subtree:true,attributes:true,childList:true,characterData:true});
       },unseen);
       try{
         await send(unseen);
         for(let i=0;i<150&&!holding;i++)await p.waitForTimeout(150);
         assert.ok(holding,'Authorized response containing the previously unseen message must be in flight');
         const r=await fetch(new URL('/auth/v1/logout?scope=local',api),{method:'POST',headers:{apikey:key,Authorization:'Bearer '+token}});
         assert.ok(r.ok);await r.body?.cancel();
         const before=broadcasts;
         await send('Can we confirm the room change?');
         const access=await fetch(endpoint,{method:'POST',headers:{apikey:key,Authorization:'Bearer '+token,'Content-Type':'application/json'},body:JSON.stringify({action:'directHistory',data:{id:fixture.id}})});
         assert.equal(access.status,401);await access.body?.cancel();
         for(let i=0;i<100&&before===broadcasts;i++)await p.waitForTimeout(150);
         assert.ok(broadcasts>before,'A protected response was invalidated after revocation');
       } finally {release();}
       const barrier=part('Conversation unavailable').or(part('Welcome back')).or(part('Account access unavailable')).first();
       await barrier.waitFor({state:'attached',timeout:75000});
       assert.equal(await initial.count(),0);assert.equal(await p.evaluate(()=>window.phase14SawStale),false);
       await capture('revoked-open-session',barrier,390,844);
       console.log('PASSED previously authorized in-flight response excluded after session revocation');return;
     }
     const composition='I have saved the revised seminar plan.';
     await change(p.getByRole('textbox').last(),composition);
     let lost=false,confirmed=false;
     await p.route('**/functions/v1/campus',async route=>{
       let op;try{op=route.request().postDataJSON();}catch{}
       if(op?.action==='submitDraft'&&op.data.kind==='directMessage'&&!lost){
         const res=await route.fetch();assert.ok(res.ok());assert.ok((await res.json()).confirmed);lost=true;
         await route.abort('internetdisconnected');return;
       }
       if(op?.action==='resolveDraft'&&lost&&!confirmed){
         const res=await route.fetch();confirmed=(await res.json()).confirmed===true;await route.fulfill({response:res});return;
       }
       await route.fallback();
     });
     await tap(btn(/^Send message/));
     for(let i=0;i<175&&!confirmed;i++)await p.waitForTimeout(200);
     assert.ok(lost&&confirmed,'Server receipt for the interrupted send was resolved');
     await part(composition).waitFor({state:'attached'});
     const records=await peerAction('directHistory',{id:fixture.id});
     assert.equal(records.rows.filter(m=>m.body===composition).length,1);
     await capture('original-operation-recovered',part(composition),390,844);
     await p.context().setOffline(true);
     const missed='Please bring the seminar handout.';
     await send(missed);await p.waitForTimeout(750);assert.equal(await part(missed).count(),0);
     const disconnected=part('Conversation unavailable').or(part('Check your connection')).first();
     await disconnected.waitFor({state:'attached',timeout:72000});
     await capture('temporary-connectivity-failure',disconnected,390,844);
     const start=Date.now();await p.context().setOffline(false);
     await part(missed).waitFor({state:'attached',timeout:80000});
     await capture('recovered-missed-message',part(missed),390,844);
     console.log('PASSED missed message after reconnection '+(Date.now()-start)+' ms');return;
   }
   if(group==='p14-layout'||group==='p14-large'){
     for(const [w,h] of [[320,640],[360,800],[768,1024],[1024,768],[1440,900],[1920,1080]])
       await capture(group==='p14-large'?'enlarged-conversation':'private-conversation',part('Research poster.pdf'),w,h);
     await tap(btn(/Message options/).first());
     await capture('contextual-message-actions',part('Delete for me'),1440,900);
     await p.keyboard.press('Escape');
     if(group==='p14-large')return;
     return;
   }
   // The second browser context signs in independently; its committed send
   // traverses the live service and the first page's personal Broadcast channel.
   const peer=await browser.newContext();
   try{
     const remote=await peer.newPage();
     await remote.route('**/*',r=>['localhost','127.0.0.1'].includes(new URL(r.request().url()).hostname)?r.continue():r.abort());
     await remote.goto(new URL('/phase14-peer',p.url()).href,{waitUntil:'domcontentloaded'});
     // Keep the observed Flutter thread foregrounded while the peer sends independently.
     await p.bringToFront();
     const credentials=await auth('/auth/v1/token?grant_type=password',{email:fixture.recipient,password});
     async function edge(command,data){
       const response=await remote.evaluate(async({url,key,token,command,data})=>{
         const r=await fetch(url,{method:'POST',headers:{apikey:key,Authorization:'Bearer '+token,'Content-Type':'application/json'},body:JSON.stringify({action:command,data})});
         return {status:r.status,body:r.ok?await r.json():null};
       },{url:new URL('/functions/v1/campus',api).href,key,token:credentials.access_token,command,data});
       assert.equal(response.status,200,command+' HTTP '+response.status);return response.body;
     }
     const id=fixture.id,stamp=Date.now(),before=broadcasts,body='The revised diagram is ready for '+String(stamp).slice(-6)+'.';
     if(group==='p14-live'){
     await edge('sendMessage',{id,operationId:crypto.randomUUID(),content:body});
     await part(body).waitFor({state:'attached',timeout:14000});assert.ok(broadcasts>before,'No personal invalidation observed during delivery');
     console.log('PASSED incoming browser message '+(Date.now()-stamp)+' ms');
     await capture('live-incoming-message',part(body),390,844);
     // Sustain real peer input while the first client processes delivery receipts.
     const indicator=part('Typing…');
     const seen=[];
     p.on('response',async r=>{
       try{if(r.request().postDataJSON()?.action==='directHistory'&&r.ok()){
         const response=await r.json();seen.push(response.typingMs??0);
       }}catch{}
     });
     for(let i=0;i<6;i++){
       await edge('directTyping',{id,typing:true});
       try{await indicator.waitFor({state:'attached',timeout:2400});break;}catch{if(i===5){console.log('Observed browser history TTLs (ms)',JSON.stringify(seen.slice(-16)));throw Error('Live typing was not displayed');}}
     }
     await capture('peer-typing',indicator,390,844);
     await part('Typing…').waitFor({state:'detached',timeout:8500});console.log('PASSED typing expiry in browser');
     return;
     }
     if(group==='p14-interactions'){
     const text='I will bring the printed poster at '+String(stamp).slice(-4)+'.';
     const field=p.getByRole('textbox').last();await field.click();await p.waitForFunction(()=>document.activeElement?.matches('input,textarea'));await p.keyboard.insertText(text);await p.waitForFunction(v=>document.activeElement?.value===v,text);
     const sent=p.waitForResponse(r=>{
       try{const op=r.request().postDataJSON();return op?.action==='submitDraft'&&op.data.kind==='directMessage'&&r.ok();}catch{return false;}
     });
     sent.catch(()=>{});await tap(btn(/^Send message/));
     assert.equal((await (await sent).json()).confirmed,true);
     await part(text).waitFor({state:'attached'});
     const fetched=await edge('directHistory',{id}),m=fetched.rows.find(m=>m.body===text);
     assert.ok(m.ack);await edge('markConversationRead',{id,state:'Read',tokens:[m.ack]});
     await capture('acknowledged-message',part('Read'),390,844);
     await edge('setConversationBlock',{id,blocked:true});
     await capture('blocked-history',part('Communication is blocked.'),390,844);
     await edge('setConversationBlock',{id,blocked:false});await btn(/^Send message/).waitFor({state:'attached'});
     await capture('restored-grant',part(text),390,844);
     return;
     }
     assert.equal(group,'p14-files');
     const chooser=async file=>{
       const [input]=await Promise.all([p.waitForEvent('filechooser'),tap(btn(/Attach files/))]);await input.setFiles(file);
     };
     await chooser({name:'Oversize.pdf',mimeType:'application/pdf',buffer:Buffer.alloc(2000001)});
     await capture('invalid-attachment',part('Each attachment must be'),390,844);
     const imageName='Study diagram '+String(Date.now()).slice(-6)+'.png';
     const image=fs.readFileSync('supabase/integration/fixtures/evening.png');
     await chooser({name:imageName,mimeType:'image/png',buffer:image});
     await part('Uploading '+imageName).waitFor({state:'detached'});
     const sendFile=p.getByRole('button',{name:/^Send message/,disabled:false}).first();
     await sendFile.waitFor({state:'attached'});
     await capture('selected-attachment',part(imageName),390,844);
     const committed=p.waitForResponse(response=>{
       try {const op=response.request().postDataJSON();return op?.action==='submitDraft'&&op.data.kind==='directMessage'&&response.ok();}catch{return false;}
     });committed.catch(()=>{});
     await tap(sendFile);assert.ok((await (await committed).json()).confirmed);
     const latest=await edge('directHistory',{id});
     const attached=latest.rows.find(m=>m.files.some(f=>f.name===imageName));
     assert.ok(attached);
     const card=p.getByRole('button',{name:/Preview/});await card.first().waitFor({state:'visible'});assert.equal(await card.count(),1);
     await tap(card);await capture('protected-image-preview',p.getByRole('img',{name:imageName}),390,844);
     await tap(btn(/^Back/));
     await btn(/Conversation actions/).waitFor({state:'attached'});
     await part(imageName).waitFor({state:'visible'});
     const options=p.getByRole('button',{name:/Message options/});
     await options.first().waitFor({state:'visible'});assert.equal(await options.count(),1);
     await tap(options);await tap(part('Delete for everyone'));
     await capture('confirm-delete-for-everyone',part('removed from this conversation'),390,844);await tap(label('Confirm'));
     await part('Message deleted').waitFor({state:'attached'});
     const removed=(await edge('directHistory',{id})).rows.find(m=>m.id===attached.id);
     assert.ok(removed?.removed&&removed.body===null&&!removed.files.length);
     await capture('deleted-for-everyone',part('Message deleted'),390,844);
     assert.equal(await options.count(),1);await tap(options);await tap(part('Delete for me'));
     await capture('confirm-delete-for-me',part('from your own devices'),390,844);await tap(label('Confirm'));
     await part('Message deleted').waitFor({state:'detached'});
   }finally{await peer.close();}
 }catch(e){
   await p.screenshot({path:path.join(require('node:os').tmpdir(),'camp14-diagnostic-'+group+'.png'),timeout:6000}).catch(()=>{});
   console.log('Browser response failures',JSON.stringify(failedRequests.slice(-6)));
   const markers=await p.evaluate(()=>['Inbox','Messages','New message','Omar Raza','Hira Shah','Conversation unavailable','Your inbox is empty','Account unavailable','Typing…','Send message','Log in','Check your connection','Verify your email','Inbox unavailable','Home','Communities','Settings','Loading','Campus access unavailable'].filter(t=>document.body.innerText.includes(t)||[...document.querySelectorAll('[aria-label]')].some(el=>el.getAttribute('aria-label').includes(t)))).catch(()=>[]);
   console.log('FAILED rendered '+state+' '+e.name+' '+String(e.stack).match(/phase14_ui[.]cjs:[0-9]+/)+' '+JSON.stringify(markers));throw e;
 }
};
