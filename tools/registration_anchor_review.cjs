// The launcher checks the disposable project and restricts every browser origin.
const assert = require('node:assert/strict');
const path = require('node:path');
const fs = require('node:fs');
const {createHash} = require('node:crypto');

module.exports = async function ({group, launch, label, page, dir, auth, password, api, key}) {
  const mode = group.slice('anchor-'.length);
  const widths = {360:800,390:844,768:1024,1440:900};
  const width = Number(mode) || (mode === 'large' ? 390 : 1440);
  const height = widths[width];
  const captures = [];
  const events = [];
  const errors = [];
  let step = 'launch', hold = mode === 'retry', held;
  const prepared = [];
  let admin;
  async function catalogWrite(command,item) {
    const response = await fetch(new URL('/rest/v1/rpc/campus_catalog_write',api),{
      method:'POST',headers:{apikey:key,Authorization:'Bearer '+admin.access_token,'Content-Type':'application/json'},
      body:JSON.stringify({command,item,reason:'Phase 12C isolated registration layout review'})});
    assert.ok(response.ok,'Catalog '+command+' returned '+response.status);
    return response.json();
  }
  try {
    if(mode==='long') {
      admin=await auth('/auth/v1/token?grant_type=password',{email:'p03-admin@campconnect.invalid',password});
      for(let year=2031;year<=2039;year++) {
        const entry=await catalogWrite('create',{kind:'session',name:'Review session '+year,code:'F'+String(year).slice(2),admissionYear:year});
        prepared.push(await catalogWrite('activate',{id:entry.id,revision:entry.revision}));
      }
    }
    await launch(null,mode==='large',async p=>{
      p.on('console',m=>{if(/overflowed by .*pixels|EXCEPTION CAUGHT BY (?:WIDGETS|RENDERING)/i.test(m.text())) errors.push('Flutter layout');});
      p.on('pageerror',()=>errors.push('Browser exception'));
      p.on('response',r=>{if(r.request().method()==='POST' && r.url().includes('/rpc/campus_cms_options'))events.push({kind:r.request().postDataJSON().kind_name,status:r.status()});});
      await p.route('**/rpc/campus_cms_options',r=>{
        if(hold && r.request().postDataJSON()?.kind_name==='session'){held=r;return;}
        return r.fallback();
      });
    });
    const p=page();
    p.setDefaultTimeout(10000);
    await p.setViewportSize({width,height});
    const menu=kind=>p.locator('[flt-semantics-identifier="registration-'+kind+'-menu"]');
    const option=(kind,name)=>menu(kind).getByText(name,{exact:false}).first();
    const trigger=name=>p.getByRole('button',{name,exact:true}).first();
    async function position(locator) {
      await locator.waitFor({state:'attached'});
      for(let i=0;i<20;i++) {
        const b=await locator.boundingBox();
        if(b && b.y>=12 && b.y+b.height<=height-24) {
          if(b.y<height*.55 || i>1) return b;
        }
        await p.mouse.move(width*.55,height*.55);
        await p.mouse.wheel(0,b?Math.max(-500,Math.min(500,b.y-height*.38)):260);
        await p.waitForTimeout(130);
      }
      throw Error('Trigger outside viewport');
    }
    async function tap(loc) {
      const b=await loc.boundingBox();
      assert.ok(b);
      if(mode==='360') await p.touchscreen.tap(b.x+b.width/2,b.y+b.height/2);
      else await loc.click();
    }
    async function shot(name) {
      await p.waitForTimeout(120);
      const file=name+'.png';
      const bytes=await p.screenshot({path:path.join(dir,file)});
      captures.push({scenario:name,role:mode==='alumni'?'Alumni':'Public / Student',viewport:width+'x'+height,file,sha256:createHash('sha256').update(bytes).digest('hex')});
    }
    async function open(kind,name,expected) {
      step=kind+' open';
      const field=trigger(name);
      await position(field);
      const a=await field.boundingBox();
      const clip={x:2,y:2,width:5,height:5};
      const before=await p.screenshot({clip});
      await tap(field);
      await menu(kind).waitFor({state:'visible'});
      if(expected) await option(kind,expected).waitFor();
      const b=await menu(kind).boundingBox(),now=await field.boundingBox();
      assert.ok(Math.abs(a.y-now.y)<2,'Opening moved the form');
      assert.ok(Math.abs(b.x-now.x)<2 && Math.abs(now.width-b.width)<2,'Horizontal anchor or width');
      assert.ok(Math.abs(b.y-now.y-now.height)<=4,'Menu below field: '+JSON.stringify({field:now,menu:b}));
      assert.ok(b.height<=265 && b.height>0,'Menu height '+b.height);
      assert.equal(await p.getByRole('dialog').count(),0);
      assert.ok(now.height>=48,'Field hit target below 48');
      assert.ok(before.equals(await p.screenshot({clip})),'Background dimming');
      console.log('PASSED anchor',kind,'field',JSON.stringify(now),'menu',JSON.stringify(b));
    }
    async function choose(kind,name) {
      step='select '+kind;
      await tap(option(kind,name));
      await menu(kind).waitFor({state:'detached'});
      await trigger(name).waitFor({state:'attached'});
    }
    await label('Log in').waitFor();
    if (widths[mode]) await shot('login-'+width);
    await label('New here? Create an account').click();
    if(mode==='alumni') await label('Alumni').click();
    if(widths[mode] || mode==='large') await shot('registration-'+mode);
    if(mode==='retry') {
      await open('session','Select admission session');
      await label('Retry').waitFor({timeout:13000});
      assert.ok(held);await shot('catalog-timeout');
      hold=false;await held.abort();await label('Retry').click();
      await option('session','Test · Fall 2024').waitFor();
      await shot('catalog-recovered');await choose('session','Test · Fall 2024');
      console.log('PASSED bounded timeout and real catalog recovery');
    } else if(mode==='long') {
      await open('session','Select admission session','Review session 2031');
      const panel=menu('session'),box=await panel.boundingBox();
      const first=option('session','Review session 2031'),before=await first.boundingBox();
      await p.mouse.move(box.x+box.width/2,box.y+box.height/2);await p.mouse.wheel(0,410);await p.waitForTimeout(300);
      const after=await first.boundingBox();
      assert.ok(!after || after.y<before.y-20,'Long list scrolled inside menu');
      await shot('long-scrolled');
      await p.mouse.wheel(0,-1200);await p.waitForTimeout(250);
      const search=panel.getByRole('textbox').first();
      await search.click();await p.keyboard.insertText('no such session');await panel.getByText('No matching options.').waitFor();
      await p.keyboard.press('ControlOrMeta+a');await p.keyboard.insertText('2039');await choose('session','Review session 2039');
      console.log('PASSED stored long catalog, scrolling, empty search and inline filter');
    } else {
      await position(trigger('Select admission session'));
      if(mode==='1440') await shot('01-session-closed');
      await open('session','Select admission session','Test · Fall 2024');
      assert.equal(await menu('session').getByRole('textbox').count(),0);
      if(mode==='1440') assert.ok((await menu('session').boundingBox()).height<200);
      await shot('02-session-open');await choose('session','Test · Fall 2024');await shot('03-session-selected');
      await open('session','Test · Fall 2024','Test · Fall 2024');
      const selected=menu('session').locator('[aria-current="true"],[aria-selected="true"]').first();
      await selected.waitFor({state:'attached'});
      if(mode==='390'){
        await p.keyboard.press('ArrowDown'); await p.keyboard.press('Enter');
        await menu('session').waitFor({state:'detached'});
        await open('session','Test · Spring 2025','Test · Fall 2024');
        await choose('session','Test · Fall 2024');
      } else {
        await p.keyboard.press('Escape');await menu('session').waitFor({state:'detached'});
      }
      await open('program','Select degree program','Test · Software Engineering');
      await shot('degree-open');
      if(mode==='1440') {
        await menu('program').getByText('Filter by department').click();
        await menu('program').getByText('Test · Design',{exact:true}).click();
        assert.equal(await option('program','Test · Software Engineering').count(),0);
        await choose('program','Test · Interaction Design');
        await open('program','Test · Interaction Design','Test · Software Engineering');
      }
      await choose('program','Test · Software Engineering');
      await p.getByLabel(/Read-only CMS prefix: F24-BSSE-/).or(p.getByText('F24-BSSE-',{exact:true})).first().waitFor({state:'attached'});
      const suffix=p.getByRole('textbox',{name:/CMS ID|registration number/i}).first();
      await position(suffix);await suffix.click();await p.keyboard.insertText('0044');
      await p.waitForFunction(()=>document.activeElement?.value==='0044');
      await p.keyboard.press('Tab');await shot('combined-cms');
      if(mode!=='alumni'){
        await open('semester','Select semester','Term 4');
        await shot('semester-open'); await choose('semester','Term 4');
      } else assert.equal(await trigger('Select semester').count(),0);
      const count=events.length;
      await open('session','Test · Fall 2024','Test · Fall 2024');
      await p.mouse.click(2,2);await menu('session').waitFor({state:'detached'});
      assert.equal(events.length,count);
      assert.ok(events.some(r=>r.kind==='session' && r.status===200));
      console.log('PASSED one-interaction selection, prefix, leading zeros, dismissal and warm catalog');
    }
    assert.deepEqual(errors,[]);
    fs.writeFileSync(path.join(dir,'index.json'),JSON.stringify(captures,null,2));
  } catch(e) {
    console.error('FAILED anchor review',step,e.name,String(e.message).split('\n')[0].slice(0,220),String(e.stack).match(/registration_anchor_review.cjs:\d+/)?.[0]);
    throw e;
  } finally {
    for(const row of prepared) await catalogWrite('deactivate',{id:row.id,revision:row.revision});
  }
};
