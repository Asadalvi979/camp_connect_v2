// Exercise the normal Flutter entry on the guarded local stack. Keep secrets out of captures.
const fs=require('node:fs'), path=require('node:path'), assert=require('node:assert/strict');
module.exports=async function({group,launch,label,work,dir,auth,password,api,key,page}){
  const member='p03-student@student.riphahsahiwal.edu.pk';
  const text=s=>page().getByText(s,{exact:false}).or(page().getByLabel(s,{exact:false})).first();
  async function tap(s){const e=label(s);try{await e.waitFor({state:'attached',timeout:12000});}
    catch(error){console.error('FAILED public control',s);throw error;}await e.evaluate(n=>(n.closest('[role=button],[role=radio]')||n).click());}
  async function scrollForm(direction) {
    const {width,height}=page().viewportSize();
    await page().mouse.move(width*.73,height*.71);
    await page().mouse.wheel(0,direction*2800);
    await page().waitForTimeout(350);
  }
  async function shot(name,role,mark,sizes=[[1440,900],[390,844]]){
    await mark.waitFor({state:'attached'});
    for(const [w,h] of sizes){
      await page().setViewportSize({width:w,height:h});await page().waitForTimeout(400);
      const file=name+'-'+w+'.png';await page().screenshot({path:path.join(dir,file),timeout:12000});
      console.log('Captured',name,role,w+'x'+h,file);
    }
    await page().setViewportSize({width:1440,height:900});await page().waitForTimeout(350);
  }
  async function typeFocused(value){
    await page().waitForFunction(()=>document.activeElement?.matches('input,textarea'));
    await page().waitForTimeout(150);
    await page().keyboard.press('ControlOrMeta+a');
    await page().keyboard.type(value,{delay:14});
    await page().waitForFunction(expected=>document.activeElement?.value===expected,value,{timeout:6000});
  }
  async function login(email){
    const field=page().getByRole('textbox',{name:/Email address/i}).first();
    await field.click();await typeFocused(email);
    await page().keyboard.press('Tab');
    await page().waitForFunction(()=>{const e=document.activeElement;return e?.type==='password'||e?.getAttribute('aria-label')?.toLowerCase().includes('password');});
    await typeFocused(password);await page().keyboard.press('Tab');
    const exchange=page().waitForResponse(r=>r.request().method()==='POST'&&r.url().includes('/auth/v1/token'),{timeout:14000});
    await tap('Log in');
    const settled=await exchange.catch(()=>null);
    if(settled){
      const reply=await settled.json().catch(()=>({}));
      const category=['invalid_credentials','email_not_confirmed','over_request_rate_limit'].includes(reply.error_code)?reply.error_code:'other';
      console.log('Local password exchange',settled.status(),category);
    } else if(group!=='auth-challenge'){
      throw Error('Missing local password response');
    }
  }
  if(group==='auth-overview'){
    await launch();await shot('login','public',label('Welcome back'),[[1440,900],[320,640],[390,844],[768,1024],[1024,768],[1920,1080]]);
    await tap('New here? Create an account');await shot('student-registration','student',text('Personal information'));
    await tap('Alumni');await shot('alumni-registration','alumni',text('Use historical admission'));
    await scrollForm(1);await tap('Continue');await scrollForm(-1);
    await shot('registration-validation','alumni',text('highlighted fields'));
    await launch();await tap('Log in');await shot('login-validation','public',text('required'),[[360,800]]);
    await launch(null,true);await page().keyboard.press('Tab');await shot('large-text-login','public',text('Welcome back'),[[390,844]]);
  }else if(group==='auth-recovery'){
    const email='otp-review-'+Date.now()+'@student.riphahsahiwal.edu.pk';
    const {execFileSync}=require('node:child_process');
    const settingsScript="import runpy,sys;m=runpy.run_path('tools/phase03.py');print(m['settings'](m['workspace'](sys.argv[1]))['MAILPIT_URL'])";
    const mail=execFileSync('python3',['-c',settingsScript,path.basename(work)],{encoding:'utf8'}).trim();
    assert.ok(['127.0.0.1','localhost','[::1]'].includes(new URL(mail).hostname));
    const {otpFor}=await import('../supabase/integration/transport.mjs');
    const seen=new Set(),since=Date.now();
    await auth('/auth/v1/signup',{email,password});const signupCode=await otpFor({MAILPIT_URL:mail},email,since,seen);
    await launch();await login(email);await label('Verify email').waitFor({state:'attached'});
    const field=page().getByRole('textbox',{name:/Verification code/}).first();
    await field.click();await page().waitForFunction(()=>document.activeElement?.matches('input,textarea'));
    await page().keyboard.insertText(signupCode);
    const verified=page().waitForResponse(r=>r.request().method()==='POST'&&r.url().includes('/auth/v1/verify'));
    await page().keyboard.press('Enter');assert.equal((await verified).status(),200);
    await text('Join your campus').waitFor({state:'attached'});
    console.log('PASSED real signup OTP pasted and verified by keyboard; incomplete account routed to registration');
    await launch();await tap('Forgot password?');await shot('recovery-request','public',label('Send recovery code'));
    const address=page().getByRole('textbox',{name:/Email address/}).first();await address.click();
    await page().keyboard.type(email,{delay:10});await page().keyboard.press('Tab');
    const recoveryTime=Date.now();await tap('Send recovery code');
    await shot('recovery-form','member',label('Update password'));
    const recoveryCode=await otpFor({MAILPIT_URL:mail},email,recoveryTime,seen);
    assert.match(recoveryCode,/^[0-9]{6}$/);
    console.log('PASSED recovery request through Flutter and local numeric email delivery');
    const replacement=require('node:crypto').randomBytes(24).toString('base64url')+'a9!';
    for(const [name,value] of [['Recovery code',recoveryCode],['New password',replacement],['Confirm password',replacement]]){
      const field=page().getByLabel(new RegExp('^'+name+'(?:\\s|,|$)','i')).first();
      await field.click();
      await page().waitForFunction(()=>document.activeElement?.matches('input,textarea'));
      await page().keyboard.insertText(value);
      await page().waitForFunction(expected=>document.activeElement?.value===expected,value);
      await page().keyboard.press('Tab');
    }
    await tap('Update password');
    await text('Password updated.').waitFor({state:'attached'});
    const restored=await auth('/auth/v1/token?grant_type=password',{email,password:replacement});
    assert.equal(restored.user.email,email);
    console.log('PASSED completed password recovery and authenticated with the replacement credential');
  }else if(group==='auth-status'){
    const fixture=JSON.parse(fs.readFileSync(path.join(work,'phase07-render.json')));
    for(const [name,email,mark] of [['pending','p03-pending@campconnect.invalid','Pending Admin Review'],['needs-information',fixture.info,'Needs Information'],['rejected','p03-rejected@campconnect.invalid','Rejected'],['suspended','p03-suspended@student.riphahsahiwal.edu.pk','Suspended']]){
      await launch(email);await text(mark).waitFor({state:'attached'});
      if(name!=='suspended') await text('Review history').waitFor({state:'attached'});
      await shot(name,name==='suspended'?'restricted':'applicant',text(mark));
    }
  }else if(group==='auth-routing'){
    const active=JSON.parse(fs.readFileSync(path.join(work,'phase12-render.json')));
    for(const [role,email,mark] of [['student',active.student,'Campus feed'],['alumni',active.mentor,'Campus feed'],['admin','p03-admin@campconnect.invalid','Academic management']]){
      await launch();
      const exchange=page().waitForResponse(r=>r.request().method()==='POST'&&r.url().includes('/auth/v1/token'));
      await login(email);assert.equal((await exchange).status(),200);
      console.log('PASSED password exchange for',role);
      await page().waitForFunction(email=>JSON.parse(localStorage.getItem('sb-127-auth-token')||'{}').user?.email===email,email);
      try{await text(mark).waitFor({state:'attached',timeout:26000});}catch(error){console.error('FAILED trusted route marker for',role);throw error;}console.log('PASSED trusted route for',role);
      if(role==='admin')await shot('provisioned-admin-entry','admin',text(mark));
    }
  }else{
    const email='otp-ui-'+Date.now()+'@student.riphahsahiwal.edu.pk';
    await auth('/auth/v1/signup',{email,password});await launch();await login(email);
    await shot('otp','student',text('Verify email'));
    const input=page().getByRole('textbox',{name:/Verification code/}).first();
    await input.click();await page().waitForFunction(()=>document.activeElement?.matches('input,textarea'));
    await page().keyboard.insertText('000000');
    await page().waitForFunction(()=>document.activeElement?.value==='000000');
    const attempt=page().waitForResponse(r=>r.request().method()==='POST'&&r.url().includes('/auth/v1/verify'));
    await page().keyboard.press('Enter');assert.ok([400,403].includes((await attempt).status()));
    console.log('PASSED invalid code denied by local Auth');
    await text('invalid or has expired').waitFor({state:'attached'});
    // Exclude all typed codes before exporting evidence.
    await input.click();await page().waitForFunction(()=>document.activeElement?.matches('input,textarea'));await page().keyboard.press('ControlOrMeta+a');await page().keyboard.press('Backspace');await page().keyboard.press('Tab');
    await shot('otp-invalid','student',text('invalid or has expired'));
    await launch(null,false,async p=>p.route('**/auth/v1/token**',route=>route.abort('failed')));
    await login(member);const feedback=text('connection').or(text('Sign-in failed')).or(text('temporarily unavailable')).first();
    await shot('connection-failure','public',feedback);
  }
};
