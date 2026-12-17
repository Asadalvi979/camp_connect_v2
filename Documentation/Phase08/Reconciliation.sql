-- Operator-only intake review. Run within an authorized read-only transaction.
-- Output contains source IDs and original labels. Keep the result private.
with source_labels as (
 select collection, id, pair.key, pair.value
 from public.campus_records r
 cross join lateral jsonb_each(r.data) pair
 where (r.collection in ('accounts','profiles','resources','projects','communities')
        and pair.key in ('department','degree','semester','course','subject','academicSession',
                         'graduationYear','program','category','projectType')
        and (r.collection not in ('accounts','profiles') or pair.key <> 'category'))
    or (r.collection like 'mentorship%' and pair.key in ('topic','category'))
), preserved as (
 select collection, id, pair.key, pair.value
 from campus_private.academic_lineage l
 cross join lateral jsonb_each(l.original) pair
 where l.collection not in ('accounts','profiles') or pair.key <> 'category'
 union
 -- Phase 12 removes unsafe legacy participant projections. Keep their
 -- original catalog labels in this operator-only reconciliation report.
 select 'mentorshipRequests', l.id, pair.key, pair.value
 from campus_private.mentorship_lineage l
 cross join lateral jsonb_each(l.original) pair
 where pair.key in ('category','topic')
)
select source.collection, source.id, source.key, source.value as original_value,
 case when assignment.uid is not null and source.collection in ('accounts','profiles')
      then 'compare with current assignment'
      else 'unresolved; institutional review required' end as disposition
from (
 select * from preserved
 union
 select * from source_labels
) source
left join campus_private.academic_assignments assignment
 on source.collection in ('accounts','profiles') and assignment.uid::text=source.id
order by source.collection, source.id, source.key, source.value;
