# Architecture and development boundaries

## Phase 06B presentation boundaries

IdentityGate selects the member, restricted or administrative route stack. CampusWorkspace maps authorized destinations to existing screens. CampusShell owns responsive layout. CommunityPostCard receives content and action widgets from the domain screen. PostPhotoCarousel takes an ordered indexed builder without credentials or queries. DraftEditor remains responsible for the SQLite revision, frozen operation, retry and confirmed receipt. The production entry has no dependency on either design preview. [Navigation and component map](Phase06B/production-navigation.html)


## Device persistence in Phase 05

AccountFlow opens the device repositories after a live member identity read. Each repository call checks the current owner generation within its SQLite transaction. On a temporary transport error after verification, IdentityGate exposes only existing local drafts. Cold start requires live verification. Flutter keeps the existing navigator, widgets and HomeDataCache. DraftEditor serializes debounced saves and coordinates receipt lookup. New community posts and new projects use this flow. Replies and edits retain their existing command paths. [Device contract](SQLITE.md) · [Implementation](../lib/local/store.dart)

## Implemented identity boundary

The account gate binds the Auth UUID to an RLS-protected account stream. It reevaluates role, status and authorization epoch on restoration and invalidation. A change replaces the nested Flutter route stack and its workspace-owned memory. Mobile, desktop and Web use the same gate. The Edge dispatcher validates the bearer with Auth, takes the session identifier from that validated token, and locks the current account while running the command in the same PostgreSQL transaction. Institution-wide policy and release qualification remain under review. [Session gate](../lib/features/identity_gate.dart) · [Dispatcher](../supabase/functions/campus/database.mjs)

The existing records repository still serves domain modules. Its account reads use the guarded compatibility projection. A schema-level writer publishes current role, state, revision and epoch into the legacy own-account row atomically. Historical design sections below describe the broader target. [Phase 04 report](CampConnect_Phase_04_Completion_Report.md)


## Current execution path

[AccountFlow](../lib/main.dart) initializes Supabase and owns session/form routing. [CampusWorkspace](../lib/features/campus_workspace.dart) selects member/admin destinations. Local widget state, streams, futures and Navigator routes drive the UI. [CampusStore](../lib/backend/campus_backend.dart) reads document-shaped PostgreSQL records through RLS. For writes it calls the [campus Edge dispatcher](../supabase/functions/campus/index.ts). The dispatcher validates the bearer with Auth, checks the current private account and Auth session fence and dispatches registered actions. A [PostgreSQL adapter](../supabase/functions/campus/postgres.mjs) executes serializable transactions. Private Realtime invalidations prompt fresh authorized reads. [Audit evidence](CampConnect_Phase_00_Project_Audit.md)

## Proposed boundaries for owner review

| Boundary | Contract | Reuse and trade-off |
|---|---|---|
| Presentation | Flutter widgets own transient input, selected tab, focus and animation. Typed repository calls return domain results such as denied, conflict, offline or confirmed. | Keep Material, existing shared components, local setState and normal Navigator routes. A new state/routing dependency needs a measured problem and separate decision. |
| Session | One owner exposes Auth UID, reviewed account status and role. Route decisions follow the current trusted account. Cancel subscriptions and discard prior-owner memory on identity changes. | Extract gradually at the current AccountFlow/workspace seam. Keep deep-link/back restoration and denied destinations testable. |
| Domain access | Typed commands carry actor-independent user input, operation ID and expected version where needed. The server derives actor, role, time, status and eligibility. | Keep existing named actions while introducing per-domain repositories. Convert legacy maps only at adapters. |
| Reads | Small projections for self, member, reviewer and management. Each paged read has stable ordering, tie-breaker and scoped cursor. | Retain RLS-backed reads. Home feed merges eligible posts and published announcements before sorting/paging. Avoid per-group fan-out where measured. |
| Writes | Trusted transaction checks current account, target state, membership, object and version together. Commit domain changes, audit, event and deduplication result together where applicable. | Preserve working CMS reservation, project-seat and message replay patterns. Recheck permissions on retries. |
| Files | Private objects enter a pending area, undergo trusted validation and become discoverable only through authorized metadata at publication. | Preserve ordered post previews and private storage tooling. Introduce independent resource/evidence boundaries. [Security](SECURITY.md) |
| Realtime | Authenticated private topics carry minimal invalidations. Fetch again under current policies. Typing is ephemeral, participant-scoped and block-aware. | Keep useful subscription cleanup. Plan explicit invalidation on role/membership changes and reconcile missed events on reconnect. |
| Device data | UID-owned local repository manages drafts, bookmarks and download metadata. Network confirmation controls shared publication. | Keep in-memory caches as an optimization. A local record never grants a server permission. [SQLite](SQLITE.md) |

