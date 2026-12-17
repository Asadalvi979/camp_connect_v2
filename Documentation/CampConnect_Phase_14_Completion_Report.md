# Phase 14 · Private messaging

Phase 14 adds one-to-one messaging to the Student and Alumni campus application. The server decides who can contact whom, which messages each participant can see, and whether a file can still be retrieved. Engineering recommends qualified local acceptance. The project owner’s decision is pending. [Verification ledger](Phase14/Verification.md)

## Authorization and starting point

The owner accepted Phases 13 and 13A, lifted the Phase 14 hold, then approved the private-file limits, request limits and exclusive global-deletion cutoff. Fourteen of twenty roadmap phases have owner acceptance. This work started on main at `0d6581bf202c48b133408c46c778139a3187617f` with an empty index and an existing modified working tree. The 399 inputs in the Phase 13A manifest matched at baseline. That review recorded 153 Flutter tests, 41 backend tests, 25 focused widget checks, two architecture gates, twelve browser SQLite scenarios, three debug builds and 29 database migrations. Its 47 indexed screenshots had 46 distinct contents. [Owner checkpoint](Phase13/Final_Acceptance.md) · [Baseline](Phase13A/Verification.md)

## Requirements and implementation audit

SRS v1.3 controls FR-057–063, FR-104, FR-116 and FR-117. FR-036, FR-067, FR-107, FR-113 and FR-119 cover connected entry points, notifications, reporting and privileges. F14 and A15–A19 cover requests, blocks, delivery, deletion and case evidence. The former document model mixed display state with authorization, provided a shared preview and accepted a numeric read position. Its history window grew upon pagination. The new query calculates previews per viewer and issues opaque acknowledgment tokens after a recipient fetches the message. [Requirements matrix](Phase14/Messaging_Acceptance.md)

## Schema, migration and recovery

PostgreSQL stores an ordered participant pair, request history, directional blocks, server-sequenced messages, participant hides, session-bound fetch tokens and ordered files. Typing rows are unlogged and expire. Personal topics carry an empty invalidation payload. The private bucket permits authorized create-only staging. A relational view computes the two participant perspectives. Current-session commands read private history. Compatibility metadata supports existing entry points. [Schema](DATABASE.md)

Two forward migrations follow the 29 inherited migrations. The first retains source records and maps corroborated history. It preserves valid message ownership, identifiers, server timestamps and tombstones. Duplicate pair candidates and uncertain associations receive an explicit hold. A historical Accepted label alone cannot enable contact. The second migration marks expired upload intents for reclamation before an object can be deleted. The previous architecture and source documents remain available for operator reconciliation. [Migration](MIGRATION.md) · [Source comparison](Phase14/Receipts/source-comparison.json)

## Eligibility, requests and sending

Both people must be eligible members. Either participant's block stops contact. Accepted message requests and accepted, completed or ended mentorships authorize conversation. Project and community membership do not establish a direct-message grant. Each pair permits one pending text introduction. The recipient can accept or reject and the requester can withdraw. Server configuration sets a ten-request outgoing cap and a 72-hour rejection cooldown for the same directed pair. A voluntary withdrawal releases its slot immediately. Requests have no automatic expiry.

Sending validates the actor, session, pair, block state, content, parent and files inside a serializable transaction. The server allocates identity, sequence and timestamp, binds validated files, saves the receipt and queues the participant notification. Draft submission freezes the original payload and operation ID. Recovery asks the server for the same receipt. Server notification text contains a generic prompt. [Messaging matrix](Phase14/Messaging_Acceptance.md) · [SQLite](SQLITE.md)

## History, reads, typing and deletion

History uses pages of 30 with a timestamp and message-ID cursor. Reads, quoted replies, the latest preview and unread totals apply the caller's visibility. A committed send shows Sent. A device's acknowledgment of a fetched message establishes Delivered. The Flutter thread requests Read for incoming messages intersecting the foreground viewport. These transitions are monotonic across devices. Eligible typing signals depend on a current session. The server's five-second expiry and a client timer clear stale indicators.

Either participant can hide a message across their own devices. Only its sender can delete it for everyone within the first 24 hours. Global deletion clears its ordinary body and revokes attachment retrieval. A participant block retains granted history and stops new sends, typing and outward acknowledgments. Both directions must be clear before the prior grant resumes. [Private-file matrix](Phase14/Message_File_Acceptance.md)

## Confidentiality and reporting

The file broker authorizes each download and Web PDF range from the current session, message, participant and file association. Accepted formats are JPG/JPEG, PNG, PDF, DOCX, PPTX and XLSX. Office documents are download-only. Authenticated preview is available for images and PDFs. Validation inspects actual bytes in trusted code. The broker checks stored length and digest. A submitted report can retain the selected message text apart from its ordinary visibility. Assigned reviewers receive that evidence. Flutter provides no ordinary Admin chat browser. Service-backed access control and transport protections are the applicable confidentiality model. [Security](SECURITY.md) · [File acceptance](Phase14/Message_File_Acceptance.md)

