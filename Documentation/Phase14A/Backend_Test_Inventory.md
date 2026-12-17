# Embedded backend test inventory

Command `npm --prefix supabase test` with per-process TAP capture. Node v22.22.1, 2026-12-17T06:28:35.276Z through 2026-12-17T06:35:41.363Z, exit 0. Base revision `97c138f8c6f8e66a65069421650973cdb5adf452`. Each test file has a recorded input hash.

25 separate files, totals {'passed': 45, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. The Phase 14 receipt retained only the final six named results. The original command ran each file in its own Node process. Summing the final TAP summary of just one process loses all preceding files.

The first Phase 14A collection attempts encountered EPERM collecting child output. Their inventories remain in Receipts and contribute zero cases to the qualified run. The collector regression covers nested leaves, skipped and todo cases, cancellation and interrupted streams. [Full inventory](Receipts/backend-final/inventory.json) · [Collector tests](Receipts/inventory-collector.tap)

## academic_catalog.test.mjs

Exit 0. {'passed': 4, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/academic_catalog.test.mjs.tap)

- passed · FR-118 role restrictions and minimal registration projection
- passed · Typed scope, uniqueness, lifecycle, audit history, stale revisions and category domains
- passed · Import validates the entire batch before staging, leaves proposals private
- passed · Registration checks the chain; declarations and display edits cannot grant department eligibility

## academic_publication.test.mjs

Exit 0. {'passed': 2, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/academic_publication.test.mjs.tap)

- passed · F05 catalog, file version, consent, current ownership and revision survive failed edits
- passed · Report remains private, reviewed documents stay visible and restriction notifies only the uploader

## academic_validation.test.mjs

Exit 0. {'passed': 5, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/academic_validation.test.mjs.tap)

- passed · Structural validation of a real synthetic docx package
- passed · Structural validation of a real synthetic pptx package
- passed · Structural validation of a real synthetic xlsx package
- passed · A09 exact decimal byte boundaries and basic format controls
- passed · Office decompression is bounded by each advertised part size

## account_management.test.mjs

Exit 0. {'passed': 3, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/account_management.test.mjs.tap)

- passed · F01 and F02 require recorded academic fields and preserve the generated identifier
- passed · hidden values remain owner-only and visibility is editable on incomplete legacy profiles
- passed · deletion and graduation requests are owned and preserve existing relationships

## accounts.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/accounts.test.mjs.tap)

- passed · registration, approval and cross-feature access

## administration.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/administration.test.mjs.tap)

- passed · administration

## communities.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/communities.test.mjs.tap)

- passed · communities

## community_governance.test.mjs

Exit 0. {'passed': 2, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/community_governance.test.mjs.tap)

- passed · F06/F10 default enrolment, suggestion, private review, one-level thread, reactions, reporting and revocation
- passed · new publication requires fully bounded PNG bytes and a matching content hash

## demo.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/demo.test.mjs.tap)

- passed · local demo creates the six roles and preserves review changes on rerun

## direct_policy.test.mjs

Exit 0. {'passed': 3, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/direct_policy.test.mjs.tap)

- passed · FR-104 sender cap, recipient cooldown, independent withdrawal and stale decision
- passed · FR-060,116 account hides, guessed receipts, double block and deletion
- passed · FR-117 global removal excludes exactly 24 hours by the server clock

## direct_reconciliation.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/direct_reconciliation.test.mjs.tap)

- passed · FR-059,060,062,117 historical permission, server time and quarantine

## home.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/home.test.mjs.tap)

- passed · home

## identity.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/identity.test.mjs.tap)

- passed · identity domains, projections, trusted grants and fail-closed roles

## mentorship.test.mjs

Exit 0. {'passed': 2, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/mentorship.test.mjs.tap)

- passed · F08, availability, six states, revisions and independently authorized chat
- passed · FR-098 rate controls and F08 decisions use the original operation during receipt recovery

## mentorship_sessions.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/mentorship_sessions.test.mjs.tap)

- passed · mentorship sessions

## messaging.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/messaging.test.mjs.tap)

- passed · messaging

## notifications.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/notifications.test.mjs.tap)

- passed · notifications

## pdf_preview_host.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/pdf_preview_host.test.mjs.tap)

- passed · closing the PDF frame or switching accounts fences an in-flight browser response

## pdf_range.test.mjs

Exit 0. {'passed': 2, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/pdf_range.test.mjs.tap)

- passed · single PDF ranges, invalid inputs, clipping and large decimals
- passed · verified slice checks bytes outside the interval, upstream status and full size

## post_photos.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/post_photos.test.mjs.tap)

- passed · post photo publication, storage policies, replay, moderation and cleanup

## project_reconciliation.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/project_reconciliation.test.mjs.tap)

- passed · historical project import preserves identities, acceptance and held originals

## projects.test.mjs

Exit 0. {'passed': 2, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/projects.test.mjs.tap)

- passed · structured project lifecycle, confidentiality, last seat and durable operations
- passed · directory pages are stable and acceptance rechecks the currently advertised role

## recommendations.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/recommendations.test.mjs.tap)

- passed · recommendations

## resources.test.mjs

Exit 0. {'passed': 1, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/resources.test.mjs.tap)

- passed · resources

## structured_cms.test.mjs

Exit 0. {'passed': 5, 'failed': 0, 'skipped': 0, 'cancelled': 0, 'todo': 0}. [Sanitized TAP](Receipts/backend-final/structured_cms.test.mjs.tap)

- passed · CMS-01 server reconstruction, exact ASCII text and compatible references
- passed · Archived Alumni intake retains approved cohort and program snapshots; status and claim survive edits
- passed · Admin session lifecycle validates the term and year and public options exclude proposals
- passed · CMS import accepts parent-first proposals and never publishes session or degree codes during validation
- passed · Operator reconciliation retains a held legacy account without a reservation

