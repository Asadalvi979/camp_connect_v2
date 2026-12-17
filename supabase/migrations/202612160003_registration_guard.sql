-- Supabase Auth invokes this policy only on a real new-user request. The
-- existing registration trigger and unique indexes still decide ownership.
create function public.campus_registration_guard(event jsonb)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  form jsonb := event #> '{user,user_metadata,registration}';
  suffix text := form->>'registrationNumber';
  canonical text;
  rejection constant text := 'Registration could not continue. Check your registration details or contact campus support.';
begin
  -- Auth also creates identities without an inline CampConnect application.
  if form is null then return '{}'::jsonb; end if;
  if jsonb_typeof(form->'registrationNumber') is distinct from 'string'
     or suffix collate "C" !~ '^[0-9]{4}$' then
    return jsonb_build_object('error',jsonb_build_object('http_code',422,'message',rejection));
  end if;
  select s.code || '-' || p.cms_code || '-' || suffix into canonical
    from campus_private.catalog_items s, campus_private.catalog_items p
    where s.id = (form->>'admissionSessionId')::uuid and s.kind = 'session'
      and p.id = (form->>'programId')::uuid and p.kind = 'program'
      and p.parent_id = (form->>'departmentId')::uuid;
  if canonical is null or (form ? 'cmsId' and
      upper((form->>'cmsId') collate "C") is distinct from canonical) then
    return jsonb_build_object('error',jsonb_build_object('http_code',422,'message',rejection));
  end if;
  if exists(select from campus_private.cms_claims
            where lower(cms collate "C") = lower(canonical collate "C") and released_at is null) then
    return jsonb_build_object('error',jsonb_build_object('http_code',409,'message',rejection));
  end if;
  return '{}'::jsonb;
exception when invalid_text_representation then
  return jsonb_build_object('error',jsonb_build_object('http_code',422,'message',rejection));
end $$;
revoke all on function public.campus_registration_guard(jsonb) from public, anon, authenticated, service_role;
grant execute on function public.campus_registration_guard(jsonb) to supabase_auth_admin;
