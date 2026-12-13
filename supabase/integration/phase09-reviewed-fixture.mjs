// The original Phase 03 assertions are unchanged. Supply the administrator's
// approval which a pre-09 private membership row could not historically prove.
import assert from 'node:assert/strict';
import postgres from 'postgres';
import {localTarget} from './local-target.mjs';
import {catalogIds} from './synthetic-catalog.mjs';
const cfg=await localTarget();
const sql=postgres(cfg.DB_URL,{max:1,prepare:false,onnotice(){}});
try{
  await sql.begin(async tx=>{
    const [admin]=await tx`select a.uid from campus_private.accounts a join auth.users u on u.id=a.uid
      where a.status='Active' and a.role='Admin' and u.email='p03-admin@campconnect.invalid'`;
    assert.ok(admin);
    await tx`insert into campus_private.community_scopes(id,audience,privacy,department_id,active)
      values('p03-private','Department','Private',${catalogIds.department},true) on conflict(id) do nothing`;
    for(const name of ['student','moved']){
      const [member]=await tx`select id from auth.users where email=${'p03-'+name+'@student.riphahsahiwal.edu.pk'}`;
      assert.ok(member);
      await tx`insert into campus_private.community_memberships(community_id,uid,state,decided_by)
        values('p03-private',${member.id},'Joined',${admin.uid}) on conflict(community_id,uid)
        do update set state=excluded.state,decided_by=excluded.decided_by`;
    }
    const [group]=await tx`select data from public.campus_records where collection='communities' and id='p03-private'`;
    assert.equal(group?.data.name,'TEST private department');
    assert.equal(group.data.departmentId,catalogIds.department);
  });
  console.log('PASSED reviewed synthetic private membership setup, including an ineligible existing membership');
}finally{await sql.end();}
