# SQLite and offline data contract

## Implemented contract · Phase 05

One SQLite database per application storage location has one active owner. Foreign-keyed generation identifiers scope every protected row, allowing a single SQLite transaction to fence outstanding work across tabs. SQLite stores references and structured text. The native media vault uses an app-support directory, a random generation subdirectory, SHA-256 filenames and a flushed staging file followed by rename. Web stores media in a generation-specific Cache Storage cache and the database in IndexedDB via the shared SQLite worker. Application-controlled paths use validated opaque segments. A media reference can be shared by several drafts or a download. Garbage collection checks all references under the SQLite write lock.

| Relation | Integrity and lifecycle |
|---|---|
| `local_schema` | Version PK and completion time. SQLite user_version is checked by the opener. |
| `owners`, `retired`, `cleanup` | A singleton row binds UID, canonical role, epoch, session identifier hash and unique generation. Retired session hashes fence stale reactivation. Pending generation IDs survive interrupted file disposal. |
| `drafts` | PK (generation, draft ID), kind restricted to post or project, JSON allowlist, revision and updated time. One project draft and one post draft per selected community. Updates compare the saved revision. |
| `draft_media` | Composite draft FK with cascade, ordered slot PK per draft, digest and expected bytes. Restore verifies size and digest before decoding images. |
| `bookmarks` | PK (generation, resource), saved time and recency index. Online resource metadata and links require a fresh authorized read. |
| `downloads` | PK (generation, resource, version), display filename, expected size, optional checksum, completion/check times and state. Pending, available, failed, missing and revoked have distinct meanings. Only verified managed bytes can become available. |
| `operations` | Global UUID PK, unique active operation per (generation, draft), frozen payload and revision, created/updated times, lease token, expiry, attempts, state and result ID. Confirmation clears the frozen content and detaches the operation before deleting the confirmed revision. |

A member can edit an incomplete draft. Debounce is 450 ms. Explicit save commits immediately. Confirmation is distinct from a local save. An interrupted or unacknowledged submit retains its draft, immutable payload and operation ID. Claiming a send uses a two-minute lease. The server checks for an existing receipt before upload and publication. After five claimed send attempts a subsequent explicit retry resolves the receipt only. Permanent rejection requires review and changed content before a fresh operation. Explicit deletion warns that an already accepted server operation survives local deletion. Publication never runs in the background.

Account switching, explicit sign-out and confirmed revocation remove outgoing records and enqueue media cleanup before exposing another owner. Activation retries pending cleanup. The shared database connection remains open for cross-tab coordination. Stale generation handles cannot read or write protected records. Restart restores the same verified session. Losing connectivity after verification permits local edits to existing drafts only. A cold offline launch cannot unlock a workspace. Browser private windows, clearing site data and eviction may erase saved work. The app declines protected persistence if the required APIs or storage are unavailable. No credential, private chat history or identity evidence belongs in a draft.

For Web serve `sqflite_sw.js` and `sqlite3.wasm` beside the application under one stable secure origin, with JavaScript and `application/wasm` MIME types and worker/WASM permitted by the site's content security policy. Private or low-storage contexts offer weaker durability. Cross-origin isolation headers were unnecessary for the verified Chrome path. Asset provenance, sizes, hashes and platform evidence are in the [phase report](CampConnect_Phase_05_Completion_Report.md).

## Historical design and acceptance plan

PostgreSQL decides shared state and access. SQLite without Drift stores app-managed state for one signed-in Auth UID on one device. No SQLite adapter, package, browser backend or cross-device bookmark sync is approved in Phase 01. [Current gap R4](RISKS.md) · [Open decisions](DECISIONS.md)

| Local store | Proposed key and payload | Recovery and privacy rule |
|---|---|---|
| Drafts | (owner UID, draft ID), kind post/project, schema version, editable content, local media refs, target, revision, stable operation ID, timestamps, submission state | Save incomplete content locally. Restore only after identifying the same owner. Stage media outside SQLite and verify references on restart. |
| Bookmarks | (owner UID, resource ID), saved time | Local intent. Refresh resource visibility before offering an online action. Mark unavailable if revoked. Cloud save history requires explicit migration treatment. |
| Downloads | (owner UID, resource ID, file/version ID), local file reference, expected size, availability, last checked | Bytes remain in owner-scoped app storage. Check existence/size at entry and reopen. Missing files become unavailable with an authorized re-download action. |
| Local schema | Schema version, completed migration markers, integrity outcome | No credentials or private keys. Transactional upgrades preserve prior records or recover to last valid schema. Decline incompatible writes. |

## Submission and recovery

