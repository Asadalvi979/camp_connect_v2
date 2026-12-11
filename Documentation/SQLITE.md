# SQLite and offline data contract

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