Account roles, account states, grants, catalog IDs and lifecycle statuses form explicit types at API boundaries. Preserve existing Auth UUIDs. The application must tolerate pre-migration values through a bounded adapter until the [migration reconciliation gates](MIGRATION.md) pass.

## Contract changes and sign-off

Document for each new command its preconditions, allowed actor, returned projection, error categories, idempotency scope, side effects and revocation behavior. For each read specify actor, audience, ordering, pagination and redaction. Phase 02 reviews entity boundaries, constraints, index rationale and migration ordering. Phase 03 supplies isolated test infrastructure. These proposals confer no authorization to deploy migrations or change current handlers. [Database model](DATABASE.md) · [Permission matrix](SECURITY.md) · [Roadmap](ROADMAP.md)

## Phase 02 design for review

| Current component and evidence | Decision | Target boundary and reason |
|---|---|---|
| [AccountFlow](../lib/main.dart) session and forms, with Phase 04 live identity gate | Refactor | Keep Auth session lifecycle; separate current account projection, expiration and applicant routing. Member/Admin role comes from server state. |
| [CampusWorkspace](../lib/features/campus_workspace.dart) role tabs and native gate at line 923; [shell](../lib/design/campus_shell.dart) | Refactor | One role destination registry for every approved client, bottom navigation on mobile and sidebar on desktop. Keep Navigator, local form state and accessible layout components; deep links/back resolve through same role guard. |
| [CampusStore, CampusRef and CampusQuery](../lib/backend/campus_backend.dart) untyped maps and collection paths | Replace incrementally | Keep a versioned legacy read adapter behind typed identity, catalog, community, resource, project and messaging repositories. Return sealed success/field error/denied/conflict/offline/timeout results and typed cursors. Migrate one vertical slice at a time. |
| [Dispatcher](../supabase/functions/campus/index.ts), [action map](../supabase/functions/campus/actions.mjs) | Retain and narrow | Verify bearer with Auth, derive UID, bind to current database role/status. Retain named commands. Stop trusting stale claims alone. Privileged SQL/file workers have capability-specific access and explicit caller checks. |
| [PostgreSQL adapter](../supabase/functions/campus/postgres.mjs) and [transaction wrapper](../supabase/functions/campus/database.mjs) | Retain mechanism, refine retry classification | Serializable commit protects related writes; current wrapper retries 40001, 40P01 and 23505. Retry transient conflicts only; distinguish true uniqueness rejection from replay of the same command. |
| [Record table and row policy](../supabase/migrations/202612070001_campus.sql) | Replace authority by domain after parity | Composite (collection,id) PK and JSONB indexes support legacy reads but cannot enforce cross-record constraints. Keep read compatibility, ordering and disputed rows until reconciled. |
| [Storage policy](../supabase/migrations/202612080001_community_photos.sql) and [gallery](../lib/features/community_photos.dart) | Retain ordered presentation; replace access and orphan contract | Current private post-photo link checks do not establish the viewer's department/membership. Use the shared parent predicate for row, byte and realtime decisions. |
| [Delivery/scheduling](../supabase/migrations/202612070002_schedule.sql), [notification command](../supabase/functions/campus/notifications.mjs) | Retain schedule semantics; refactor delivery | Audited idempotent outbox, recipient projection and current audience check replace implicit wide fan-out. |
| [Realtime refresh](../lib/backend/campus_backend.dart), [Home cache](../lib/features/home_data_cache.dart) | Refactor | Current invalidations, 80 ms debounce and 60 s timer can trigger unrelated refetches. Scope topic and cursor to actor/aggregate, discard old epoch and reconcile missed events; add same-UID SQLite restart recovery. |
| [Database test harness](../supabase/tests/database.mjs), [backend suites](../supabase/tests), [Flutter tests](../test) | Retain | Embedded serializable/action regression fixtures stay useful. Add future real policy, private Storage, provider and multi-device checks in isolation. Phase 00 results are historical. |

**Request contract.** A read carries a bounded filter/cursor, verifies actor and produces the allowed projection with next cursor. A write carries typed input, operation ID and expected version where applicable. The service returns confirmed ID/revision or stable field, authorization, stale-state or transient error categories. Redact private content from telemetry; correlate with operation ID. For logout, switch, revocation or recovery, retire old repository instances and subscriptions before accepting new results. Flutter shell state can continue using existing local widget state and Navigator without a new framework.

