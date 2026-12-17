export const historyOwner='40000000-0000-4000-8000-000000000001',historyMember='40000000-0000-4000-8000-000000000002';
export async function seedProjectHistory(sql,fixtureAccount){
  for(const uid of [historyOwner,historyMember]){
    await sql.query('insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())',[uid,uid+'@student.riphahsahiwal.edu.pk']);
    await fixtureAccount(sql.query.bind(sql),{uid});
  }
  const row=(key,id,data)=>sql.query('insert into public.campus_records values($1,$2,$3::text::jsonb)',[key,id,JSON.stringify(data)]);
  const base={ownerId:historyOwner,title:'Historical team',description:'A campus project',skills:'Flutter',roles:'Designer',capacity:2,status:'Open',visibility:'Published',createdAt:100,updatedAt:200,members:[historyOwner,historyMember]};
  await row('projects','valid',base);await row('projectApplications','evidence',{ownerId:historyOwner,applicantId:historyMember,projectId:'valid',status:'Accepted',message:'Historical application',createdAt:105,updatedAt:120});
  await row('projects/valid/messages','comment',{authorId:historyMember,content:'Historical collaboration',createdAt:130});
  await row('projects/valid/messages','legacy-file',{authorId:historyMember,content:'Attached',fileUrl:'legacy-private-locator',createdAt:135});
  await row('projects','unproven',base);await row('projects','oversold',{...base,capacity:1});
  await row('projects','duplicate-roster',{...base,members:[historyOwner,historyOwner]});
  await row('projects','unknown-owner',{...base,ownerId:'unverified'});
}
