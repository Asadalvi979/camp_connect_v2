# Identity, authorization and private-content contracts

## Device privacy and retry authorization

A live member identity selects a local generation bound to the Auth UUID, role, epoch and hash of the Auth session ID. Storing this identifier grants no server permission. Every protected local read or write checks the generation inside the transaction. On switch, explicit logout or confirmed loss of access, the client fences the old handle and removes its SQLite records. Managed media deletion uses a durable cleanup marker. A retired session cannot reopen its generation from a stale tab. A receipt lookup and every shared write require a live authorized bearer. Applicant, Admin and unknown identities cannot use member draft repositories.

SQLite files and browser storage have ordinary OS/origin protections. They are unencrypted by this implementation. Privileged OS access, filesystem recovery, backups, exported files and compromised same-origin JavaScript remain outside local cleanup guarantees. Use a trusted HTTPS origin for release. R1 still permits unauthorized community row/object reads. Phase 05 submission checks do not close that gate. [File and session boundaries](SQLITE.md)

## Current Phase 04 enforcement

Only Active Student and Alumni accounts can enter ordinary member commands. Admin management uses the active database role. Private chat and project content require their domain entitlements. Applicant identity information is readable by the subject and assigned active reviewer. Other active Admins can see queue metadata and claim an eligible case. Active member cards expose allowlisted fields. Auth metadata carries no administrative grant. A user who signs in successfully still needs a recognized account decision.

Provisioning uses the private operator function `operator_admin(subject, next_state, expected_version, reason)` from an individually attributable, trusted database login. The initial version is zero. The function requires a confirmed Auth UUID, rejects promotion of an existing member through this path and records `session_user`. App Admins have no operator grant. Provisioning with a shared database login loses individual attribution and requires a separate operational identity/audit procedure before launch.

On suspension, current reads, writes and new protected object requests consult account state. On reactivation the pre-revocation Auth session remains fenced, including after token refresh. A fresh password login creates a new session. Broadcasts carry empty invalidations. An open connection can observe a change signal until it reconnects. Previously delivered bytes and existing bearer links have their own lifetime. Local SQLite cleanup and role-specific privileged inactivity enforcement remain open. [Phase 04 evidence](CampConnect_Phase_04_Completion_Report.md)


## Identity lifecycle

Proposed enforcement contract for the [SRS](SRS/CampConnect_SRS_v1.3.docx). Account role and status are independent dimensions. Student, Alumni and Admin are the only roles. Semester never conveys mentorship or moderation privileges. Provision Admin only through a reviewed trusted operation. Public registration can request Student or Alumni. A trusted backend links the Auth UUID and reserves a normalized CMS ID atomically. OTP proves mailbox control. Exact CMS syntax, independent assurance, and Admin provisioning procedure await [OI-02 and OI-19](DECISIONS.md).

| State | Entry and permitted exits | Access while in state |
|---|---|---|
| Pending Email Verification | Registration with required fields/consent. Verified Student mailbox on exact domain plus valid CMS claim → Active. Verified Alumni personal mailbox → Pending Admin Review. | Identity workflow, resend within limits, recovery and logout. |
| Pending Admin Review | Verified Alumni application or permitted resubmission. Trusted reviewer → Active, Needs Information or Rejected with recorded decision. | Own status/instructions/decision, recovery, logout. |
| Needs Information | Reviewer specifies fields, reason and instructions. Applicant supplies only requested corrections/private evidence → Pending Admin Review. | Own limited case and scoped upload. |
| Active | Qualified Student or approved Alumni. Trusted Admin status action → Suspended or Deactivated. Graduation requires verified personal OTP and review. | Eligible member capabilities. Admin uses separately provisioned management authority. |
| Rejected | Reason recorded, applicant notified. Reapply only after authorized reset/release with audit. | Own decision, permitted recovery/logout. No automatic resubmission. |
| Suspended | Authorized status decision, reason recorded. Trusted reactivation checks current eligibility. | Own status/reason and allowed account recovery/logout only. |
| Deactivated | Authorized decision, access revoked. Any reactivation is a new audited eligibility decision. | Own permitted status/recovery/logout only. |

## Permission matrix

Deny unlisted operations. **Applicant** covers the three pending/rejected review conditions and unverified identity, with the narrower state rules above. **Inactive** applies independently to both Suspended and Deactivated. **Admin** requires a trusted, currently enabled Admin identity. No implicit management bypass exists for private discussions.

