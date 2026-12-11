// Fixture-only writer. Callers supply an owned local transaction or an in-memory test database.
export async function fixtureAccount(query, {uid,role='Student',status='Active',cohort=null,cms,details={}}) {
  if (role==='Admin') {
    await query("select campus_private.operator_admin($1,'Active',0,'Synthetic test operator')",[uid]);
    return;
  }
  await query(`insert into campus_private.accounts(uid,role,status,email,verified_at,legacy_cohort)
    select id,$2,$3,email,email_confirmed_at,$4 from auth.users where id=$1`,[uid,role,status,cohort]);
  await query('insert into campus_private.cms_claims(uid,cms) values($1,$2)',[uid,cms || 'TEST-'+uid]);
  await query("insert into campus_private.consents(uid,terms,guidelines) values($1,'dev-terms-1','dev-guidelines-1')",[uid]);
  await query('select campus_private.project_identity($1,$2::text::jsonb)',[uid,JSON.stringify(details)]);
}
