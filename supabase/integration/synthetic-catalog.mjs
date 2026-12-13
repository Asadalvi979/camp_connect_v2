// Used only after localTarget() verifies an owned loopback stack, or by PGlite.
const uid = n => '08000000-0000-4000-8000-'+String(n).padStart(12,'0');
export const catalogIds = {department:uid(1),program:uid(2),course:uid(3),otherDepartment:uid(4),otherProgram:uid(5),semester:n=>uid(20+n)};
export const studentSelection = (n=4) => ({departmentId:uid(1),programId:uid(2),semesterId:catalogIds.semester(n)});
const fixtureSessions = {F24:uid(101),F23:uid(102),S25:uid(103),F20:uid(104)};
export function cmsParts(number, session='F24', program='BSSE'){
  return {admissionSessionId:fixtureSessions[session],registrationNumber:number,
    cmsId:[session,program,number].join('-')};
}
// Reserve no identity here. Select unused synthetic examples for repeatable local suites.
export async function fixtureNumbers(sql,start){
  const rows=await sql`select n::text n from generate_series(${start}::int,${start+999}::int) n
   where not exists(select from campus_private.cms_claims where cms='F24-BSSE-'||n::text) order by n::int limit 80`;
  return rows.map(r=>r.n);
}
export async function seedSyntheticCatalog(query){
  await query('insert into campus_private.catalog_fixture_mode(singleton) values(true) on conflict do nothing');
  const rows=[
    [1,'department','Test · Computing'],[4,'department','Test · Design'],
    [2,'program','Test · Software Engineering',1],[5,'program','Test · Interaction Design',4],
    [3,'course','Test · Data Systems'],...[2,4,6,8,10].map(n=>[20+n,'semester','Term '+n,2,n]),
    [40,'semester','Design studio term',5,1],[41,'offering','Test · Data Systems',24,null,3],
    ...['resource','project','community','mentorship'].map((domain,i)=>[50+i,'category','Test · '+domain,null,null,null,domain]),
  ];
  for(const [id,k,name,parent,ordinal,course,domain] of rows){
    await query(`insert into campus_private.catalog_items(id,kind,name,parent_id,ordinal,course_id,domain,active,provenance)
      values($1,$2,$3,$4,$5,$6,$7,true,'synthetic') on conflict(id) do nothing`,[uid(id),k,name,parent?uid(parent):null,ordinal??null,course?uid(course):null,domain??'']);
  }
  for(const [id,code] of [[uid(2),'BSSE'],[uid(5),'BSCS']]){
    await query("update campus_private.catalog_items set cms_code=$2 where id=$1 and provenance='synthetic' and cms_code is null",[id,code]);
  }
  for(const [code,id] of Object.entries(fixtureSessions)){
    const year=2000+Number(code.slice(1));
    const name='Test · '+(code.startsWith('F')?'Fall ':'Spring ')+year;
    await query(`insert into campus_private.catalog_items(id,kind,name,code,admission_year,active,provenance)
      values($1,'session',$2,$3,$4,$5,'synthetic') on conflict(id) do nothing`,[id,name,code,year,code!=='F20']);
  }
}