| Capability | Visitor | Applicant | Active Student | Active approved Alumni | Inactive | Admin | Authoritative gate |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Register, OTP, login, recovery | Start authorized flow | Own flow as state permits | Own recovery/logout | Own recovery/logout | Own permitted recovery/logout | Own secured session | Auth + trusted transition |
| Private identity fields and case | None | Own only | Own identity | Own identity | Own limited status | Authorized management/reviewer scope | Private RLS projection and trusted change |
| Member profile and directory | None | None | Active public projections; own edit | Same | None | User management only | Projection RLS; identity fields excluded |
| Discover community metadata | None | None | Eligible campus/department listing | Same | None | Manage group metadata | RLS applies department and approved discovery policy |
| General Campus and eligible general groups | None | None | Default enrollment; join/leave ordinary eligible groups | Same | None | Create/manage; no member persona | Trusted membership transaction + RLS |
| Private community join/approval | None | None | Request or accept eligible invitation | Same | None | Decide eligible requests | Trusted decision, unique membership, current department |
| Posts/comments/reactions/photos/feed | None | None | Eligible joined group; own authorized edits | Same | None | Moderate submitted cases; manage community metadata | RLS + trusted action + private Storage + Realtime |
| Mentorship | None | None | Request/cancel, participate, complete/end | Set availability, decide, participate, complete/end | None | No member role | Trusted transition; participant RLS |
| Resource files | None | None | Upload; read Published/Under Review; own edit | Same | None | Scoped moderation/decision | Private Storage, trusted validation, RLS |
| Public project/application | None | None | Create/browse/apply; owner decides | Same | None | Review reported listing | RLS + trusted creator and capacity checks |
| Private workspace and files | None | None | Creator/current accepted team only | Same | None | Submitted case evidence only | Team RLS + Storage + Realtime |
| Message request and conversation | None | None | One intro then eligible participant grant | Same | None | Submitted case evidence only | Pair/grant RLS + trusted transitions |
| Blocked pair | None | None | Own authorized history; no new direct contact | Same | None | No participant access | Both block directions on writes/events/typing |
| Announcements and notifications | None | Own permitted identity updates | Eligible published announcements; own inbox | Same | Own allowed status updates | Author/manage announcements and own operational access | Audience RLS; recipient-only mark-read |
| Report and evidence | None | Own verification case only | Submit evidence from accessible target | Same | None | Assigned/authorized moderation metadata, reporter and snapshot | Trusted evidence capture + separate case policies |
| Alumni verification documents | None | Own requested evidence as permitted | Only own qualifying graduation case | Own case where policy permits | No general file access | Authorized reviewers for that case | Case RLS + private evidence Storage |
| Academic catalogs | None | Registration-safe active choices only | Read permitted active choices and referenced history | Same | None | Add/edit/deactivate | Scoped public registration projection + trusted Admin writes |
| Admin audit and management | None | None | None | None | None | Authorized Admin; reasoned and logged decisions | Trusted function, restricted audit RLS |

## Enforcement and revocation

1. Database RLS checks the current Auth UID, active status, authorized role, parent visibility, department eligibility, membership, participant/team grant, blocks and moderation state for the operation. Avoid returning sensitive fields in otherwise public rows. Expose narrow projections. No blanket Admin read of conversations or workspaces.
2. Trusted functions repeat material checks against current rows in the write transaction. Derive reviewer, actor and timestamp server-side. Lock or serialize contested eligibility/capacity/approval changes. Use unique keys, version checks and actor-scoped operation IDs. Reject stale/conflicting retries without duplicating effects.
3. Storage authorization resolves the object's verified domain parent and current rights. Possessing an object key is insufficient. Realtime authenticates private subscriptions and promptly drops or reauthorizes them on changes. Clients clear old views, stop old streams and re-fetch under RLS on reconnect. Flutter routing explains denied/limited status and guards navigation.
4. Suspension, loss of department eligibility, group leave, team removal, moderation and logout revoke subsequent protected access. Revoke active file grants and live subscriptions where supported, invalidate sessions/claims as appropriate, and enforce current status even on an unexpired session. A restored stale token cannot reactivate a member. Clear owner-scoped memory, queues and app-controlled private files per [local rules](SQLITE.md).
5. Prefer authenticated reads when immediate revocation is required. A previously issued ordinary signed URL can remain usable until it expires. For protected immediate-revocation cases use a reauthorizing delivery path or demonstrably revocable token. Bound and document any residual exposure before release. Already exported bytes are outside application recall.

### Community audience and privacy

