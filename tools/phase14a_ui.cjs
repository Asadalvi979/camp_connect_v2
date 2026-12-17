// The fixture, Auth sessions and HTTP origin are supplied by the guarded local
// production-entry harness. Only synthetic, asserted frames reach the archive.
const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto'), assert=require('node:assert/strict');
const sizes=[[320,640],[360,800],[390,844],[768,1024],[1024,768],[1440,900],[1920,1080]];
const sha=value=>crypto.createHash('sha256').update(value).digest('hex');
module.exports=async function({group,launch,auth,password,api,key,work,dir,browser}){
  const name=group.slice(5), large=name==='large';
  if(name==='policy'){
    const exec=require('node:util').promisify(require('node:child_process').execFile);
    await exec('python3',['tools/phase03.py','messaging-policy-review',path.basename(work)],{timeout:120000});
  }
  const fixture=JSON.parse(fs.readFileSync(path.join(work,name==='files'?'phase14-file-review.json':name==='policy'?'phase14-policy-review.json':'phase14-review.json')));
  const member=['empty','denial','policy'].includes(name)?'fresh':name==='outgoing'?'requestActor':'sender';
  const build=sha(fs.readFileSync('build/phase14a-web/main.dart.js'));
  const folder=fs.mkdtempSync(path.join(dir,group+'-'));
  const entries=[],observations=[],times={},errors=[];
  let checkpoint='launch', identity=null;
  const journal=()=>fs.writeFileSync(path.join(folder,'index.json'),JSON.stringify({group,build,entries,observations,times,identity,errors},null,2)+'\n');
  const launchTime=Date.now();
  const p=await launch(fixture[member],large,page=>{
    page.on('console',m=>{if(m.text().includes('A RenderFlex overflowed')) errors.push('RenderFlex overflow');});
    page.on('response',r=>{if(r.status()>=500)observations.push('HTTP '+r.status());});
  });
  const marker=(p,text)=>p.getByText(text,{exact:true}).or(p.getByLabel(text,{exact:true})).first();
  const button=(p,rx)=>p.getByRole('button',{name:rx}).first();
  const contains=(p,t)=>p.getByText(t,{exact:false}).or(p.getByLabel(t,{exact:false})).first();
  const ident=(p,id)=>p.locator('[flt-semantics-identifier="'+id+'"]');
  const tap=async l=>{await l.waitFor({state:'visible'});await l.evaluate(e=>(e.closest('[role=button],[role=menuitem],[role=checkbox]')||e.querySelector('[role=button]')||e).click());};
  const inbox=async p=>{checkpoint='open inbox';await tap(button(p,/Messages/i).or(p.getByLabel(/Messages/i)).or(marker(p,'Messages')).first());await marker(p,'Inbox').waitFor({state:'visible'});};
  async function thread(page,person){
    checkpoint='open thread';
    const member=contains(page,person);
    await member.waitFor({state:'visible'});
    for(let attempt=0;;attempt++){
      try{await member.scrollIntoViewIfNeeded();await tap(member);break;}
      catch(error){if(attempt===2||!/detach|not attached/i.test(error.message))throw error;}
    }
    await button(page,/Conversation actions/).waitFor({state:'visible'});
  }
  async function capture(title,locator,description,extra={},verifyPixels){
    checkpoint=title;
    await locator.waitFor({state:'visible'});
    await p.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
    const rect=await locator.boundingBox(),{width,height}=p.viewportSize();
    assert.ok(rect && rect.x+rect.width>0 && rect.y+rect.height>0 && rect.x<width && rect.y<height,'asserted content outside viewport');
    assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),true);
    assert.equal(errors.length,0,'Flutter overflow');
    const file=title+'-'+width+'.png';
    async function assertStatus(){
      if(!extra.status)return;
      assert.ok(await locator.evaluate((el,status)=>[el.getAttribute('aria-label'),el.innerText,el.textContent].some(t=>t?.trim()===status),extra.status),'Receipt changed during capture');
    }
    await assertStatus();
    const bytes=await p.screenshot();
    if(verifyPixels)await verifyPixels(bytes);
    await locator.waitFor({state:'visible'});await assertStatus();
    fs.writeFileSync(path.join(folder,file),bytes);
    entries.push({scenario:title,role:member==='requestActor'?'Alumni':'Student',viewport:[width,height],
      textScale:large?2:1,build,file,sha256:sha(bytes),visible:description,...extra});
    journal();console.log('PASSED '+title+' '+width);
  }
  async function size(pair){await p.setViewportSize({width:pair[0],height:pair[1]});await p.waitForTimeout(350);}
  const login=async email=>(await auth('/auth/v1/token?grant_type=password',{email,password})).access_token;
  const edge=async(token,action,data,expected=200)=>{
    const r=await fetch(new URL('/functions/v1/campus',api),{method:'POST',
      headers:{apikey:key,Authorization:'Bearer '+token,'content-type':'application/json'},
      body:JSON.stringify({action,data}),signal:AbortSignal.timeout(65000)});
    assert.equal(r.status,expected,action+' HTTP '+r.status);return r.json();
  };
  const pair=fixture.id;
  async function edit(page,field,value){
    await field.click();await page.waitForFunction(()=>document.activeElement?.matches('textarea,input'));
    await page.keyboard.press('ControlOrMeta+a');await page.keyboard.insertText(value);
    await page.waitForFunction(v=>document.activeElement?.value===v,value);
  }
  async function send(page,text){
    await edit(page,page.getByRole('textbox').last(),text);
    const wait=page.waitForResponse(r=>{
      try {const d=r.request().postDataJSON();return d?.action==='submitDraft'&&d.data.kind==='directMessage'&&r.ok();}catch{return false;}
    });
    const [response]=await Promise.all([wait,tap(button(page,/^Send message/))]);
    const saved=await response.json();assert.ok(saved.confirmed&&saved.id);return saved.id;
  }
  async function receipt(page,id,status){
    const node=ident(page,'direct-status-'+id);
    // Flutter exports identifier and label separately. Scope to the exact status
    // node, then require the matching text or accessible label and viewport.
    const expected = node.and(page.getByLabel(status,{exact:true})).or(node.filter({hasText:new RegExp('^'+status+'$')}));
    await expected.first().waitFor({state:'visible',timeout:60000});
    const box=await node.boundingBox();
    assert.ok(box && box.y < page.viewportSize().height && box.y+box.height>0,'Receipt outside viewport');
    return node;
  }
  const sample=(key,start)=>{(times[key]??=[]).push(Date.now()-start);journal();};
  const note=s=>{observations.push(s);journal();};
  try{
    if(large)assert.ok(await p.evaluate(()=>parseFloat(getComputedStyle(document.documentElement).fontSize)>=32));
    if(name==='denial'){
      await tap(button(p,/^Notifications/));await tap(contains(p,'Earlier conversation update'));
      await capture('unauthorized-conversation',contains(p,'no longer have access'),'A stale notification opens the item-unavailable dialog.');return;
    }
    await inbox(p);sample('startupThroughInbox',launchTime);
    if(['layout','large'].includes(name)){
      for(const v of sizes){
        await size(v);
        const rows=await Promise.all(['Omar Raza','Mariam Zahid','Sana Mir','Ali Zaman','Hira Shah'].map(async person=>{
          const locator=contains(p,person);const box=await locator.boundingBox({timeout:2500}).catch(()=>null);
          return box && box.y>=0 && box.y+box.height<v[1] ? {locator,y:box.y} : null;
        }));
        const first=rows.filter(Boolean).sort((a,b)=>a.y-b.y)[0];assert.ok(first,'Expected an on-screen participant');
        await capture(large?'enlarged-inbox':'inbox',first.locator,'Inbox, participant rows and campus navigation.');
      }
      await size([1440,900]);
      await tap(marker(p,'Requests'));await capture('requests-filter',contains(p,'Hira Shah'),'Requests filter with incoming applicant.');
      await tap(marker(p,'Blocked'));await capture('blocked-filter',contains(p,'No blocked conversations'),'Blocked filter and its empty state.');
      await tap(marker(p,'All'));await thread(p,'Omar Raza');
      for(const v of sizes){
        await size(v);
        if(v[0]>=1440){await marker(p,'Inbox').waitFor({state:'visible'});await button(p,/Messages/i).waitFor({state:'visible'});}
        await capture(large?'enlarged-thread':'conversation',contains(p.locator('[flt-semantics-identifier^="direct-message-"]'),'Here is the poster for our review.'),
          v[0]>=1440?'Campus navigation, directory and participant header above the conversation.':'Participant header and authorized conversation at the requested width.');
      }
      return;
    }
    if(name==='empty'){
      await size([390,844]);await capture('empty-inbox',contains(p,'Your inbox is empty'),'Empty member inbox.');
      await tap(marker(p,'New message'));
      const field=p.getByRole('textbox').first();await edit(p,field,'Omar');
      const candidate=contains(p,'Omar Raza');
      await capture('recipient-selection',candidate,'Eligible members matching the entered name in the recipient directory.');
      await tap(candidate);
      await capture('introduction',marker(p,'Introduction'),'Selected recipient and introduction field.');return;
    }
    if(name==='outgoing'){
      await size([390,844]);await thread(p,'Amina Qureshi');
      await capture('outgoing-request',marker(p,'Withdraw request'),'Pending introduction and withdrawal action.');
      await tap(marker(p,'Withdraw request'));await capture('withdrawn-request',contains(p,'has been withdrawn'),'Withdrawn introduction with no composer.');
      const applicant=await login(fixture.requestActor);
      const owner=await auth('/auth/v1/token?grant_type=password',{email:fixture.sender,password});
      await edge(applicant,'openConversation',{peerId:owner.user.id,intro:'May we discuss our reading lists?'});
      return;
    }
    if(name==='requests'){
      await size([390,844]);await tap(marker(p,'Requests'));await thread(p,'Hira Shah');
      await capture('incoming-request',marker(p,'Accept request'),'Incoming introduction and accept and reject controls.');
      await tap(marker(p,'Accept request'));await capture('accepted-request',contains(p,'No messages yet.'),'Accepted empty conversation and composer.');
      await tap(button(p,/^Back/));await marker(p,'Inbox').waitFor({state:'visible'});await thread(p,'Ali Zaman');await tap(marker(p,'Reject request'));
      await capture('rejected-request',contains(p,'This request was declined'),'Declined introduction and cooldown information.');return;
    }
    const own=await login(fixture.sender),peer=await login(fixture.recipient);
    const apiSend=(actor,body)=>edge(actor,'sendMessage',{id:pair,content:body,operationId:crypto.randomUUID()});
    const row=async(actor,id)=>(await edge(actor,'directHistory',{id:pair})).rows.find(r=>r.id===id);
    if(name==='switch'){
      await size([1440,900]);await thread(p,'Omar Raza');
      const source=(await edge(own,'directHistory',{id:pair})).rows[0];
      const previous=ident(p,'direct-message-'+source.id);
      await previous.waitFor({state:'visible'});
      const result=await edge(own,'listDirectConversations',{term:'Sana Mir'});
      const target=result.rows.find(r=>r.name==='Sana Mir');
      const latest=(await edge(own,'directHistory',{id:target.id})).rows[0];
      const search=p.getByRole('textbox',{name:/Search conversations/}).first();
      await edit(p,search,'Sana');
      let release,arrived;const gate=new Promise(resolve=>release=resolve),pending=new Promise(resolve=>arrived=resolve);
      let intercept=true;
      await p.route('**/functions/v1/campus',async route=>{
        let op;try{op=route.request().postDataJSON();}catch{}
        if(!intercept||op?.action!=='directHistory'||op.data.id!==target.id)return route.fallback();
        intercept=false;arrived();await gate;await route.abort('internetdisconnected');
      });
      try{
        await tap(contains(p,'Sana Mir'));await pending;
        await previous.waitFor({state:'detached'});
        await marker(p,'Conversation').waitFor({state:'visible'});
        assert.equal(await ident(p,'direct-message-'+latest.id).count(),0);
        note('Switching participants discarded the prior message before the new history request returned.');
      }finally{release();}
      await button(p,/^Retry$/).waitFor({state:'visible'});
      await tap(button(p,/^Retry$/));
      await ident(p,'direct-message-'+latest.id).waitFor({state:'visible'});
      await search.click();
      await p.waitForFunction(()=>document.activeElement?.value==='Sana');
      assert.equal(await previous.count(),0);
      await capture('switched-conversation',ident(p,'direct-message-'+latest.id),'The retry shows the selected mentor’s message beside the preserved directory search.');
      return;
    }
    if(name==='directory'){
      await size([1440,900]);await tap(marker(p,'Unread'));
      // Ensure both conversations actually have unread content on this account.
      await apiSend(peer,'The seminar handout is ready.');
      await contains(p,'Sana Mir').waitFor({state:'visible'});await contains(p,'Omar Raza').waitFor({state:'visible'});
      await capture('multiple-unread',contains(p,'Sana Mir'),'Unread filter with two participant conversations.');
      for(let i=0;i<10;i++){
        if(await button(p,/Notifications, (?:[1-9][0-9]|99\+) unread/).count()) break;
        await apiSend(peer,'Seminar reading note '+(i+1)+'.');
      }
      await size([320,640]);await capture('multi-digit-notifications',button(p,/Notifications, (?:[1-9][0-9]|99\+) unread/),'The shared notifications control shows a multi-digit count.');
      await size([1440,900]);await tap(marker(p,'All'));
      const field=p.getByRole('textbox',{name:/Search conversations/}).first();
      await edit(p,field,'Sana');await contains(p,'Omar Raza').waitFor({state:'detached'});
      await capture('conversation-search',contains(p,'Sana Mir'),'The directory shows the matching participant.');
      await thread(p,'Sana Mir');await marker(p,'Inbox').waitFor({state:'visible'});
      await capture('selected-conversation',button(p,/Conversation actions/),'The selected participant appears beside the filtered inbox and application navigation.');
      return;
    }
    if(name==='policy'){
      await size([390,844]);
      const fresh=await login(fixture.fresh);
      const lookup=async(email)=>{
        const session=await auth('/auth/v1/token?grant_type=password',{email,password});
        return session.user.id;
      };
      const recipientId=await lookup(fixture.recipient), senderId=await lookup(fixture.sender);
      const targets=(await edge(fresh,'listMessagingMembers',{})).members.filter(m=>![recipientId,senderId].includes(m.id));
      const denied=await edge(fresh,'openConversation',{peerId:recipientId,intro:'May we compare our course notes?'});
      await edge(peer,'respondMessageRequest',{id:denied.id,decision:'reject'});
      async function contact(person,target,expected,tag){
        await tap(marker(p,'New message'));const field=p.getByRole('textbox').first();
        await edit(p,field,person);
        const match=ident(p,'direct-recipient-'+target);
        await contains(p,person).waitFor({state:'visible'});
        const candidate=contains(match,person);
        await candidate.scrollIntoViewIfNeeded();
        await tap(candidate);
        const introduction=p.getByRole('textbox',{name:/Introduction/});
        await introduction.waitFor({state:'visible'});
        await edit(p,introduction,'Could we discuss the seminar?');
        const submit=button(p,/Open or request chat/);
        const denial=p.waitForResponse(r=>{
          try{return r.request().postDataJSON()?.action==='submitDraft' && r.status()===(tag==='pending-request-limit'?429:409);}catch{return false;}
        });
        const [response]=await Promise.all([denial,tap(submit)]);
        assert.equal((await response.json()).message,expected);
        const announcement=contains(p,expected);
        await announcement.waitFor({state:'attached'});
        // Flutter puts the accessible live announcement outside the canvas. Verify the
        // painted snackbar and its light lettering in the exact PNG retained for review.
        await p.waitForTimeout(350);
        await capture(tag,submit,expected,{},async bytes=>{
          assert.ok(await announcement.count());
          const painted=await p.evaluate(async data=>{
            const bitmap=await createImageBitmap(new Blob([new Uint8Array(data)],{type:'image/png'}));
            const canvas=document.createElement('canvas');canvas.width=bitmap.width;canvas.height=bitmap.height;
            const ctx=canvas.getContext('2d');ctx.drawImage(bitmap,0,0);bitmap.close();
            const pixels=ctx.getImageData(30,canvas.height-54,canvas.width-60,34).data;
            let dark=0,light=0;
            for(let i=0;i<pixels.length;i+=4){
              if(pixels[i]<65 && pixels[i+1]<85 && pixels[i+2]<95)dark++;
              if(pixels[i]>220 && pixels[i+1]>220 && pixels[i+2]>220)light++;
            }
            return dark>pixels.length/8 && light>40;
          },Array.from(bytes));
          assert.ok(painted,'Expected painted feedback inside the viewport');
        });
        await tap(button(p,/^Back/));
      }
      await contact(fixture.recipientName,recipientId,'Please wait until the rejection cooldown ends.','rejection-cooldown');
      assert.ok(targets.length>=10);
      for(const m of targets.slice(0,10)) await edge(fresh,'openConversation',{peerId:m.id,intro:'Could we compare our seminar notes?'});
      await contact(fixture.senderName,senderId,'Resolve an outgoing request before sending another.','pending-request-limit');return;
    }
    if(name==='expiry'){
      await size([390,844]);const list=await edge(own,'listDirectConversations',{term:'Mariam Zahid'});
      const old=(await edge(own,'directHistory',{id:list.rows[0].id})).rows.find(m=>m.own&&!m.deletable&&!m.removed);
      assert.ok(old);await thread(p,'Mariam Zahid');
      const options=ident(p,'direct-options-'+old.id);
      await tap(options.getByRole('button').or(options.and(p.getByRole('button'))).first());
      assert.equal(await marker(p,'Delete for everyone').count(),0);
      await capture('expired-deletion-window',marker(p,'Delete for me'),'Expired sender menu retains Delete for me.');return;
    }
    if(['receipts','receipt-visibility'].includes(name)){
      await size([390,844]);await thread(p,'Omar Raza');
      const other=await launch(fixture.recipient,false,undefined,true);
      await inbox(other);await p.bringToFront();
      if(name==='receipts'){
      const payload='I can bring the reading list to our seminar '+Date.now().toString().slice(-5)+'.';
      checkpoint='sender commitment';
      const id=await send(p,payload);identity=sha(id);
      const before=await row(own,id);
      assert.ok(before?.own&&!before.read&&!before.delivered);
      let node=await receipt(p,id,'Sent');
      await capture('receipt-sent',node,'The identified outgoing message shows Sent.',{messageHash:identity,status:'Sent'});
      checkpoint='recipient delivery';
      const incoming=await row(peer,id);assert.ok(incoming.ack);
      await edge(own,'markConversationRead',{id:pair,tokens:[incoming.ack],state:'Read'});
      assert.ok(!(await row(own,id)).read);note('Foreign device proof submitted by sender did not advance the server receipt.');
      let start=Date.now();
      await edge(peer,'markConversationRead',{id:pair,tokens:[incoming.ack],state:'Delivered'});
      node=await receipt(p,id,'Delivered');sample('delivered',start);
      let server=await row(own,id);assert.ok(server.delivered&&!server.read);
      await capture('receipt-delivered',node,'The same outgoing message shows Delivered.',{messageHash:identity,status:'Delivered'});
      await edge(peer,'markConversationRead',{id:pair,tokens:[incoming.ack],state:'Delivered'});
      server=await row(own,id);assert.ok(server.delivered&&!server.read);
      await other.bringToFront();start=Date.now();
      const readAck=other.waitForResponse(r=>{
        try{const op=r.request().postDataJSON();return op.action==='markConversationRead' && op.data.id===pair && op.data.state==='Read' && r.ok();}catch{return false;}
      });
      await Promise.all([readAck,thread(other,'Amina Qureshi')]);
      await ident(other,'direct-message-'+id).waitFor({state:'visible'});
      await p.bringToFront();
      node=await receipt(p,id,'Read');sample('foregroundRead',start);
      server=await row(own,id);assert.ok(server.delivered&&server.read);
      await p.bringToFront();await capture('receipt-read',node,'The same outgoing message shows Read after foreground visibility.',{messageHash:identity,status:'Read'});
      await edge(peer,'markConversationRead',{id:pair,tokens:[incoming.ack],state:'Delivered'});
      assert.ok((await row(own,id)).read);note('Repeated Delivered preserved Read. Independent inbox-only device left Read false before opening the foreground thread.');
      for(let cycle=0;cycle<3;cycle++){
        await other.bringToFront();await tap(button(other,/^Back/));await marker(other,'Inbox').waitFor({state:'visible'});
        await p.bringToFront();const next=await send(p,'I saved the seminar notes for session '+(cycle+1)+'.');
        await receipt(p,next,'Sent');
        const proof=(await row(peer,next)).ack;
        const deliveryStart=Date.now();await edge(peer,'markConversationRead',{id:pair,tokens:[proof],state:'Delivered'});
        await receipt(p,next,'Delivered');sample('deliveredWarm',deliveryStart);
        await other.bringToFront();const readStart=Date.now();
        const ack=other.waitForResponse(r=>{
          try{const op=r.request().postDataJSON();return op.action==='markConversationRead'&&op.data.state==='Read'&&r.ok();}catch{return false;}
        });
        await Promise.all([ack,thread(other,'Amina Qureshi')]);await ident(other,'direct-message-'+next).waitFor({state:'visible'});
        await p.bringToFront();await receipt(p,next,'Read');sample('readWarm',readStart);
      }
      return;
      }
      await other.bringToFront();await thread(other,'Amina Qureshi');
      await tap(button(other,/Conversation actions/));await tap(marker(other,'View profile'));
      await button(other,/^Back/).waitFor({state:'visible'});await p.bringToFront();
      const coveredText='I attached the seminar timetable to my notes for group '+Date.now().toString().slice(-5)+'.';
      const coveredFetch=other.waitForResponse(async r=>{
        try{const op=r.request().postDataJSON();return op.action==='directHistory' && r.ok() &&
          (await r.json()).rows.some(row=>row.body===coveredText);}catch{return false;}
      },{timeout:65000});
      const [hidden]=await Promise.all([send(p,coveredText),coveredFetch]);
      // The member's route remains mounted behind a current profile route.
      // Observe two server snapshots separated by an actual background history fetch.

      const held=await row(own,hidden);assert.ok(held&&!held.read);
      await other.bringToFront();await tap(button(other,/^Back/));
      await ident(other,'direct-message-'+hidden).waitFor({state:'visible'});await p.bringToFront();
      await receipt(p,hidden,'Read');note('The covered recipient conversation did not mark the hidden message Read; reopening the visible thread advanced the receipt.');
      await other.bringToFront();await tap(button(other,/^Back/));await marker(other,'Inbox').waitFor({state:'visible'});
      await p.bringToFront();const check=await send(p,'Could you check the proposed seminar time?');
      const freshDevice=await login(fixture.recipient),proof=(await row(freshDevice,check)).ack;
      await edge(peer,'setConversationBlock',{id:pair,blocked:true});
      await edge(freshDevice,'markConversationRead',{id:pair,state:'Read',tokens:[proof]},403);
      await edge(peer,'setConversationBlock',{id:pair,blocked:false});
      let current=await row(own,check);assert.ok(!current.read&&!current.delivered);
      const logout=await fetch(new URL('/auth/v1/logout?scope=local',api),{method:'POST',headers:{apikey:key,Authorization:'Bearer '+freshDevice}});
      assert.ok(logout.ok);await logout.body?.cancel();
      await edge(freshDevice,'markConversationRead',{id:pair,state:'Read',tokens:[proof]},401);
      current=await row(own,check);assert.ok(!current.read&&!current.delivered);
      note('A blocked acknowledgment was denied, restoring the grant created no receipt, and a revoked device acknowledgment returned HTTP 401.');
      return;
    }
    if(['performance','reconnection'].includes(name)){
      await size([390,844]);
      if(name==='performance'){
      for(let i=0;i<3;i++){
        const text='The seminar starts in room '+Date.now().toString().slice(-5)+'.';let start=Date.now();
        await apiSend(peer,text);await contains(p,text).waitFor({state:'visible'});sample('inbox',start);
      }
      await thread(p,'Omar Raza');
      for(let i=0;i<3;i++){
        const text='The methods notes are ready for group '+Date.now().toString().slice(-5)+'.';let start=Date.now();
        const {id}=await apiSend(peer,text);await ident(p,'direct-message-'+id).waitFor({state:'visible'});sample('incoming',start);
        start=Date.now();await edge(peer,'directTyping',{id:pair,typing:true});await marker(p,'Typing…').waitFor({state:'visible'});sample('typingAppearance',start);
        start=Date.now();
        if(i===0)await capture('typing',marker(p,'Typing…'),'Typing feedback from the independent recipient.');
        await marker(p,'Typing…').waitFor({state:'hidden'});sample('typingVisibleDuration',start);
      }
      return;
      }
      await thread(p,'Omar Raza');
      await p.context().setOffline(true);
      const missed=await apiSend(peer,'The next reading is ready.');
      await contains(p,'Conversation unavailable').waitFor({state:'visible',timeout:85000});
      await capture('temporarily-offline',button(p,/^Retry$/),'The thread displays a connection warning and retry action.');
      const start=Date.now();await p.context().setOffline(false);await ident(p,'direct-message-'+missed.id).waitFor({state:'visible',timeout:90000});sample('reconnection',start);
      await capture('reconnected',ident(p,'direct-message-'+missed.id),'The authorized message appears after connectivity returns.');
      for(let i=0;i<2;i++){
        await p.context().setOffline(true);
        const missed=await apiSend(peer,'The librarian has the notes for group '+(i+1)+'.');
        assert.equal(await ident(p,'direct-message-'+missed.id).count(),0);
        const start=Date.now();await p.context().setOffline(false);
        await ident(p,'direct-message-'+missed.id).waitFor({state:'visible',timeout:90000});sample('reconnection',start);
      }
      return;
    }
    await size([390,844]);await thread(p,'Omar Raza');
    if(name==='restart'){
      const exec=require('node:util').promisify(require('node:child_process').execFile);
      const stack=path.basename(work), start=Date.now();
      await exec('python3',['tools/phase03.py','stop',stack],{timeout:150000});
      await exec('python3',['tools/phase03.py','start-review',stack,'--single-request-workers'],{timeout:150000});
      const message=await apiSend(peer,'The reading room is open for the seminar.');
      await ident(p,'direct-message-'+message.id).waitFor({state:'visible',timeout:100000});
      sample('controlledRestart',start);
      await capture('recovered-after-restart',ident(p,'direct-message-'+message.id),'The original signed-in member sees the message committed after the controlled service restart.');
      return;
    }
    if(name==='recovery'){
      let dropped=false,recovered=false;
      await p.route('**/functions/v1/campus',async route=>{
        let op;try{op=route.request().postDataJSON();}catch{}
        if(op?.action==='submitDraft' && op.data.kind==='directMessage' && !dropped){
          const delivered=await route.fetch();assert.ok(delivered.ok()&&(await delivered.json()).confirmed);
          dropped=true;await route.abort('internetdisconnected');return;
        }
        if(op?.action==='resolveDraft'&&dropped&&!recovered){
          const reply=await route.fetch();recovered=(await reply.json()).confirmed===true;await route.fulfill({response:reply});return;
        }
        await route.fallback();
      });
      const text='The revised reading plan is ready for group '+Date.now().toString().slice(-5)+'.';
      await edit(p,p.getByRole('textbox').last(),text);await tap(button(p,/^Send message/));
      for(let i=0;i<150&&!recovered;i++)await p.waitForTimeout(300);
      assert.ok(dropped&&recovered);const duplicates=(await edge(peer,'directHistory',{id:pair})).rows.filter(r=>r.body===text);
      assert.equal(duplicates.length,1);await capture('original-operation-recovered',ident(p,'direct-message-'+duplicates[0].id),'One committed outgoing message after recovery of its original draft receipt.');
      return;
    }
    if(name==='account'){
      let holding=false,release,finish;
      const gate=new Promise(resolve=>release=resolve),drained=new Promise(resolve=>finish=resolve);
      const text='Please keep the study notes for section '+Date.now().toString().slice(-5)+'.';
      await p.route('**/functions/v1/campus',async route=>{
        let op;try{op=route.request().postDataJSON();}catch{}
        if(op?.action!=='directHistory'||holding)return route.fallback();
        const res=await route.fetch();
        if(res.ok()&&(await res.json()).rows.some(r=>r.body===text)){
          holding=true;await gate;
          try{await route.fulfill({response:res});}catch{ /* Disposing the previous account can cancel its outstanding request. */ }
          finally{finish();}
          return;
        }
        await route.fulfill({response:res});
      });
      try{
        await apiSend(peer,text);
        for(let i=0;i<125&&!holding;i++)await p.waitForTimeout(240);
        assert.ok(holding,'Prior-account response must be in flight');
        await tap(button(p,/^Back/));await size([1440,900]);await tap(marker(p,'Settings'));await tap(contains(p,'Log out'));
        await edit(p,p.getByRole('textbox',{name:/Email address/}),fixture.fresh);await edit(p,p.getByRole('textbox',{name:/Password/}),password);
        await p.keyboard.press('Tab');await tap(marker(p,'Log in'));await inbox(p);
        await contains(p,'Your inbox is empty').waitFor({state:'visible'});
      }finally{release();}
      await drained;
      await capture('switched-account',contains(p,'Your inbox is empty'),'New account inbox after an in-flight response from the previous member.');
      assert.equal(await contains(p,text).count(),0);return;
    }
    if(name==='pdf'){
      const pdf=(await edge(own,'directHistory',{id:pair})).rows.find(m=>m.files.some(f=>f.name==='Research poster.pdf'));
      assert.ok(pdf);
      const card=ident(p,'direct-message-'+pdf.id);
      const preview=card.getByRole('button',{name:/^Preview/}).first();
      await capture('pdf-card',preview,'Private research poster with file size, preview and download actions.');
      await tap(preview);
      const viewer=p.frameLocator('iframe[title="Protected PDF preview"]');
      await viewer.locator('#status').filter({hasText:'Page 1 of 1'}).waitFor({state:'visible'});
      await capture('authenticated-pdf',viewer.locator('#page'),'Authenticated first PDF page.');return;
    }
    if(name==='interactions'){
      const trailing=Date.now().toString().slice(-5);
      await apiSend(peer,'I have marked the sections to review.');
      const a=await apiSend(own,'Yes.');const b=await apiSend(peer,'When can we meet?');
      const c=await apiSend(own,'My notes for the reading group cover the introduction, methods, recruitment and discussion. Please bring the seminar handout for group '+trailing+'.');
      await capture('dense-history',ident(p,'direct-message-'+c.id),'Alternating short and long messages in the same conversation.');
      const menu=async id=>tap(ident(p,'direct-options-'+id).getByRole('button').or(ident(p,'direct-options-'+id).and(p.getByRole('button'))).first());
      await menu(b.id);await capture('context-actions',marker(p,'Reply'),'The selected received message offers reply and report.');
      await tap(marker(p,'Reply'));await capture('reply-context',button(p,/Cancel reply/),'Reply context and its dismissal control.');
      await tap(button(p,/Cancel reply/));await menu(b.id);await tap(marker(p,'Report message'));
      await capture('report-dialog',marker(p,'Submit report'),'Report dialog with spaced reason, description and optional evidence.');
      await tap(contains(p,'Include this message text as evidence'));
      await capture('voluntary-evidence',contains(p,'When can we meet?'),'Selected message text in the voluntary evidence dialog.');
      await tap(marker(p,'Cancel'));await menu(a.id);await tap(marker(p,'Delete for everyone'));
      await capture('confirm-global-delete',contains(p,'removed from this conversation'),'Global deletion confirmation.');
      await tap(button(p,/^Delete for everyone$/));await marker(p,'Message deleted').waitFor({state:'visible'});
      assert.ok((await row(own,a.id)).removed);assert.ok(!(await row(own,b.id)).removed&&!(await row(own,c.id)).removed);
      await capture('tombstone',ident(p,'direct-message-'+a.id),'Targeted message tombstone between surviving messages.');
      await menu(a.id);await tap(marker(p,'Delete for me'));
      await capture('confirm-personal-delete',contains(p,'from your own devices'),'Personal deletion confirmation.');
      await tap(button(p,/^Delete for me$/));await ident(p,'direct-message-'+a.id).waitFor({state:'detached'});assert.equal(await row(own,a.id),undefined);
      await edge(peer,'setConversationBlock',{id:pair,blocked:true});
      await capture('blocked-history',marker(p,'Communication is blocked.'),'Historical messages remain visible above the blocked notice.');
      await edge(peer,'setConversationBlock',{id:pair,blocked:false});
      await capture('restored-grant',button(p,/^Send message/),'Restored conversation composer.');
      const editing=p.getByRole('textbox').last();
      await edit(p,editing,'Seminar notes');await p.keyboard.press('Shift+Enter');await p.keyboard.insertText('Methods and discussion');
      await p.waitForFunction(()=>document.activeElement?.value==='Seminar notes\nMethods and discussion');
      await capture('multiline-composer',p.getByRole('textbox').last(),'Multiline unsent draft.');return;
    }
    if(name==='files'){
      const choose=async files=>{
        const [chooser]=await Promise.all([p.waitForEvent('filechooser'),tap(button(p,/Attach files/))]);await chooser.setFiles(files);
      };
      await choose({name:'Oversize.pdf',mimeType:'application/pdf',buffer:Buffer.alloc(2000001)});
      await capture('oversized-file',contains(p,'between 1 byte and 2 MB'),'Per-file byte limit validation.');
      await choose({name:'Lesson.txt',mimeType:'text/plain',buffer:Buffer.from('fixture')});
      await capture('unsupported-file',contains(p,'Unsupported file.'),'Unsupported attachment feedback.');
      const image={name:'Study diagram.png',mimeType:'image/png',buffer:fs.readFileSync('supabase/integration/fixtures/evening.png')};
      await choose([image,{...image,name:'Seminar image.png'}]);await button(p,/Remove Seminar image/).waitFor({state:'visible'});
      await capture('selected-images',button(p,/Remove Seminar image/),'Two individually removable selected images.');
      await tap(button(p,/Remove Seminar image/));await button(p,/Remove Seminar image/).waitFor({state:'detached'});
      await capture('attachment-removed',button(p,/Remove Study diagram/),'Remaining selected image after the second image was removed.');
      await tap(button(p,/^Send message/));await marker(p,'Show thumbnail').waitFor({state:'visible'});
      await tap(marker(p,'Show thumbnail'));await capture('sent-thumbnail',p.getByRole('img',{name:'Study diagram.png'}),'Private sent-image thumbnail.');
      await tap(marker(p,'Preview'));await capture('protected-image',p.getByRole('img',{name:'Study diagram.png'}).last(),'Authorized full-screen image viewer.');
      await tap(button(p,/^Back/));const officeName='Seminar reading and methods for the winter study group.xlsx';
      await choose({name:officeName,mimeType:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        buffer:fs.readFileSync('supabase/integration/fixtures/academic.xlsx')});
      await button(p,/Remove Seminar reading/).waitFor({state:'visible'});
      const commit=p.waitForResponse(r=>{
        try{const op=r.request().postDataJSON();return op?.action==='submitDraft'&&op.data.kind==='directMessage'&&r.ok();}catch{return false;}
      });
      await Promise.all([commit,tap(button(p,/^Send message/))]);
      const item=(await edge(own,'directHistory',{id:pair})).rows.find(r=>r.files.some(f=>f.name===officeName));
      const card=ident(p,'direct-message-'+item.id);await card.getByRole('button',{name:/Download/}).waitFor({state:'visible'});
      assert.equal(await card.getByRole('button',{name:/Preview/}).count(),0);
      await capture('office-download',card,'Office spreadsheet with file size and download action.');
      const imageMessage=(await edge(own,'directHistory',{id:pair})).rows.find(r=>r.files.some(f=>f.name==='Study diagram.png'));
      const target=ident(p,'direct-message-'+imageMessage.id);
      await tap(target.getByRole('button',{name:/Preview/}).first());await p.getByRole('img',{name:'Study diagram.png'}).last().waitFor({state:'visible'});
      await edge(own,'deleteDirectMessage',{id:pair,messageId:imageMessage.id,scope:'everyone'});
      await contains(p,'Attachment unavailable.').waitFor({state:'visible'});
      assert.equal(await p.getByRole('img',{name:'Study diagram.png'}).count(),0);
      await capture('revoked-image-preview',contains(p,'Attachment unavailable.'),'An open image viewer removes the protected image after global deletion.');
      return;
    }
    throw Error('Unknown scenario');
  }catch(error){
    const diag={checkpoint,reason:error.name,assertion:error.code==='ERR_ASSERTION' ? String(error.message).split('\n')[0].slice(0,145):undefined,line:String(error.stack).match(/phase14a_ui.cjs:\d+/g)?.slice(0,3)};
    diag.controls={};
    for(const label of ['Inbox','Your inbox is empty','No messages yet.','Show thumbnail','Attachment unavailable.','Read','Sent','Delivered','Accept request','Search conversations','New message','Open or request chat','Choose a recipient','Introduction','blocked','Preview','Download','Retry','Conversation unavailable','Send message']){
      diag.controls[label]=await contains(p,label).count().catch(()=>0);
    }
    diag.nodes={};
    for(const prefix of ['direct-message-','direct-options-','direct-status-','direct-recipient-']){
      diag.nodes[prefix]=await p.locator('[flt-semantics-identifier^="'+prefix+'"]').count().catch(()=>0);
    }
    for(const prefix of ['direct-options-','direct-message-','direct-recipient-']){
      const first=p.locator('[flt-semantics-identifier^="'+prefix+'"]').first();
      if(await first.count())diag.nodes[prefix+'Structure']=await first.evaluate(e=>{
        const describe=n=>[n.tagName,n.getAttribute('role')||'',n.hasAttribute('tabindex')];
        return {self:describe(e),parent:describe(e.parentElement),children:[...e.querySelectorAll('*')].slice(0,18).map(describe)};
      }).catch(()=>null);
    }
    await p.screenshot({path:path.join(require('node:os').tmpdir(),'camp14a-diagnostic-'+name+'.png'),timeout:4000}).catch(()=>{});
    fs.writeFileSync(path.join(folder,'diagnostic.json'),JSON.stringify(diag,null,2)+'\n');
    note('Failed checkpoint: '+checkpoint+' ('+error.name+').');
    console.log('FAILED groups: '+group+' / '+checkpoint+' / '+error.name+' / '+(String(error.stack).match(/phase14a_ui.cjs:\d+/g)||[]).slice(0,3).join(' '));
    throw error;
  }finally{journal();}
};