1. Persist draft content and operation identity before sending. Use distinct states for editing, saved locally, pending online confirmation, failed and server-confirmed. Report local save success only after the storage transaction commits.
2. On submit, validate fields locally, then let the service re-check identity, status, permissions and referenced catalogs. A shared mutation requires connectivity. Never queue Admin decisions as a successful action. Offline UI explicitly identifies unsent work.
3. Serialize submitted content/version against the operation ID. The service records (actor, command, operation ID), request fingerprint and result with the change. Equal retry returns the same outcome. Changed content under an already-submitted identity requires resolution or a new submission. Retry transient failures with bounds; access denial requires fresh authorization.
4. If acknowledgement is lost, reopen the same owner's pending record, resolve outcome with the server and reuse the same operation ID. Never duplicate a post, file association or project. Remove the draft only after recording confirmed result. Reconcile staged media on cancellation or confirmation.
5. On logout/account switch stop retries, subscriptions and pending UI callbacks, clear private app-managed records, media, memory and downloads for the outgoing identity according to the approved cleanup policy. Warn about unsent locally held work before voluntary logout. Preserve restart continuity during the same owner's signed-in session. Files exported to user-managed storage cannot be recalled. Clarify exact retention under OI-09/17.
6. Browser persistence is conditional. Probe a real transaction and reopen it before declaring availability. Handle quota, denied storage, private browsing and eviction. An in-memory draft must say it will be lost on close. Multiple tabs use a revision/compare-and-set or single-writer strategy and detect conflicts before overwriting a newer edit.

## Phase 05 compatibility spike

| Target | Experiment using synthetic accounts | Acceptance evidence |
|---|---|---|
| Android baseline | Restart/kill between local save, upload and server acknowledgement; revoke permission; remove downloaded file; switch accounts. | Recover same draft and operation, single publication, correct missing-file state, zero cross-owner reads. |
| Candidate Windows/Linux/macOS, tested separately if selected | Verify adapter availability, app data paths, file locking, schema upgrade failure, restart and account cleanup on each native host. | Platform/version, adapter, migration recovery result and file ownership evidence for each supported OS. |
| Web and each proposed browser | Normal/private mode, disabled or full storage, refresh, tab conflict, crash, version upgrade and eviction. | Capability table, truthful fallback, resolved conflicts, no false saved state and no duplicated shared write. |
| iOS if selected | Repeat native restart, sandbox-file access, migration, logout and accessibility checks on Apple tooling. | Owner-approved inclusion and results on the target version. |

Deliver an adapter comparison, migration/rollback evidence, platform support matrix and a recommendation to the owner. Test backups and disposal without copying local credentials. [Platform and release contract](DEPLOYMENT.md)

## Phase 02 logical SQLite schema

One private database per UID where the adapter allows it. Also store and check the UID on every owned row. TEXT IDs are canonical Auth UUIDs, local UUIDs or documented opaque server IDs. INTEGER times are epoch milliseconds UTC. Enable foreign keys on every connection. No credentials or tokens. NULL is allowed only where marked “?”. Other fields are required with no implicit default unless shown. Composite keys prevent another UID's data being attached to a local document.

| Table | Columns, keys and checks | Reads, recovery and disposal |
|---|---|---|
| local_versions | singleton INTEGER PK fixed 1, version INTEGER, migration_id TEXT, completed_ms INTEGER | Global DB compatibility metadata. Migration record and schema change commit together. Check supported version before opening writable. |
| owners | uid TEXT PK, generation INTEGER DEFAULT 1, cleanup_pending INTEGER DEFAULT 0 with values 0/1 | Compare generation for every async job. Switch/logout fences writers before cleanup. Retain a cleanup marker across an interrupted purge. |
| drafts | uid TEXT FK owners, draft_id TEXT, kind TEXT, payload_json TEXT, target_id TEXT?, revision INTEGER DEFAULT 1, state TEXT DEFAULT editing, updated_ms INTEGER; PK(uid,draft_id) | Mandatory kinds post/project; allow other expressly approved long-form types through a versioned allowlist. Payload version inside JSON; never cache identity evidence, OTP, private chat or Admin decisions as generic drafts. States editing/saved/pending/failed/confirmed. Index (uid,updated_ms,draft_id). |
| draft_media | uid TEXT, draft_id TEXT, slot INTEGER, local_ref TEXT, expected_bytes INTEGER?, digest TEXT?; PK(uid,draft_id,slot), FK(uid,draft_id) → drafts | Slot ≥0. Relative opaque reference under that UID's private media directory. Resolve and verify containment/existence on reopen; missing media requires reselection. |
| bookmarks | uid TEXT FK owners, resource_id TEXT, saved_ms INTEGER; PK(uid,resource_id) | Device-local intent, never asserts read rights. Index uid,saved_ms,resource_id for recent saves. No silent legacy cloud import. |
| downloads | uid TEXT FK owners, resource_id TEXT, version_id TEXT, local_ref TEXT, expected_bytes INTEGER, digest TEXT?, state TEXT, checked_ms INTEGER?; PK(uid,resource_id,version_id) | State downloading/available/missing/failed/revoked. Bytes outside DB. Download to owner temporary file, verify digest/size, atomically rename, then commit available. Reconcile both directions after crash. Refresh entitlement before a new server action. |
| pending_ops | uid TEXT FK owners, op_id TEXT, draft_id TEXT?, action TEXT, digest TEXT, submitted_revision INTEGER, payload_json TEXT, state TEXT, result_id TEXT?, attempts INTEGER DEFAULT 0, updated_ms INTEGER, lease_owner TEXT?, lease_until_ms INTEGER?; PK(uid,op_id), optional composite FK(uid,draft_id) → drafts | State ready/sent/unknown/failed/confirmed. Freeze the submitted payload and revision in the operation envelope. Unique (uid,draft_id,submitted_revision,action) for draft submissions. Persist payload before send. |