Evaluate audience first (campus-wide or matching active department), then privacy (general or private), membership state and operation. Department reassignment invalidates eligibility even for previously approved private members. The SRS allows community discovery; exact metadata visible before a private join needs owner review. Proposed minimum is name and join affordance only where eligible. Private content, member lists, posts, comments, reactions and image keys remain protected. Group archival, leave or revocation must propagate to lists, writes, Home, files, Realtime and the ability to submit new reports. Existing submitted evidence follows case retention.

## Private file classes

All classes use private bucket or equivalent isolated namespace, opaque server-bound keys, trusted owner/parent association and validation before publication. Validate measured bytes, actual content/format, declared MIME and supported limits. Never trust filenames alone. Reject invalid/incomplete uploads. Record ordered attachments separately. Resource size uses decimal bytes. No other proposed numeric limit has stakeholder approval.

| Class / custodian | Authorized upload and read | Validation and publication | Revocation, retention and cleanup |
| --- | --- | --- | --- |
| Community images / post author | Eligible joined author stages for their post. Only current eligible readers access published bytes. | Decode permitted image, verify order, type and configured limits. Current five × 5 MiB is historical. OI-08 governs final limits. | Recheck membership and department. Detach on removal. Sweep expired unreferenced staged bytes after checking publication/evidence holds. |
| Academic files / uploader | Active member uploads; active readers only for Published and Under Review. Admin has scoped resource moderation. | PDF/DOCX/PPTX/XLSX only, actual content/container consistent, 1–10,000,000 bytes for a nonempty file, required metadata and sharing permission. Trusted publication. | Restriction/removal stops ordinary preview/download. Preserve held evidence. Approved retention governs scheduled purge; exported copies cannot be recalled. |
| Verification documents / applicant case | Only applicant's requested upload and authorized reviewers on the case. | Validate case, request and allowed content/limits under OI-08/18; no public profile path. | Close access at decision and expire by approved case policy. Audit access minimally; never log evidence bytes. |
| Conversation attachments / sending participant | Active granted nonblocked sender; ordinary read only by authorized participants with visible message. | Validate type/size before associating object with committed message. Other attachment formats/limits pending OI-08. | Delete-for-me affects owner view; timed delete-for-everyone revokes ordinary object reads. Block preserves permitted history. |
| Workspace attachments / creator or accepted team member | Current team only. Admin cannot traverse workspace files. | Validate project, active membership and parent discussion before publishing. | Removal/leave revokes immediately. Transfer voluntarily submitted evidence into case custody. |
| Submitted evidence / moderation case | Reporter selects accessible target and explicitly submits bounded evidence. Authorized reviewer sees case copy and reporter. | Capture only submitted material and necessary metadata. Store a private immutable case reference; avoid resolving the source chat for display. | Evidence has separate ACL, hold, retention and purge. Source removal does not erase an existing hold. No reporter identity in author notifications. |

Reports enter Open/In Review and do not automatically hide content. Admin records a reason, decision, target, actor and timestamp. Keep private message text, file contents, keys/tokens and sensitive fields out of audit and telemetry. Define configurable Auth and high-volume write limits, denial feedback and Admin inactivity timeout with the owners. [Decisions](DECISIONS.md) · [Negative and revocation acceptance](TESTING.md)

## Phase 02 enforcement specification

[Per-table grants and predicates](Phase02/PERMISSIONS.md) · [File classes and validation](Phase02/FILE_ACCESS.md) · [Revocation and messaging](Phase02/LIFECYCLES.md) · [Negative cases](Phase02/ACCEPTANCE.md)

**Identity boundary.** Compare normalized domain after validated address parsing to exactly student.riphahsahiwal.edu.pk; do not accept suffixes or subdomains. Bind verified Auth identity, address and case; ignore editable user metadata. Propose whitespace trimming for CMS input only after steward confirms normalization; keep original restricted evidence, no new format or leading-zero removal. Claim race resolves under the unique live key. No official CMS/enrollment source has been confirmed. A conflict goes to a restricted disputed-claim review. Elevated provisioning requires named authorized operator, reason, protected account assignment and audit; require fresh verified identity, current DB role/status and configurable inactivity expiry for each Admin request. Management UI is platform-independent. Identity Admin and assigned reviewers receive separate server capabilities; the choice of named operators remains open. On role/status change update epoch, kill old streams and sessions as applicable; a still-valid bearer alone never restores authority. Protect Auth/OTP, write, inquiry and upload endpoints with per-actor/pair and privacy-safe abuse limits, configured pending approval.

