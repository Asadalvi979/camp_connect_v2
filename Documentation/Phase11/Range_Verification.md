# Phase 11D range verification and owner decision

**14 December 2026 · Local engineering acceptance recommended for academic files · Production release held**

The authorized GET returned HTTP 206 with the exact first 16 of 8,192 bytes, Content-Length 16 and Content-Range bytes 0–15/8192. The gateway also returned 416 with the authorized total and an empty body for an unsatisfiable interval. The production Flutter Web reader rendered and navigated a 410,794-byte, three-page PDF. An access change blocked the next request, and closing the viewer or switching accounts fenced a response already in flight. The owner can accept the Phase 11 academic file scope locally. This recommendation does not transfer the Phase 09 decision or authorize Phase 12.

## Source and environment

The initial HEAD was `0d6581bf202c48b133408c46c778139a3187617f` on main, one commit ahead, with an empty index and existing changes. All 360 Phase 11C inputs matched the expected digest `ccef6d24b22ad85e7d23aee2476e24fcc582fcb816c392d794d9fcd24dbfe44c`. The final 366-entry manifest is `845fc4de29e5e6e1890396e74472f08eac23d49772b80aed18276393c0218b71`. The attached comparison names the changed files, includes hashes of the web build assets, and verifies all 57 previously delivered screenshots against the preserved ZIP. The original 23 migrations and dependency locks remain applicable. [Source manifest](Source.sha256) · [Input comparison](RangeReceipts/source-verification.json)

The native loopback stack was `campconnect-p03-3bc388814164176a`. Its ownership marker, available owner lock, refused ports and lack of matching verification jobs were checked before startup. The initial host observation was 8 CPUs, 3,081 MiB RAM available, 3,144 MiB swap used and a 1-minute load of 1.86. PostgreSQL, Auth, REST, Storage, Studio, Mailpit, Edge and Realtime passed preflight. Heavy service, build and rendered suites ran sequentially. [Preflight](RangeReceipts/preflight.json) · [Service health](RangeReceipts/health-062547.json)

A later final-build browser attempt recorded only 504 MiB available and 4,095 MiB swap in use. The gateway answered OPTIONS with 204 and the authorized preview GET with 503. Two resource library requests also returned 503. This is a local availability failure. The initiating cause remains unconfirmed. The idle Gradle daemon was identified by creation during this build and exclusive project working directories. After releasing it, the owned stack was restarted and health-checked before the controlled rerun. [Resource sample](RangeReceipts/render-resources.json) · [Sanitized gateway observation](RangeReceipts/pressure-observation.json)

## Protocol and access

| Check | Actual local result |
|---|---|
| Original request | POST preview returned all 8,192 correct bytes with HTTP 200 and no Content-Range for a 16-byte request. The old handler returned 405 on ordinary GET. The fresh pre-change test exited 1. [receipt](RangeReceipts/before-062626.json) |
| GET ranges | 0–15 → 16 bytes, 100–199 → 100, 0–0 → 1, 8000–EOF → 192, suffix 64 → 64, 8188–99999 → 4. Each body matched the same slice of the full verified reference. Unsatisfiable ranges returned 416. The full response, ignored invalid/unsupported/multiple ranges, overflow-sized numbers, strong and stale If-Range were checked. [receipt](RangeReceipts/protocol-063101.json) |
| Identity and publication | Anonymous 401, pending 403, suspended/deactivated 403, old restored sessions 401. An independent eligible reader still got matching bytes from another authorized resource. Fresh authorized logins worked after restoration. Retired, removed, restricted, wrong-parent and Office versions returned 404. Invalid purpose returned 400. Negative responses exposed no PDF validator, Accept-Ranges or Content-Range. [receipt](RangeReceipts/access-063123.json) |
| Byte and operation preservation | Another actor could not appropriate a stage. Competing validated replacements yielded one winner, stale retries preserved the winning bytes, and authorized whole-file PDF/Office delivery, private Storage access controls and publication receipts retained their passing checks. The file limit is 10,000,000 bytes. [receipt](RangeReceipts/replacement-063249.json) · [receipt](RangeReceipts/whole-063310.json) · [receipt](RangeReceipts/formats-064916.json) · [receipt](RangeReceipts/size-064937.json) |

## Final browser evidence

The original Flutter entry, real local Auth, local gateway and private file service supplied the data. A separate same-origin browser tab without Playwright routing observed the real **204 OPTIONS** and read the CORS-exposed headers. The primary page made **28 observed GET responses with HTTP 206** and **1 HTTP 404** after restriction. The viewer opened with a 16-byte read and used larger PDF.js chunks. The test checked rendered page text, next-page navigation, zoom, responsive width, temporary failure and explicit retry. Two controlled delays held genuine upstream 206 responses while the viewer closed or the SDK accepted a second synthetic login. Late bytes could not repopulate the canvas. The network record contains only method, status, interval and byte counts. [Network evidence](screenshots/11d-range-jNsveI/network.json) · [Screenshot/source hashes](RangeReceipts/rendered-evidence.json)

| Scenario | Viewport (pixels) | Screenshot |
|---|---|---|
| First PDF page | 1440 × 960 | [pdf-range-desktop.png](screenshots/11d-range-jNsveI/pdf-range-desktop.png) |
| Second PDF page after navigation | 1440 × 960 | [pdf-range-page-two.png](screenshots/11d-range-jNsveI/pdf-range-page-two.png) |
| Second page fitted to mobile width | 390 × 844 | [pdf-range-mobile.png](screenshots/11d-range-jNsveI/pdf-range-mobile.png) |
| Access lost while preview remained open | 390 × 844 | [pdf-range-revoked-mobile.png](screenshots/11d-range-jNsveI/pdf-range-revoked-mobile.png) |

