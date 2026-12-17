# Phase 14A private messaging owner review

The production-entry Web app rendered the inbox and authorized message history at seven widths from 320 to 1920 pixels, at standard and 200% text. On desktop the sidebar, directory and conversation remain available together. Compact screens open a dedicated conversation with a bottom composer. The complete corrected Flutter suite passed all 158 tests. Static analysis and the Android, Linux and Web debug builds passed. [Visual review](Visual_Review.md) · [Accessibility review](Accessibility_Review.md) · [Verification ledger](Verification.md)

## Message identity and privacy

The historical FR-116 test matched “Read” elsewhere while the intended bubble still showed “Sent”. Two independent runs on the corrected build showed Sent, Delivered and Read on one identified message per run. Inbox-only and covered threads left Read unset. A blocked or revoked recipient session could not advance it. The targeted deletion test preserved both neighboring messages. An unacknowledged send recovered exactly one committed message, and an account switch showed the new member’s empty inbox. [Receipt verification](Receipt_Verification.md)

Private attachment checks exercised selection, removal, rejection of oversized and unsupported files, an image-only send, the authenticated PDF viewer, and download-only Office presentation. Global deletion removed a private image from an already-open viewer. [Screenshot index](Screenshot_Index.md)

## Verification scope

The backend inventory contains 45 passing tests across 25 files, with zero failures, skips, cancellations or todos. The two architecture gates and fourteen browser SQLite scenarios passed. The original Phase 14 evidence remains intact, including its 49 screenshots. All 31 migrations retain their original hashes. [Backend inventory](Backend_Test_Inventory.md) · [Baseline](Receipts/baseline.json) · [Source manifest](Source.sha256)

Local measurements vary by operation and by run. The second two-device run recorded warm median Delivered at 2,601 ms and Read at 5,233 ms. Three offline recoveries took 1,056–2,004 ms after connectivity returned. One controlled service restart took 14,838 ms including stopping and starting the service. NFR-001 remains open. [Performance observations](Performance_Observations.md)

Fifteen distinct independent messaging groups passed across the main and focused runs. The main run passed twelve groups and failed one. The same JPEG, private Storage and expired-staging assertions then passed in isolation with the normal worker lifetime. The main run also verified byte-for-byte downloads for a five-file attachment-only message, an authenticated partial PDF response, and revocation after deletion. The visibility suite verified simultaneous introductions and convergence between recipient devices. [Main run](Receipts/messaging.json) · [Staging rerun](Receipts/messaging-staging.json) · [Concurrency](Receipts/messaging-concurrency.json) · [Visibility](Receipts/messaging-visibility.json)

The request screens showed both the server-enforced pending limit and the rejection cooldown. The mentorship regression also passed its separate three-request limit and three-day boundary. Academic documents passed authenticated PDF range delivery, Office downloads and replacement checks. [Request feedback](Receipts/p14a-policy-4.json) · [Mentorship](Receipts/mentorship-2.json) · [Academic files](Receipts/academic-documents-2.json) · [Replacement](Receipts/academic-replacement-final.json)

The complete project regression passed with the normal worker lifetime, including the removal of an expired upload, retention of an attached PDF, revocation, lifecycle and replay. Its earlier single-request-worker run stopped at background cleanup. [Project run](Receipts/projects-3.json) · [Earlier attempt](Receipts/projects-2.json)

## Owner decision

Recommend qualified local functional acceptance of Phase 14 and 14A. All 20 browser scenario groups passed on their final runs. The archive contains 79 distinct visually reviewed screenshots, six labelled before-and-after comparisons and a 420-entry source manifest. The archive verifier reopens the ZIP and checks the hashes of every indexed image and comparison. The historical failures and focused reruns remain inspectable. [Screenshot index](Screenshot_Index.md) · [Comparison inventory](comparisons/index.json) · [Verification ledger](Verification.md)

The named disposable service released its owner lock. All three recorded ports refused connections, the CLI reported zero endpoints and the inspection found no owned test or build processes. [Shutdown receipt](Receipts/shutdown-101534.json)

Owner acceptance remains pending at 14 of 20 main phases (70%). Phase 15 requires a separate owner decision.

## Release qualifications

Global R2, historical publication and concurrent CMS signup HTTP 500s, enumeration protection, abuse and OTP controls, administrator inactivity, hosted Auth and Realtime reliability, the protected file broker, upstream PDF efficiency, in-flight revocation, malware and validator compatibility, and scheduled cleanup remain open. Institutional catalog, identity and retention decisions, physical-device accessibility, native export, monitoring, backup, restore and deployment still require qualification or approval.
