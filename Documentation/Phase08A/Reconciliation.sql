-- Authorized operator report. Keep returned owner IDs and original claims private.
-- Read-only: an orphan account, missing value or conflicting reservation stays on hold.
with inventory as (
  select owner, original, source, classification from campus_private.cms_reconciliation
  union all
  select l.id, l.original->>'cmsId', 'held account', 'unresolved'
  from campus_private.identity_lineage l
  where l.collection='accounts' and l.disposition like 'hold:%'
    and not exists (
      select from campus_private.cms_reconciliation r
      where r.owner=l.id and r.original is not distinct from l.original->>'cmsId'
    )
)
select owner, original, source, classification
from inventory
order by classification, source, owner, original;