## Commands and actual exits

The linked receipts provide exact command arguments and UTC execution windows. The historical suite and browser failures remain available for incident review. The three Flutter/debug builds qualify compilation on the named targets. The mobile screenshot is Chromium at mobile width.

| Command or checkpoint | Exit | Receipt |
|---|---:|---|
| Start owned local stack | 0 | [receipt](RangeReceipts/start-062543.json) |
| Preflight · eight services | 0 | [receipt](RangeReceipts/health-062547.json) |
| Before-fix partial-response assertion on 11C source | 1 | [receipt](RangeReceipts/before-062626.json) |
| Stage changed functions to the guarded workspace | 0 | [receipt](RangeReceipts/stage-062740.json) |
| Stop old runtime | 0 | [receipt](RangeReceipts/reload-stop-062741.json) |
| Start staged runtime | 0 | [receipt](RangeReceipts/reload-start-062747.json) |
| Gateway PDF protocol, raw access, listing and signing | 0 | [receipt](RangeReceipts/protocol-063101.json) |
| Live session and resource revocation, replacement and unaffected reader | 0 | [receipt](RangeReceipts/access-063123.json) |
| Competing replacement files and stale operation replay | 0 | [receipt](RangeReceipts/replacement-063249.json) |
| Whole-file access, private staging, receipts, bookmarks, moderation and restoration | 0 | [receipt](RangeReceipts/whole-063310.json) |
| Independent PDF and Office delivery and purpose/parent isolation | 0 | [receipt](RangeReceipts/office-063333.json) |
| 15 FR-111 service controls | 0 | [receipt](RangeReceipts/fr111-063339.json) |
| Isolate initial builds | 0 | [receipt](RangeReceipts/build-stop-064443.json) |
| Flutter analyzer | 0 | [receipt](RangeReceipts/analyze-064445.json) |
| Initial Web debug build | 0 | [receipt](RangeReceipts/web-064502.json) |
| Start for first browser qualification | 0 | [receipt](RangeReceipts/render-start-064650.json) |
| Two deterministic parser and stream-integrity tests | 0 | [receipt](RangeReceipts/parser-064716.json) |
| In-flight close and account-switch unit test | 0 | [receipt](RangeReceipts/bridge-064716.json) |
| Nine academic format groups and PDF boundaries | 0 | [receipt](RangeReceipts/formats-064916.json) |
| Actual oversized object rejected at Storage | 0 | [receipt](RangeReceipts/size-064937.json) |
| Isolate final builds | 0 | [receipt](RangeReceipts/isolate-064943.json) |
| Final Web debug build | 0 | [receipt](RangeReceipts/web-final-064951.json) |
| 131 Flutter tests | 0 | [receipt](RangeReceipts/flutter-064957.json) |
| 38 embedded/Node tests, including the three focused tests | 0 | [receipt](RangeReceipts/backend-065113.json) |
| Architecture security gates for R1/FR-111 and R3 | 0 | [receipt](RangeReceipts/architecture-065248.json) |
| Android debug APK | 0 | [receipt](RangeReceipts/android-065252.json) |
| Linux debug build | 0 | [receipt](RangeReceipts/linux-065354.json) |
| Start for final production-entry browser check | 0 | [receipt](RangeReceipts/final-start-065417.json) |
| Home and campus search regression through the shared handler | 0 | [receipt](RangeReceipts/feed-final-065420.json) |
| Release memory by stopping the owned stack | 0 | [receipt](RangeReceipts/pressure-stop-065702.json) |
| Restart the same persisted local workspace | 0 | [receipt](RangeReceipts/pressure-start-065709.json) |
| Recheck all eight local services | 0 | [receipt](RangeReceipts/pressure-health-065713.json) |
| Final production-entry browser and real CORS checks | 0 | [receipt](RangeReceipts/render-final-065753.json) |
| Owned shutdown | 0 | [receipt](RangeReceipts/final-stop-065843.json) |

| Earlier browser attempts | Exit | Receipt |
|---|---:|---|
| Harness tried to create a second page on a single-page context. | 1 | [receipt](RangeReceipts/browser-064654.json) |
| The independent CORS probe navigated to a missing HTML test route. | 1 | [receipt](RangeReceipts/browser-064736.json) |
| Full rendered flow passed before the final unavailable-version wording clarification. | 0 | [receipt](RangeReceipts/browser-064812.json) |
| Final-build attempt under pressure: OPTIONS 204, subsequent authorized GET 503. | 1 | [receipt](RangeReceipts/render-final-065502.json) |

## Acceptance boundaries

- **A09 and A10.** Local academic byte limits, validated contents, private staging, confirmed publication, conflicting replacements and retired versions have passing evidence.
- **A11 and FR-114.** Local Flutter Web preview, verified metadata, Office download and resource moderation are qualified. Native clients use authorized whole-file export. Physical-device behavior and accessibility qualification remain open.
- **A28.** The academic subset is locally qualified for range delivery, range-boundary revocation and current-version isolation. Upstream Storage still supplies a complete stream for unchanged whole-object digest verification. Hosted buffering, operating cost and in-flight revocation at deployment need separate measurements. Previously delivered bytes cannot be recalled.
- **Global R2 and release.** Other enabled file classes, legacy bearer grants, historical HTTP 500/503/504 investigations, Realtime reliability, institutional catalog/CMS assurance, OTP/Admin-session limits, Brevo, file policy and retention, backup/restore, monitoring and release approval retain their existing gates. Local success does not establish a common historical failure cause.

The final named stack stop exited 0. Both loopback ports 54901 and 54902 refused connections, the owner lock was available and zero matching verification jobs remained. Restart that same stack before using the Android Studio emulator configuration. [Shutdown evidence](RangeReceipts/shutdown.json)
