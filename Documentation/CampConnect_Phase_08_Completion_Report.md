# CampConnect Phase 08 completion report

## 1. Executive summary

Phase 08 delivers the private relational academic catalog, Admin screen A08, registration selectors and reviewed academic corrections. A fresh database exposes no invented university offerings. A Student's choice of department at registration does not grant departmental access. Historical labels and Auth identifiers survive migration. The institutional catalog and FR-111 private community access remain release gates.

## 2. Starting repository and test baseline

Work continued on `main` at `c01d3bb72054c6c0f8ec11ec0e975ed85b8020b6`. The index was empty and the working tree already contained tracked and untracked Phase 06B/07 work. The SRS v1.3 checksum matched `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. Before implementation, locked offline resolution, Flutter analysis, 104 Flutter tests and 17 embedded tests across 15 files passed. Previously reported physical and platform evidence was not carried forward as new runtime testing.

## 3. Implemented relational catalog

Six kinds share a stable UUID, lifecycle and audit representation. Departments and courses are independent records. Programs belong to departments, semesters belong to programs, and offerings link semesters to reusable courses. Four category domains share the same administration workflow. This refines the Phase 02 logical entities into one constrained relation and avoids six copies of the same lifecycle implementation. [Implemented ERD](Phase08/catalog.html) · [Editable source](Phase08/catalog.erd.json)

## 4. Table inventory and migrations

| Private relation | Purpose |
|---|---|
| `catalog_items` | Typed hierarchy, canonical code, name, description, ordinal where applicable, sort order, provenance, lifecycle, revision and timestamps |
| `catalog_events` | Actor, target, operation, reason, time and before/after values |
| `catalog_fixture_mode` | Empty on installation. Only explicitly provisioned disposable fixtures mark local synthetic values available. |
| `academic_assignments` | One current academic association per canonical UUID, with optional reviewer |
| `academic_requests` | Member-owned proposed change, expected version, review disposition and prior-assignment snapshot |
| `academic_lineage` | Source collection, original ID and historical fields, including unresolved text |

The read model `catalog_availability` evaluates effective activity. Four forward migrations implement the catalog, synchronize existing published profile fields, correct shared-trigger/review validation, and give queued assignments a fresh read after a concurrent catalog change. Earlier migration files retain their history. [004 catalog](../supabase/migrations/202612120004_academic_catalog.sql) · [005 projection](../supabase/migrations/202612120005_academic_projection.sql) · [006 review correction](../supabase/migrations/202612120006_academic_chain_trigger.sql) · [007 snapshot](../supabase/migrations/202612120007_catalog_selection_snapshot.sql)

## 5. Department, program, semester and course relationships

Composite foreign keys constrain each parent kind. Scoped indexes reject normalized duplicate names and codes, repeated semester numbers in one program and duplicate course/semester offerings. Term numbers are program-specific. The tests use a tenth term and one course in two offerings. Retiring an ancestor or course removes its descendants or offerings from new selection without deleting their IDs. Selected chains are revalidated by the database.

## 6. Managed category architecture

Resource, project, community and mentorship categories have separate uniqueness scopes. The picker accepts a domain filter. Trusted writers have a domain-aware availability check. Existing publication contracts still persist legacy labels. Resource publication still enforces the legacy 1–8 range, and mentorship persists a text topic. The active registration catalog has no eight-semester ceiling. Final bindings belong to community Phase 09, discovery Phase 10, resources Phase 11, mentorship Phase 12 and projects Phase 13. No existing frozen submission payload was converted.

## 7. Authorization policies

| Actor | Authorized catalog access |
|---|---|
| Anonymous, pending, suspended, deactivated or stale session | Public registration projection for available departments, programs and semesters |
| Current Active member | Available catalog lookups including courses, offerings and domain categories; own permitted academic correction |
| Current Active Admin | Management projection, staging, validated lifecycle transitions and assignment reviews |
| App client using direct table access | No direct catalog DML or access to the private schema |

The server checks the current account role, status and session. The Admin catalog introduces no grant over private conversations or verification evidence. Management authorization applies to transaction execution as well as screen entry.

## 8. Academic eligibility and correction workflow

Registration creates a declaration. S06 displays the current assignment and preserves a historical label when no mapping exists. The editor submits optional personal/professional fields through the existing profile writer. A separate correction requests a compatible catalog chain with an explanation and expected account version. The Admin verifies evidence and accepts or declines with a reason. Acceptance retains prior assignment data, records the decision, updates projections and advances the canonical version and epoch. The old session loses protected access. Graduation clears current semester and verification while preserving academic history and identity. Department joins and discussion commands require a verified department and a community explicitly bound to that UUID. Direct community reads and files remain under R1.

## 9. Official catalog import and approval procedure

Obtain an approved, versioned source and steward. Replace the template's example identifiers and placeholders. Supply parents before their children. A08 validates a batch with real database constraints, stages proposals transactionally and requires a separate reviewed activation. Import is deliberately absent from automatic deployment seeding. The authorized catalog remains empty until a steward takes those actions. [Import template](Phase08/catalog-import-template.json) · [Stewardship procedure](Phase08/Catalog_operations.md)

## 10. Legacy migration and reconciliation

The migration preserves original academic fields in private lineage. The [reconciliation query](Phase08/Reconciliation.sql) also lists surviving legacy source fields such as mentorship topics and project types. Case similarity never creates an entitlement. Account-owned SQLite drafts and receipt payloads retain their original values. The rehearsal compared seven historical IDs and original academic labels, three canonical identity mappings, four held mappings, nine related/audit records and restricted historical announcement targeting. The academic tables started with zero inferred assignments and zero catalog rows. Original identity holds still require operator reconciliation. [Rehearsal](../supabase/integration/rehearse.mjs)

## 11. A08 Admin management

The Admin shell provides search, effective status filtering, category domain filtering, pagination, create/edit forms, lifecycle confirmation with reason, import and an assignment review queue. Rows adapt to narrow screens by moving actions below their record. Parent context, synthetic/proposed status, loading, retry, empty and permission-denied states are explicit. Stale revisions require refresh. [Screen source](../lib/features/academic_management.dart)

## 12. Reusable academic selectors

The typed repository returns catalog identifiers and paginated projections. Department changes clear incompatible programs, semesters and offerings. Re-selecting the same parent retains its children. Search, keyboard focus, connection retry, inactive selections and long names are covered by the Flutter harness. The profile correction form initializes from the owner's recorded assignment. [Repository](../lib/backend/academic_catalog.dart) · [Selectors](../lib/features/academic_selectors.dart)

## 13. Registration and profile integration

F01 requires a compatible active department, degree program and semester. F02 supports mapped active programs or a historical program for applicant review. Needs Information preserves the requested-field restriction and the existing approval path. Account registration retains the exact Student domain, full CMS identifier, consent, numeric OTP and Alumni isolation. S02 links to the two versioned provisional policy documents. Academic verification and official policy text still require institutional approval.

## 14. Phase 07 visual refinements

S02 groups personal information, academics and security. S06 uses a constrained profile header with adjacent actions, section cards, optional field visibility and actionable own-profile empty states. The editor groups photo, education, professional fields and privacy. Skills and interests support explicit add/remove operations, with the existing text payload retained until edited. Sidebar spacing and icon alignment preserve 48-pixel targets. The Admin sidebar is 280 pixels wide to accommodate its longest destination; the member sidebar remains 218 pixels wide. Announcements fits on one line at normal desktop scale. The Home design, carousel and historical preview entries remain available.

## 15. Before-and-after screenshot paths

| Surface | Phase 07 | Phase 08 desktop | Phase 08 mobile |
|---|---|---|---|
| Student profile and sidebar | [Before](Phase07/screenshots/student-profile-desktop.png) | [After](Phase08/screenshots/student-profile-desktop.png) | [After](Phase08/screenshots/student-profile-mobile.png) |
| Alumni profile | [Before](Phase07/screenshots/alumni-profile-desktop.png) | [After](Phase08/screenshots/alumni-profile-desktop.png) | [After](Phase08/screenshots/alumni-profile-mobile.png) |
| Edit profile | [Before](Phase07/screenshots/edit-profile-desktop.png) | [After](Phase08/screenshots/edit-profile-desktop.png) | [After](Phase08/screenshots/edit-profile-mobile.png) |
| Registration | [Before](Phase07/screenshots/student-registration-mobile.png) | [Student](Phase08/screenshots/student-registration-desktop.png) | [Alumni](Phase08/screenshots/alumni-registration-mobile.png) |
| A08 | New screen | [Departments](Phase08/screenshots/departments-desktop.png) | [Departments](Phase08/screenshots/departments-mobile.png) |

The 45 verified PNGs include all six catalog kinds, create/edit forms, deactivation, empty/denied states, dependent selectors, academic corrections, incomplete profiles, a compact phone, tablet and large-text registration. The denial capture uses a real ordinary-member JWT for the catalog read from an already open test shell. PostgREST returns the actual permission error. [All screenshots](Phase08/screenshots/)

## 16. SQLite and receipt preservation

The catalog adds no SQLite table, queued write, draft rewrite or offline replica. Account-scoped storage, epochs, operation IDs and frozen submission payloads retain their existing contracts. Eleven Chrome SQLite checks and seventeen real receipt checks passed, including reload, account switching, revoked membership and failed submissions. Catalog availability is validated online.

## 17. Actual Flutter and backend test results

Final analysis exited 0 with no issues. All 112 Flutter tests passed, up from 104. All 21 embedded backend tests across 16 files passed, up from 17 across 15 files. Both test commands exited 0. Embedded tests cover all six record kinds, role restrictions, duplicate and invalid references, import rollback, inactive history, correction authorization and stale revisions. Flutter tests cover cascade behavior, A08 forms, permission loss, policy assets, profile projections and desktop text layout. [Verification ledger](Phase08/Verification.md)

## 18. Real local integration results

Eight health checks, 14 standard service checks, nine identity checks, 17 receipt checks, seven account/profile groups and five Phase 08 catalog groups passed with exit 0. Separate disposable databases exercised empty installation and historical cutover. Real local services covered the standard suite, canonical identity, receipts, account profiles, and Phase 08 reads, writes, concurrent duplicates, review authority and epoch fencing. The independent FR-111 real gate exited 1 on six row/file denial assertions. The embedded gate also exited 1 with R1 failed and the canonical Student role assertion passed. An earlier publication fixture lacked a reviewed department binding. It was corrected at the fixture source and the original authenticated replay assertion was retained. A later run timed out during a synthetic profile save; its outcome is recorded separately. [Actual outcomes](Phase08/Verification.md)

## 19. Platform build and runtime evidence

Web, Linux and Android debug builds exited 0. Web rendering used the production Flutter entry with isolated local services. The Android APK and Linux bundle use guarded debug manifests. The screenshot harness rendered 1440 × 960 and 390 × 844 viewports, plus 320-pixel compact, 768-pixel tablet and 200% registration samples in Chrome. Physical mobile, desktop assistive-technology and iOS/macOS/Windows runtime qualification remain outstanding. [Platform results](Phase08/Verification.md)

The built outputs were `build/phase08-web/`, `build/linux/x64/debug/bundle/` and `build/app/outputs/flutter-apk/app-debug.apk`.

## 20. Updated requirements and risk disposition

| Disposition | Requirement or gate |
|---|---|
| Implemented locally | FR-118/F16/A08, BR-024 and the catalog portions of F01/F02/F03/F13. |
| Failed · P0 | R1/FR-111 direct restricted community post and Storage reads. Owner control still succeeds. |
| Blocked · institutional | Official catalog contents, steward authority, academic eligibility evidence, CMS ownership rules and final policies. |
| Deferred | Trusted relational publication for community, resource, mentorship and project categories in their owning phases. |
| Not run | Hosted services, external SMTP, deployment, destructive recovery or physical-device qualification. |

[Requirements](TRACEABILITY.md) · [Risk register](RISKS.md)

## 21. Changed files and commands executed

| Area | Changes |
|---|---|
| PostgreSQL and Edge | The four migrations linked in §4 and `supabase/functions/campus/{account_management,registration,accounts_communities_mentorship,draft_submissions}.mjs` |
| Flutter | `lib/backend/academic_catalog.dart`, `lib/features/{academic_selectors,academic_correction,academic_management,account_profile,campus_workspace}.dart`, `lib/design/{campus_shell,journal_tokens}.dart` and `lib/main.dart` |
| Tests | `test/{widget_test,phase08_catalog_test}.dart`, `supabase/tests/database.mjs` and `supabase/tests/{academic_catalog,account_management,accounts,identity}.test.mjs` |
| Integration and tooling | `supabase/integration/{phase03,phase04,phase07,phase08,rehearse,synthetic-catalog,architecture-gates}.mjs` and `tools/{phase03.py,phase07_ui.cjs,phase08_ui.cjs}` |
| Design and evidence | `assets/policies/development_{terms,guidelines}.txt`, their asset declaration in `pubspec.yaml`, and `Documentation/Phase08/` with the template, reconciliation query, stewardship guide, ERD, 45 screenshots and verification ledger |
| Canonical docs | README, architecture, database, security, migration, design, screens, decisions, traceability, testing, risks, progress, roadmap and changelog |

The verification ledger identifies the applicable commands, named workspace boundaries, actual results and diagnostic reruns. Git history and the SRS were preserved. [Commands and results](Phase08/Verification.md)

## 22. Remaining institutional decisions

The registrar must approve department and course lists, program-semester structure, offerings, codes, approval evidence, steward roles and the policy for transfer or progression. Historical cases with ambiguous labels need individual resolution. The owner must approve consent text, launch platforms and release conditions. Selection from an approved catalog does not itself prove enrollment or CMS ownership.

## 23. Recommended Phase 09 scope

After owner review and separate authorization, close FR-111 across direct rows, Storage delivery, membership changes and Realtime. Bind community audience and category references through trusted commands and preserve private-content boundaries when a member changes department. Retain receipts, offline isolation, Admin privacy limits and the approved carousel. Phase 09 has not started.
