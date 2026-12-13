// Invoked by the local-only production Flutter browser runner.
const fs=require('node:fs'),path=require('node:path');
module.exports=async function({group,launch,shot,label,input,work,page}){
  const sample=JSON.parse(fs.readFileSync(path.join(work,'phase09-render.json')));
  const scenario=group.slice(4),admin=['admin','invite','artwork'].includes(scenario),applicant=scenario==='requests'||scenario==='before';
  const account=admin?'p03-admin@campconnect.invalid':applicant?'p03-outsider@student.riphahsahiwal.edu.pk':
    scenario==='revoked'?'p03-alumni@campconnect.invalid':'p03-student@student.riphahsahiwal.edu.pk';
  await launch(account);
  const p=page();p.setDefaultTimeout(28000);
  const field=s=>p.getByRole('textbox',{name:new RegExp(s,'i')}).first();
  const text=s=>p.getByText(s,{exact:false}).or(p.getByLabel(s,{exact:false})).first();
  const action=s=>p.getByRole('button',{name:s,exact:true}).or(label(s)).first();
  const tap=async(s)=>{await label(s).or(p.getByRole('button',{name:new RegExp(s,'i')})).first().click();console.log('Selected',s);};
  async function reveal(loc){
    const {width,height}=p.viewportSize();
    for(let k=0;k<32;k++){
      const box=await loc.first().boundingBox({timeout:300}).catch(()=>null);
      if(box&&box.y>=12&&box.y<height-60)return true;
      await p.mouse.move(width*.56,height*.73);
      await p.mouse.wheel(0,box&&box.y<12?-370:370);
      await p.waitForTimeout(130);
    }
    return false;
  }
  const view=async(name,mark)=>{await shot(name,mark,async()=>{
    await reveal(mark);
    await p.waitForTimeout(180);
  });};
  await tap('Communities');
  if(scenario==='artwork'){
    await tap('Create community');
    for(const [kind,file] of [['image','morning.png'],['cover','evening.png']]){
      const choose=action('Choose community '+kind);
      await reveal(choose);
      const picked=p.waitForEvent('filechooser');
      await choose.click();
      await (await picked).setFiles(path.resolve('supabase/integration/fixtures',file));
      await action('Remove '+kind).waitFor({state:'attached'});
    }
    await view('selected-community-artwork',action('Remove cover'));
    await tap('Remove cover');await tap('Remove image');return;
  }
  if(scenario==='invite'){
    await tap('Invite member');
    await view('admin-invitation',field('Member name'));return;
  }
  if(admin){
    await view('admin-communities',action('Create community'));
    await tap('Memberships and suggestions');
    await view('admin-membership-review',action('Approve'));
    await p.getByRole('button',{name:/Back/}).first().click();
    await tap('Create community');await view('admin-create',text('Basic details'));
    await view('admin-community-artwork',action('Choose community cover'));return;
  }
  if(scenario==='directory'){
    await view('my-communities',field('Search my groups'));
    await tap('Discover');await view('discovery',field('Search all groups'));
    await input('Search all groups','No such synthetic group');await view('empty-search',text('No matching groups'));return;
  }
  if(scenario==='requests'||scenario==='revoked'){
    await tap('Requests and suggestions');
    if(scenario==='revoked'){await view('revoked-membership',p.getByText(/Removed/).last());return;}
    await view('membership-request',action('Cancel request'));
    await tap('Suggest a community');await view('suggest-community',field('Proposed name'));return;
  }
  const name=scenario==='general'?'General Campus':scenario==='open'?sample.openName:sample.name;
  if(applicant)await tap('Discover');
  await input(applicant?'Search all groups':'Search my groups',name);
  await tap(applicant?'Preview':'Open discussion');
  if(['general','open','before'].includes(scenario)){
    await view(scenario+'-community',applicant?text('Discussion unavailable'):text('Discussion'));return;
  }
  if(scenario==='composer'){
    await tap('New post');await view('post-composer',field('Title'));
    await p.waitForTimeout(450);
    async function enter(name,value){
      const control=field(name);
      await control.click();
      await p.keyboard.press('ControlOrMeta+a');
      await p.keyboard.type(value);
      await p.keyboard.press('Tab');
      console.log('Edited',name);
    }
    await enter('Title','Draft from the campus studio');
    await enter('Post text','Notes from the campus photography workshop.');
    const picker=action('Select post category');
    await reveal(picker);await picker.click();
    await text('Test · community').click();
    await tap('Clear post category');
    await picker.click();await text('Test · community').click();
    await tap('Save and exit');await tap('New post');
    const recovered=field('Title');
    await recovered.click();
    await p.waitForFunction(()=>[...document.querySelectorAll('input,textarea,flt-semantics')].some(
      e=>e.value==='Draft from the campus studio'||e.getAttribute('aria-valuetext')==='Draft from the campus studio'));
    await p.keyboard.press('Tab');
    await view('draft-recovery',recovered);
    await tap('Preview post');await view('post-category-preview',text('Test · community'));await tap('Publish');
    await shot('publication-feedback',text('Post published'));return;
  }
  if(scenario==='album'){
    await view('approved-private-community',action('New post'));
    const caption=/Open image [12] of 2/i;
    const album=p.getByRole('button',{name:caption}).or(p.getByLabel(caption)).or(p.getByText(caption)).first();
    async function positionAlbum(){
      const {width,height}=p.viewportSize();
      await p.mouse.move(width*.52,height*.65);await p.mouse.wheel(0,-5000);await p.waitForTimeout(350);
      for(let n=0;n<20;n++){
        const box=await album.boundingBox({timeout:300}).catch(()=>null);
        if(box&&box.y>=0&&box.y+box.height*.55<height-40)return box;
        await p.mouse.wheel(0,box&&box.y<0?-170:220);await p.waitForTimeout(150);
      }
      throw Error('Album outside viewport');
    }
    await positionAlbum();
    await shot('multiple-images',album,positionAlbum);
    await p.waitForTimeout(450);
    const b=await positionAlbum();
    console.log('Located album control',Math.round(b.x),Math.round(b.y),Math.round(b.width),Math.round(b.height));
    await album.evaluate(el=>el.click());
    const close=p.getByRole('button',{name:/Close photo viewer/}).or(p.getByLabel(/Close photo viewer/i)).first();
    if(!await close.waitFor({state:'attached',timeout:1600}).then(()=>true).catch(()=>false)){
      await album.focus().catch(()=>{});await p.keyboard.press('Enter');
    }
    if(!await close.waitFor({state:'attached',timeout:2000}).then(()=>true).catch(()=>false)){
      // Flutter's semantics overlay and painting viewport can scroll independently.
      // Activate the real image from its painted position, above the aligned page controls.
      const next=p.getByRole('button',{name:'Next photo',exact:true}).first();
      const nav=await next.boundingBox();
      if(nav)await p.mouse.click(p.viewportSize().width*.5,nav.y-90);
    }
    await shot('full-screen-viewer',close);
    await p.keyboard.press('ArrowRight');
    await p.getByText('2 / 2',{exact:true}).or(p.getByLabel(/Image 2 of 2/)).first().waitFor({state:'attached'});return;
  }
  if(scenario==='report'){
    const menu=action('Post options');await menu.click();await tap('Report post');
    await view('report-submission',text('Harassment or abuse'));await tap('Other');
    await shot('report-feedback',text('Report submitted.'));return;
  }
  await action('New post').waitFor({state:'attached'});
  const heading=text('What makes a campus photograph memorable?');
  if(!await reveal(heading))throw Error('Discussion fixture unavailable');
  const target=p.getByRole('button',{name:'Replies',exact:true});
  const bounds=await heading.boundingBox();
  const choices=await target.all();
  const ordered=[];
  for(const c of choices){const b=await c.boundingBox();if(b&&b.y>bounds.y)ordered.push([b.y,c]);}
  ordered.sort((a,b)=>a[0]-b[0]);if(!ordered.length)throw Error('Reply controls unavailable');
  await ordered[0][1].click();
  const reply=text('I noticed the same detail.');await reveal(reply);
  await view('comments-and-replies',reply);
  await view('reactions',action('Remove helpful'));
};