**Privileged execution.** Application tables live behind private policies. Typical endpoint has no table-owner or BYPASSRLS role. Prefer security-invoker, column-allowlisted projections when underlying grants/policies support them. With raw grants revoked, use a vetted projection through a least-privileged service role or narrow definer routine. RLS applies to its non-owner, non-bypass execution role with validated request actor; never implicitly trust an arbitrary session setting supplied by a client. A service using an elevated role must enforce the same checks explicitly; block releasing any path without role-based coverage. Definer routines use a fixed empty search_path, fully qualified trusted objects, explicit EXECUTE grants to named service roles, revoked PUBLIC/anon/authenticated defaults, validated bound arguments, fixed operations and no dynamic table selection. Use FORCE RLS where appropriate and test ownership exceptions. Default-owner views, broad service-role reads, object signer, moderation snapshots, notification workers, migration and channel admission are distinct bypass risks. Do not expose raw audit, outbox, object metadata, assigned-review lists or migration ledger to clients.

**R1 community decision.** Use one authoritative server decision parameterized by action, actor, community and optional child. Evaluate active Student/approved Alumni; active community; campus audience or current matching department (Student semester→program, Alumni program→department). Proposed discovery exposes only safe group metadata to eligible members, including a private group's request entry; restricted metadata visibility awaits owner review. No membership or image discovery through search if department fails. General groups require explicit joined membership for content; private groups require accepted invitation or Admin-approved membership. Invitation/request alone grants no content. Authoring requires joined status; edit/delete also requires author ownership or separately bounded moderation. Child reads/writes inherit visible post, valid comment/root, file state and audience. Feed, search, counts, reports at submission, Storage and Realtime reuse the same decision. Admin management covers metadata/membership; case moderation uses selected evidence. Enroll every newly active member in exactly one protected campus/general General Campus row in the activation transaction. Leave, revoke, suspension, archive and department loss invalidate relevant pages, caches, files, topics and pending edits; department loss invalidates private approvals before re-entry. Submitted case evidence survives subsequent revocation independently.

**R2 resource decision.** Current external Drive links have no validated managed bytes. Restrict imported listings to a migration queue. An authorized rights-holder can upload through the normal private file flow and consent. Published and Under Review use the same allowed read/preview/download predicate. Only a reasoned restriction/removal or owner removal revokes ordinary access. System and case logs exclude URLs, raw identity material, OTPs and message bodies.

Current account role authorizes the broad class of operation. Scoped reviewer/provisioner capabilities must additionally come from an explicitly managed server-side IAM assignment, with case assignment in reviews.assigned_to or reports.assigned_to. Revalidate this assignment against the trusted authority when a case is opened or served. A user-editable profile cannot carry these rights. Do not ship privileged workflows until the IAM authority, operators and session-expiry enforcement have been approved and tested. Protect final Admin approval from self-review. Use fresh proof for sensitive actions and redact sensitive labels from logs, notifications and URL paths.

## Phase 07 account workflows

F01/F02 require a canonical claim, department, degree and consent. Student address syntax and exact domain are checked independently in Flutter and PostgreSQL. Optional biography and links are withheld from all member copies when hidden. Internal approval and CMS-release references stay in protected records. The private `identity-files` bucket denies direct authenticated reads and client writes. The Edge service normalizes avatar pixels and compares evidence with an exact nonpersonal fixture. Every download checks current eligibility. Direct Auth attempt limits, trusted Admin inactivity, retention decisions and hosted delivery still require release qualification. [Phase 07 controls and blockers](CampConnect_Phase_07_Completion_Report.md)

## Phase 08 academic management

Anonymous and limited applicants can list available registration options. Current active members can also list courses, offerings and domain categories. A08 management, import, audit writes and decisions verify active Admin authority on the server. Catalog tables have RLS and no direct privileges for app roles. A profile save rejects academic fields. A reviewed correction records actor, reason, prior assignment and the identity epoch change. Department joins and shared discussion commands check the reviewed department UUID. Direct restricted community row and file reads remain covered by the failed R1 gate. Catalog administration grants no access to private messages or evidence.

## Phase 08.1 structured registration

Public registration options expose configured cohort and degree labels, codes and availability. They expose no reservation lookup or owner IDs. A current Active Admin controls catalog changes. Only a separately authorized and audited release can free a reserved ID. Historic applicant declarations never grant verified departmental membership. [CMS-01 requirements amendment](Phase08A/CMS_Amendment.md)

## Phase 09 community evidence

