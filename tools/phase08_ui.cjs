// Uses the existing owned-stack guard, loopback browser restrictions and production entry.
const fs=require('node:fs'),path=require('node:path');
module.exports=async function({group,launch,shot,label,click,input,auth,password,student,synthetic,work,dir,api,page}){
  if(group==='p08-admin'||group==='p08-forms'||group==='p08-denied'){
    await launch('p03-admin@campconnect.invalid');
    if(group==='p08-denied'){
      // A session change between opening the shell and loading A08. Preserve the
      // real PostgREST status, body, RLS and UI error handling.
      const member=await auth('/auth/v1/token?grant_type=password',{email:student,password});
      await page().route(api.origin+'/rest/v1/rpc/campus_catalog',r=>r.continue({
        headers:{...r.request().headers(),authorization:'Bearer '+member.access_token}}));
      await click('Academic management');
      await shot('catalog-denied',page().getByText(/permission to perform/));return;
    }
    await click('Academic management');
    if(group==='p08-admin'){
      await shot('departments',page().getByRole('group',{name:/Test · Computing/}));
      for(const [kind,marker,name] of [['Degree programs','Test · Software Engineering','programs'],['Semesters','Term 10','semesters'],
        ['Courses','Test · Data Systems','courses'],['Course offerings','Test · Data Systems','offerings'],['Categories','Test · community','categories']]){
        await click(kind);await shot(name,page().getByRole('group',{name:new RegExp(marker)}));
      }
      await input('Search categories','absent-synthetic-record');await shot('catalog-empty',label('No categories match this view.'));
    }else{
      await click('Add department');await shot('catalog-create',label('Save proposal'));await click('Cancel');
      await label('Edit').first().click();await shot('catalog-edit',label('Save changes'));await click('Cancel');
      await label('Deactivate').first().click();await shot('deactivate-confirmation',page().getByText(/Deactivate .*\?/));
    }
  }else if(group==='p08-register'){
    await launch();await click('New here? Create an account');
    await shot('student-registration',label('Academic information'));
    await click('Select department');await shot('department-selector',label('Test · Computing'));
    await click('Test · Computing');await click('Select degree program');await shot('program-selector',label('Test · Software Engineering'));
    await click('Test · Software Engineering');await click('Select semester');await shot('semester-selector',label('Term 10'));
    await click('Term 10');await click('Alumni');await shot('alumni-registration',label('Personal information'));
    await launch(null,true);await click('New here? Create an account');
    await page().setViewportSize({width:390,height:844});await page().waitForTimeout(400);
    await page().screenshot({path:path.join(dir,'registration-large-text.png')});
  }else if(group==='p08-profiles'){
    const rich=JSON.parse(fs.readFileSync(path.join(work,'phase08-render.json'))).student;
    for(const [name,email] of [['student',rich],['alumni',synthetic.approved],['incomplete','p03-moved@student.riphahsahiwal.edu.pk']]){
      await launch(email);await click('Profile');await shot(name+'-profile',label('Edit profile'));
      if(name==='student'){
        for(const [w,h,file] of [[320,740,'profile-compact'],[768,1024,'profile-tablet']]){
          await page().setViewportSize({width:w,height:h});await page().waitForTimeout(350);await page().screenshot({path:path.join(dir,file+'.png')});
        }
        await page().setViewportSize({width:1440,height:960});await click('Edit profile');await shot('edit-profile',label('Profile photo'));
        await page().getByText('Request academic correction',{exact:true}).first().click();
        await shot('academic-correction',label('Request review'));
      }
    }
  }else throw Error('Unknown capture group');
};