## Application, local data and UI

The Student and Alumni shell opens the inbox, scoped name search, request actions, thread, attachment previews and contextual message actions. Wide threads include a conversation directory. Compact layouts use a separate thread and composer. Profiles, mentorship and notifications lead back to authorized data. SQLite version six supports account-owned introduction drafts, message drafts and frozen submissions. Downloaded bytes and server history have no persistent conversational replica in SQLite. [Screens](SCREENS.md) · [Rendered evidence](Phase14/Screenshot_Index.md)

## Verification, risks and next decision

Independent actors use actual loopback Auth, PostgreSQL, Edge, Storage and Realtime. The ledger distinguishes backend contracts, observed two-client delivery, browser behavior and build results. It records earlier failed attempts as well as bounded rechecks. Source hashes include uncommitted inputs. [Verification and commands](Phase14/Verification.md) · [Realtime](Phase14/Realtime_Verification.md) · [Changed source inventory](Phase14/Receipts/source-comparison.json) · [Source manifest](Phase14/Source.sha256)

Global R2, malware scanning, hosted authorization and in-flight revocation, historical bearer-link review, PDF range cost and validator compatibility remain open. Other carried risks include CMS signup concurrency, enumeration and abuse controls, historical publication and Auth failures, hosted Realtime, OTP limits, Admin inactivity, actual Brevo delivery, institutional catalogs and identity evidence, retention and account deletion, native-device and physical accessibility, monitoring, backup/restore and production approval. Phase 17 retains visual and accessibility refinements. [Risk register](RISKS.md)

The next roadmap scope, subject to separate owner authorization, is Phase 15 announcements and notifications. It covers audience authorization, scheduled and expired announcements, duplicate-safe delivery and the recipient inbox. [Roadmap](ROADMAP.md)

## Owner decision record

All 155 Flutter tests, 45 embedded backend tests, two architecture checks and 14 browser SQLite scenarios passed. Android, Linux and Web debug builds succeeded.

Independent messaging completed 15 distinct groups across the extended run and the targeted rechecks. The extended run passed nine and failed four. The four interrupted groups then passed with fresh sessions. All 17 distinct browser scenarios have completed passing receipts. A subsequent screenshot refresh was interrupted after it captured the switched-account state. The earlier account-switch run completed its assertions. The index contains 49 distinct final-build screenshots. [Ledger](Phase14/Verification.md) · [Screenshot index](Phase14/Screenshot_Index.md)

Native historical reconciliation passed. The source set contains 31 migrations, including all 29 verified inherited files. Guarded shutdown checks for the integration and reconstruction workspaces passed. [Migration rehearsal](Phase14/Receipts/historical-reconstruction.json) · [Shutdown](Phase14/Verification.md#shutdown)

| Owner decision area | Local outcome |
|---|---|
| Independent authorization | Participant, session, role, wrong-topic, file-parent and assigned-evidence controls have positive and denial receipts. [Messaging matrix](Phase14/Messaging_Acceptance.md) |
| Attachments | Real private Storage accepted each approved format. The authenticated image and PDF rendering results, release restrictions and reclamation conditions are recorded separately. [File matrix](Phase14/Message_File_Acceptance.md) |
| Realtime | Live thread and inbox delivery, typing expiry, read status, block and unblock, reconnection, restart, revocation and account switching passed. [Realtime matrix](Phase14/Realtime_Verification.md) |
| Cross-module | Mentorship, project collaboration and private files, academic document downloads and authenticated PDF ranges passed. [Commands](Phase14/Verification.md) |
| Failed attempts | Earlier service and browser attempts failed during authorization setup, range delivery, typing observation and attachment-menu selection. The ledger retains the attempt-level exits and subsequent passing checks. |
| Blocked | Hosted release, global R2, malware-scanning and operational gates in the risk register. The worker CPU and memory observations require operational qualification. |
| Deferred | Hosted revocation and delivery reliability, institutional ownership decisions, production recovery and deployment. |
| Not Run | Physical-device keyboard, native export and physical accessibility qualification. |

**Recommendation.** Recommend qualified local acceptance of Phase 14, subject to the stated hosted, operational and physical-device release gates. Expired staging access stops at 24 hours. Physical disposal of unattached objects runs in bounded batches on a subsequent staging request. Scheduled cleanup during idle periods remains open. The owner controls local acceptance. The accepted roadmap count is 14/20 (70%). [Risk register](RISKS.md)