R1 original local gate passed for both authorized reads and the six expected denials. Rows, objects and commands check current eligibility. A signed URL request failed for an otherwise authorized reader. On a department transfer, the new trigger ends old department memberships. Returning requires fresh private approval. An open socket lost protected content and row access after removal, transfer and suspension. Startup delivery reliability and hosted incident status remain separate gates. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

F06 artwork is group discovery metadata and is uploaded by a current Admin. The trusted writer verifies the uploader, group-scoped object name, digest and decoded PNG. Current discovery eligibility controls authenticated downloads from the private community-artwork bucket. Published discussion attachments continue to require membership.

## Phase 09B refresh and diagnostic boundaries

Personal-channel signals invalidate cached views. Each refresh reads through the current Auth session and PostgreSQL policies. The original independent row and private-file controls passed all 15 groups on the staged function. Token refresh, approval removal, academic reassignment, archive and suspension have separate real-service assertions. Unexpected function errors return a server-generated request ID. Logs retain the execution boundary, validated action, optional draft operation UUID and bounded error code. Synthetic operation journals reside in the guarded local workspace with owner-only permissions. [Final local evidence](Phase09B/Verification.md)

## Phase 10 · Home and discovery

Home derives the actor from the JWT and verifies the current member session before any projection. The public-schema feed RPC uses definer privileges, a fixed empty search path and restricted execution grants. It reapplies community_access for every page. Search runs with invoker privileges, reads approved profile fields, and exposes no total count. Direct media reads retain existing Storage policies. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

The academic-files bucket is private. Authenticated inserts require a current epoch, a live member, the exact generated stage and its expiry. Object reads, listing, updates and deletes have no ordinary client grant. Each new preview or download goes through live Auth, identity/session checks, publication status and the exact current version. Bytes and metadata must agree. Historical external URLs are held under restricted reconciliation. Delivered or exported copies cannot be recalled. The local R2 disposition and residual PDF/Office and hosted-runtime risks are recorded in the report. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)

The independent academic tests passed concurrent revision, expired-stage, non-owner edit/restore and private preview checks. See the [R2 case matrix](Phase11/R2_Acceptance.md) for scope and outstanding cases.

## Phase 11D · Per-request PDF authorization

GET preview requires a live authenticated Active member with a current session and an eligible PDF version. The broker rechecks eligibility before evaluating range metadata. Suspension, deactivation, a revoked prior session, restriction, removal and replacement were exercised through the local gateway with eligible positive controls. The Web host fences outstanding responses on account change or viewer closure. Existing private Storage grants remain in force. [Range evidence](Phase11/Range_Verification.md)

## Phase 12 mentorship

Live Auth, session freshness and the canonical account apply to every command. F08 rejects extra ownership fields. The receiving Alumni decides Pending requests, the Student cancels them, and either participant closes Accepted. A relational revision check prevents stale decisions. Discovery projects permitted profile fields. Participant RLS protects the private document and notification destinations reauthorize the document when opened. Existing block and account checks override mentorship communication permission.

Mentorship detail and child-record SELECTs require a live Auth session as well as ordinary RLS authorization. A participant reading the same relationship from an independent current session remains authorized. [Phase 12A evidence](Phase12/Final_Acceptance.md)

## Phase 12B · 15 December 2026

Student, Alumni and provisioned Admin authentication still pass through Supabase Auth. The account/session check gates navigation; only approved Active Alumni enter member areas. Mentor cards consume the privacy-filtered profile projection. The private owner may retain a biography while other members see an empty field. [Privacy controls and qualification](Phase12B/Verification.md)

## Phase 13 project collaboration

Each project command checks a live session and current Active Student/Alumni status. Application narratives belong to the applicant and creator. Team discussion reads and attachment delivery require current membership. The creator cannot remove their own seat. An Admin can review a submitted moderation case through the existing case workflow. The private project bucket permits a scoped staged insert and the broker checks bytes and membership at retrieval. A previously delivered local export cannot be recalled. Hosted delivery, operational retention and malware controls remain open.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 14 · Private messaging

The direct-chat command checks the acting Auth session, active member role and canonical participant endpoints. An accepted request or an accepted, completed or ended mentorship grants history. Both directions of blocking and peer eligibility veto sends, typing and outward receipts. The legacy read projection carries only participant metadata. Message bodies and private object downloads require the checked command. An assigned active Admin may view the submitted case evidence and reporter identity. Account-authored drafts, typing and conversation history have no general Admin read path. Text snapshots are voluntary and reports leave source visibility intact. Transport and service access controls govern confidentiality. [Acceptance](Phase14/Messaging_Acceptance.md) · [Attachment access](Phase14/Message_File_Acceptance.md)