[Architecture views](Phase02/DIAGRAMS.md) · [Physical schema](Phase02/DICTIONARY.md) · [Query shapes and measures](Phase02/QUERIES.md)

## Phase 07 account workflows

Supabase Auth owns credentials and mailbox challenges. PostgreSQL owns identity, claim, role, reviewer, authorization epoch and revocation. `personalProfile` reads private optional values for the authenticated owner. `saveProfile` updates the private preferences and the sanitized account/member projections in one serializable dispatch. File reads return bytes through the trusted account service after a live viewer, owner, session and case check. The SQLite layer receives no credentials, identity documents or profile-edit drafts. [Account access diagram](Phase07/account-access.html) · [Phase 07 report](CampConnect_Phase_07_Completion_Report.md)

## Phase 08 academic management

Flutter routes F01, F02, S06 and A08 through the typed CatalogRepository. Supabase exposes scoped read, lifecycle, import and assignment-review RPCs. Canonical identity and the existing serializable Edge writer remain responsible for account and profile projections. Department eligibility requires a reviewed assignment and a bound community UUID. Legacy module writers retain their receipt contracts. [Implemented ERD](Phase08/catalog.html)

## Phase 08.1 structured registration

Flutter submits catalog UUIDs and a text registration number. The Auth insertion trigger and authenticated registration command call the same database function. The function reconstructs the identifier, locks the permitted catalog generation and invokes the existing identity/consent writer in the same transaction. Catalog changes do not regenerate stored identifiers. [CMS-01 requirements amendment](Phase08A/CMS_Amendment.md)

## Phase 09 community evidence

The trusted Edge writer and transactional PostgreSQL projection share current community eligibility. The publisher supplies an empty object. The transport attaches a random message ID. Clients fetch protected rows under their current session. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

## Phase 09B community reconciliation

One shared, foreground-only timer and opaque personal-channel signals invalidate authorized reads. Each visible query serializes reads, discards superseded results and fences its account and session. The draft operation and its receipt remain the source of publication identity across retries. [Client coordinator](../lib/backend/authorized_refresh.dart) · [Phase 09B closure report](CampConnect_Phase_09B_Realtime_Closure_Report.md)

## Phase 10 · Home and discovery

The production member shell mounts CampusFeed. PostgreSQL projects ordered record keys and enriches one bounded page. CampusPages uses the shared authorized refresh stream and revalidates its entire visible window. CampusDiscovery debounces input for 300 ms and disposes superseded queries. Admin retains a separate shell. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

Flutter stores an incomplete F05 and its file in the account-scoped draft store. The existing draft operation identifies a private upload intent. The member writes once to the generated stage. The campus broker validates bytes and attaches the version in the same serializable publication transaction as the member-facing projection and receipt. The same shared refresh coordinator reloads current library results. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)

## Phase 11D · Academic PDF ranges

Flutter Web owns the authenticated transport and gives the bundled PDF.js iframe a per-viewer message port bound to one resource and immutable version. Each range passes through the existing live Auth and transactional account gate. The broker hashes the full bounded upstream stream and sends the requested interval. The whole-document POST path supports existing download and export callers. [Delivery architecture](Phase11/Range_Delivery.md)

## Phase 12 mentorship

The Edge handler runs request creation, decisions, history, the participant read projection and inbox events in the existing serializable transaction. PostgreSQL owns relationship state. CampusPages and authorizedSnapshots reconcile after private invalidations, foreground recovery and explicit refresh. Flutter uses the existing identity-gated Navigator and DraftEditor.

## Phase 12B · 15 December 2026

AuthShell composes branding, breakpoint selection and scrolling. The existing entry controller owns credentials, validation, the session check and trusted routing. DraftEditor exposes the confirmed entity ID after device reconciliation. Mentor controls consume the trusted viewer projection and recheck eligibility before opening F08. [Contract](Phase12B/Mentorship_Policy.md)

## Phase 13 project collaboration

The Flutter project screens use the existing CampusShell, campusAction, authorization refresh coordinator and account-scoped DraftEditor. The Edge project commands resolve the current Auth session and run inside the existing PostgreSQL transaction boundary. Home, search and profiles consume a restricted listing. Team discussions and applications use separate participant-scoped reads. A committed event can trigger a refresh, while each read independently checks authorization.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 14 · Private messaging

The live Auth entry and serializable command transaction authorize direct requests, pair membership, durable grants, session-scoped fetch acknowledgements and private attachment access. Statement results come from relational state. Personal broadcasts invalidate views. SQLite stores unsent owner-authored content and a frozen operation for retry. [Messaging and recovery](Phase14/Messaging_Acceptance.md)