Compare-and-set draft revision on save. Report “saved” only after transaction commit. Serialize operation claim with an expiring lease and compare-and-set; after restart a new worker queries authoritative receipt before replaying identical input. The backend's stable op key protects against two tabs with skewed clocks. Editing a submitted draft creates a new revision, never overwrites the frozen payload. For cleanup unlink confirmed operation from draft or remove its child row before deleting draft; preserve receipt for its approved retry horizon. SQLite upgrades run in one transaction with version and integrity checks, retaining a recoverable last-known-good copy in private storage. Disk-full or incompatible schema leaves previous data intact and reports failure. Encrypted-at-rest capability and OS/browser file protections need evidence on each selected host.

Restart during the same authenticated session restores only that account's work. On logout or account switch cancel requests, revoke old generation, clear outgoing DB rows, temp media and app-managed downloads, clear memory and subscriptions, and complete pending cleanup before any subsequent open. An explicit user export is outside app control. Browser tabs coordinate invalidation and leases; when persistence, locking or capacity cannot be proven, use a clearly labeled volatile draft and disable durable retry/download promises. [Android, desktop and Web spike above](#phase-05-compatibility-spike) · [Device/server view](Phase02/diagrams/local-cloud.mmd)

## Phase 09 community evidence

Photo-post reconciliation uses the owner/epoch-scoped frozen envelope. A missing upload is recoverable using the same operation ID. Clear the draft after trusted confirmation or explicit discard. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

Post edit drafts retain the original post ID, expected update timestamp and ordered image bytes. The optional category ID and its display label survive reopening. Only the ID enters the publication envelope. An explicit clear survives restarting the editor.

## Phase 10 · Home and discovery

Phase 10 stores no feed pages, search history or social bookmarks in SQLite. The post and project shortcuts reuse the account-owned draft editors and established receipt paths. Feed windows and search results are transient and tied to the authorized session. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

Version 3 rebuilds drafts and draft_media transactionally, retaining identifiers, attachments, operations and foreign keys. Resource drafts accept exactly one selected document of at most 10,000,000 bytes; an incomplete draft may omit it. A completed download records the verified size and SHA-256. Inventory checks actual app-owned bytes. Opening or exporting rechecks live entitlement. Leaving the account fences stale callbacks. Removing a managed copy preserves shared referenced content and any separately exported copy. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)

## Phase 12 mentorship

Schema v4 adds account-owned mentorship and mentorshipDecision drafts. F08 retains the author’s structured input. Decision recovery stores the target, action and observed revision. Both use the existing frozen operation, epoch, retry lease and authoritative receipt. The workspace reopens unfinished operations. Private relationship history stays on the server. The schema upgrade copies existing drafts and media under the original foreign keys.

## Phase 13 project collaboration

Schema version 5 retains earlier account generations and adds project application, lifecycle, decision and membership draft kinds. The device stores account-bound form data, stable operation identifiers and frozen request payloads. Resolve a lost acknowledgement against the original server receipt. Project discussions, team rosters and attachment bodies have no new SQLite replica.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 14 · Private messaging

Version 6 adds directRequest and directMessage to the account-generation draft allowlist. Direct-message operations freeze sender-authored text, reply reference and staged file IDs for original-operation retry. The device stores filenames for draft presentation. A committed send clears its draft and frozen payload through the existing receipt flow. An offline edit can update an existing unsent message on a verified device. Shared history, recipient content and typing are fetched from the service. [Draft implementation](../lib/local/draft_repository.dart)
