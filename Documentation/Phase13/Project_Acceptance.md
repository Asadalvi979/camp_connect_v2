# Project collaboration acceptance

The checked SRS v1.3 SHA-256 is `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. External acceptance of the Phase 12B visual work is pending. The owner separately authorized Phase 13.

| Scope | Required behavior | Acceptance boundary |
|---|---|---|
| FR-049, FR-050, FR-056, FR-078, FR-120 · S24, F04, UC-12 | Active member creates, creator edits. Required title, managed category, description, outcome, skills, roles, capacity including creator and Beginner/Intermediate/Advanced difficulty. Deadline, duration and supporting URLs optional. | Validate, restore owned draft, preview, confirm and recover the same operation. |
| FR-051 · S22 | Browse and search collaboration opportunities. | Server filters, deterministic keyset pages, public fields only. |
| FR-052–054, FR-102 · S23, S25, S26, F09, UC-13–14 | Skills, advertised preferred role, experience and reason required; portfolio links optional. Applicant withdraws Pending, creator accepts or rejects. | Active actor, applicant/creator-only narratives, same operation on retry. |
| FR-056, FR-103, FR-115 · S24, S26, A14 | Open, Team Full, In Progress, Completed and Cancelled. Pending, Accepted, Rejected and Withdrawn. Leaving/removal ends a membership independently of the application history. | One seat for creator, serialized final seat, revision checks, terminal guard, explicit reopen. |
| FR-055, FR-101, BR-013, NFR-004 · S27, A03, A14, A19 | Current participants can use private discussion and its attachments. Admin can review only submitted evidence. | Reauthorize reads, writes, private bytes and destinations across session, account and membership changes. |
| FR-019, FR-028, FR-067, FR-073, FR-118 | Home navigation, report intake/review, committed-event notifications and managed categories. | No private narrative in discovery, Home or ordinary notifications. |

**Owner file decision, 15 December 2026.** Private project discussion permits PDF, JPEG (JPG) and PNG, one attachment per message, up to 5,000,000 bytes per file. The academic resource contract remains independent. The approved policy is distinct from completed file-delivery qualification.

[Field contract](../Phase02/FORMS.md) · [Lifecycles](../Phase02/LIFECYCLES.md) · [File access](../Phase02/FILE_ACCESS.md) · [Permissions](../Phase02/PERMISSIONS.md)

## Executable evidence

| Requirement or boundary | Local evidence | What was checked |
|---|---|---|
| FR-049, FR-050, F04 | `supabase/tests/projects.test.mjs`, `supabase/integration/phase13.mjs`, creation browser group | Typed metadata, managed category, denied forged creator, preview, publication, durable replay and owner-only edit. |
| FR-051, S22–S23 | Project service test, Phase 10 campus-search regression and directory browser groups | Filtered public fields, permitted destinations, source ordering and actor-specific actions. Cursor traversal is server-side. Large-dataset query performance requires representative load. |
| FR-052–054, FR-102, F09 | Embedded application transitions and two real applicant sessions | Required narrative, role validation, duplicate rejection, withdrawal, creator decision and terminal safeguards. Revisions and current membership are checked before admission. |
| FR-056, FR-103, FR-115, A14 | Embedded lifecycle test and live last-seat race | Creator seat, exact capacity, conflicting acceptance, membership departure/removal, explicit reopening and terminal history. |
| FR-055, FR-101, BR-013, A03/A19 | Guarded project service run | Pending applicants, unrelated members, limited accounts and Admin denied. A current member and creator could use the private discussion. A removed member and revoked session lost further access. |
| Owner-approved file class | Guarded project service run | Private staged uploads, byte-for-byte PDF/JPEG/PNG delivery, oversized metadata denial, single parent and raw-object restrictions. Hosted behavior and in-flight revocation remain open. |
| FR-019, FR-028, FR-067, FR-073, FR-118 | Home and notification backend suites, guarded project run and campus-search regression | Owner/member summaries, managed category, committed events, narrative exclusion and case-limited moderation. Project discussion uses its own notification destination. |
| FR-078, FR-120, S24/S25 | Flutter persistence tests, guarded submit/resolve commands and browser SQLite qualification | Account/generation scope, stable operation and frozen payload, explicit validation and owned local drafts. The browser ledger identifies the production-entry recovery workflows actually observed. |
| Legacy continuity | Independent historical fixture and clean suite | Original project ID and creation time, corroborated member, preserved safe message, five holds and no inferred file entitlement. |

The receipts in [Verification](Verification.md) distinguish direct observations from implementation and inherited evidence. Physical accessibility, deployment security and external owner approval require additional qualification.

## Final local qualification

| Check | Latest result |
|---|---|
| Flutter static analysis | Passed · [exit 0](Receipts/analyze-qualified-20261216T050027Z.json) |
| Full Flutter suite | Passed · [exit 0](Receipts/flutter-qualified-20261216T050040Z.json) |
| Embedded backend suite | Passed · [exit 0](Receipts/backend-qualified-20261216T044324Z.json) |
| Architecture gates | Passed · [exit 0](Receipts/architecture-20261216T041106Z.json) |
| Live account and session regression | Passed · [exit 0](Receipts/regression-identity-20261216T050357Z.json) |
| Legacy conversations and canonical project workspaces | Passed · [exit 0](Receipts/regression-workspaces-20261216T050344Z.json) |
| Private community photo controls | Passed · [exit 0](Receipts/clean-private-photo-20261216T050341Z.json) |
| Clean service health | Passed · [exit 0](Receipts/clean-health-20261216T050315Z.json) |
| Academic resource broker regression | Passed · [exit 0](Receipts/regression-academic-files-20261216T045708Z.json) |
| Real project service, capacity, revocation and file delivery | Passed · [exit 0](Receipts/project-final-20261216T044811Z.json) |
| Browser SQLite | Passed · [exit 0](Receipts/browser-sqlite-20261216T044606Z.json) |
| Community confidentiality | Passed · [exit 0](Receipts/regression-community-author-20261216T042636Z.json) |
| Trusted submissions | Passed · [exit 0](Receipts/regression-drafts-20261216T042548Z.json) |
| Mentorship | Passed · [exit 0](Receipts/regression-mentorship-20261216T044616Z.json) |
| Structured CMS | Passed · [exit 0](Receipts/regression-cms-20261216T042654Z.json) |
| Academic catalog | Passed · [exit 0](Receipts/regression-catalog-20261216T050543Z.json) |
| Home, feed and campus search | Passed · [exit 0](Receipts/regression-feed-search-20261216T042602Z.json) |
| Android APK | Passed · [exit 0](Receipts/android-qualified-20261216T044448Z.json) |
| Linux debug | Passed · [exit 0](Receipts/linux-qualified-20261216T044512Z.json) |
| Web debug | Passed · [exit 0](Receipts/web-qualified-20261216T044522Z.json) |
| Web profile render build | Passed · [exit 0](Receipts/render-build-20261216T044653Z.json) |
| Clean reconstruction | Passed · [exit 0](Receipts/clean-migrate-20261216T050313Z.json) |
| Historical PostgreSQL cutover | Passed · [exit 0](Receipts/history-rehearse-20261216T050445Z.json) |
| Lifecycle diagram | Passed · [exit 0](Receipts/diagram-final-20261216T042954Z.json) |
| Rendered member | Passed · [exit 0](Receipts/render-member-20261216T044856Z.json) |
| Rendered out | Passed · [exit 0](Receipts/render-out-20261216T044933Z.json) |
| Rendered owner | Passed · [exit 0](Receipts/render-owner-20261216T045035Z.json) |
| Rendered create | Passed · [exit 0](Receipts/render-create-20261216T045533Z.json) |
| Rendered removal | Passed · [exit 0](Receipts/render-removal-20261216T045254Z.json) |
| Rendered history | Passed · [exit 0](Receipts/render-history-20261216T045402Z.json) |
| Rendered states | Passed · [exit 0](Receipts/render-states-20261216T045424Z.json) |
| Rendered home | Passed · [exit 0](Receipts/render-home-20261216T045454Z.json) |
| Rendered large | Passed · [exit 0](Receipts/render-large-20261216T045523Z.json) |
| Rendered recovery | Passed · [exit 0](Receipts/render-recovery-20261216T045610Z.json) |
| Rendered mine | Passed · [exit 0](Receipts/render-mine-20261216T045644Z.json) |

Successful screenshots indexed: 51. Verified source inputs: 394. flutter-qualified 147, backend-qualified 41, architecture 2, browser-sqlite 12.

**Acceptance disposition.** Recommend local engineering acceptance of Phase 13 for project-owner review. All mandatory local project security and lifecycle checks passed. Representative historical data and the three approved file formats were verified on the disposable stack. Hosted storage, external visual sign-off and production release qualification remain open.

**Passed** — 35 latest command groups in the table exited successfully.

**Failed** — Every listed local check with a terminal result passed on its latest run. Earlier failed attempts remain in the ledger.

**Blocked** — External production qualification requires institutional access, hosted environments and physical platforms.

**Deferred** — Hosted services, production deployment, physical-device and native assistive-technology qualification, historical incident review and institutional approvals. **Not run** — Phase 14 and production verification.
