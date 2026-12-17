# Phase 11 verification ledger

Local synthetic data only. All times in the ledger are UTC. A zero exit is required for a suite pass. An individual assertion printed before a failed exit is credited only to that assertion. Logs with no terminal receipt are interrupted.

## Current disposition

Phase 11C passed the three outstanding regression scenarios. Its partial-delivery check exited 1. Phase 11D reproduced that failure, added an authenticated range interface and recorded a passing protocol, revocation and final production-browser matrix. The final source passed 131 Flutter tests, 38 backend tests, two architecture gates, and Web, Android and Linux debug builds. [Phase 11D command ledger](Range_Verification.md). [Final acceptance](Final_Acceptance.md) · [Refined evidence index](OwnerReview/INDEX.md)

## Baseline and diagnostics

At resumption there were 52 previous terminal receipts. The earlier identity and empty-state browser runs had no recorded exit. The operator inventory found 15 academic file operations. The validated PDF staged at 13:56:19 UTC had one stored object and zero resource rows, current attachments or receipts. The PDF submitted before the bookmarking outage had all four. Earlier envelopes were preserved as found. See the incident timeline in the [engineering report](../CampConnect_Phase_11_Completion_Report.md#4-root-cause-analysis).

## Historical checks

| Check | Result | Evidence |
|---|---|---|
| Actual PDF 9,999,999 and 10,000,000 bytes | Passed | Each trusted validation succeeded in the formats runner |
| Intent declaring 10,000,001 bytes | Passed | Explicit 400 from trusted command |
| DOCX, PPTX, XLSX | Passed | Published and downloaded bytes were compared |
| Previous resource suite | Failed | Isolated lookup returned HTTP 500, another run returned 503 |
| Clean and historical rehearsal | Passed | 23 migrations, five original resource records preserved on rollback and reconciled, both owned rehearsal stops exited 0 |
| Previous Flutter | Passed | 127 tests, analyzer exit 0 |
| Previous debug compilation | Passed | Android, Linux and Web exit 0 |
| Original R2 executable | Blocked | Historical acceptance specification found. No distinct runnable original R2 target was identified |
| Hosted, native-device and institutional qualification | Deferred | Local synthetic Phase 11 scope |

Logs are stored under `/tmp/camp11` (earlier) and `/tmp/camp11-resume` (resume). The durable receipts below report sanitized observations.

## Resume checkpoint after the controlled outage

| Command on the named disposable stack | Exit | Observation |
|---|---:|---|
| `academic-outcomes` | 0 | Read-only inventory of 15 previous operations |
| `stage-functions`, `stop`, `start` | 0 each | Corrected dispatch staged and loaded |
| `academic-recovery-start` | 0 | Discarded the acknowledgement. Database counts changed from 0/0/0 to 1/1/1 for resource, current file association and receipt |
| Controlled `stop`, original authenticated lookup, `start` | 0 each | The original lookup received ECONNREFUSED during the actual outage |
| `academic-recovery-resume` | 0 | Fresh process recovered the frozen envelope, concurrent replay preserved counts 1/1/1, conflicting payload rejected, suspended owner denied receipt, replay and file access |
| `academic-files` | 0 | Verified byte-identical delivery, stored-stage privacy, anonymous/pending/suspended denial, private bucket, no client listing or signing, direct mutation denial, bookmarks, reporting, restriction, restoration, interrupted replacement, retired version denial and owner removal |
| `academic-formats` | 1 | Both actual boundary PDFs accepted and 10,000,001-byte intent denied. A subsequent beginAcademicUpload failed with 503 before the remaining cases |
| `integration`, `identity`, `catalog` | 0 each | Standard local services, canonical identity and academic catalog regressions completed |
| `profiles`, `cms` | 1 each | Profile run received 503 during private fixture handling. The structured CMS runner also exited nonzero |

Recovery operation `b0b44256-290c-4203-997d-eb39d220cde9` retained its original identity across service restart. Its single resource, association and receipt were verified directly before replay, after concurrent replay and after revocation. The formats failure carried request ID `20f225fd-facd-49c1-8aac-48a278d12e9f`. The Edge log identifies the live Auth boundary before command parsing. The underlying reason for that Auth failure remains unconfirmed.

At the interruption checkpoint the community suite had started without a terminal receipt. Subsequent regressions, final-source Flutter verification, expanded browser evidence, source freeze and final shutdown had no confirmed receipts in this resume run. The earlier builds and 127 tests predate the recovery changes. R2 and local acceptance remain open.

## Phase 11B targeted investigation

The same owned loopback stack was still up. No prior integration or build process was alive. The prior community log had no terminal exit. The 11B starting tree was dirty on the same HEAD with an empty index. Only one service suite was scheduled at a time. [R2 case mapping](R2_Acceptance.md)

The previous CMS failure was HTTP **504** at the synthetic Admin password login, `phase08a.mjs:51`, after the academic correction request. That call goes directly to local Auth through the gateway. The successful conflict, case-normalization and cross-role controls preceded it. The 11B run reached the final legacy-account verification, then returned HTTP 503 on line 55. The gateway independently recorded the legacy login returning 200 at 15:11:04.506 UTC, followed by the personalProfile Edge request returning 503 at 15:11:25.140 UTC. The preceding administrative decision returned 204; the new session had already verified the unchanged CMS claim and progressed semester.

The historical profile runner reported a private-fixture negative expectation returning 503. The earlier harness preserved the stage but omitted its call site and request ID. Edge request `e60fb03a-7017-4eb8-811e-4e7a00c29cc2` reached the Auth boundary before command parsing at 14:20:13 UTC. The historic gateway log and serial test order narrow the earlier failure to the applicant’s missing-evidence resubmitAlumni call. The invalid saveIdentityFile control returned 400 at 14:19:50.681 UTC, then the next Edge call returned 503 at 14:20:13.960 UTC while expecting 409. The client did not retain a response ID. In 11B the entire same private fixture, access, replacement and resubmission sequence passed. A later check of the old student session after graduation returned 503 at line 248 instead of the required 401/403. Profile verification remains failed.

Preflight passed PostgreSQL 17.12, Auth, REST, Storage, Mailpit, Studio, Edge method handling and Realtime connection checks. A separate Auth deadline was recorded at 14:21:30 UTC. During the sequential 11B run, memory pressure was visible with 4 GiB swap occupied and about 417 MiB available at one sample. Earlier samples showed the local Edge process near 2 GiB RSS. These establish constrained host conditions. They do not identify the cause of each request or prove pool saturation, a restart, or a resource authorization defect. The earlier bookmarking connection timeout and separate worker CPU-limit cancellations retain their original classifications.

Full academic formats passed on 11B, including both actual boundary PDFs, rejection of the oversized intent, failed-validation cleanup, owner-bound staged association, and byte comparison of all four published formats. Historical failing exits remain above.

### Local service and client findings

The interrupted community runner was repeated on its own. It passed initial community, media, receipt, membership and reporting checks before timing out in the author comment/post removal scenario. The independent FR-111 access, trusted draft and Realtime recovery suites all exited zero. These outcomes remain separate.

Feed discovery returned 409 for the long-lived Phase 10 project fixture. Guarded read-only inspection confirmed a still-existing project, matching original owner and a receipt at epoch 16, versus current epoch 20. The service correctly rejected replay with a changed identity epoch. The synthetic test now identifies the fixture by owner and epoch and retains deterministic replay within each epoch. The original project and receipt were preserved.

The FR-111 service acceptance window (15:18:24–15:18:45 UTC) recorded a successful authorized object read and four rejected Storage requests with HTTP 400. No 5xx contributed to those denials. Synthetic invalid-signup fixtures in historical Auth-trigger tests sometimes returned HTTP 500. The absence of an identity/claim is rollback evidence; those HTTP statuses are excluded from authorization-denial evidence.

At 16:51 UTC a fresh local PostgreSQL process had a 100-connection maximum. The sampled activity view showed 16 clients and zero waiting on a lock. This is a post-restart sample and cannot establish historical saturation. Auth and Edge readiness were confirmed with the health checks. No common initiating cause was identified across the availability incidents.

The first 11B full Flutter run found reversed kind and local draft ID arguments in the new restart test. Correcting the fixture preserves the production receipt mechanism and all original assertions. A separate live retrieval test verified previously authorized bytes could not populate the incoming account after an account switch. The first final analyzer reported five lints, fixed in the affected UI code.

The first PDF screenshots showed the document page retaining desktop width when narrowed to mobile. The bundled local viewer now re-fits the current page on a width change, retains reader zoom and cancels obsolete rendering. Its browser check measures the canvas against the iframe viewport. Existing captures are retained for comparison.

### Publication recovery observed in the production entry

The earlier browser attempt stopped while document validation was still in progress. The revised test waits for the actual upstream submission receipt and for the second injected lookup failure before capturing feedback. The application receipt mechanism and the 650 ms lookup retry are unchanged. On 14 December 2026 the server confirmed operation `c676fc26-2b36-4ff3-9c14-ca59e7c2fdba`. The browser test withheld that acknowledgement, observed two controlled 503 lookups carrying the original frozen envelope and displayed the publication-unconfirmed action. The next user-initiated lookup returned the same confirmed operation. A unique-title search rendered the published resource. This check exited zero. The separate database-count and service-restart checks used operation `b0b44256-290c-4203-997d-eb39d220cde9`.

### Selected rendered evidence

| Workflow | Production Flutter Web capture |
|---|---|
| Compact library | [resource-library-compact.png](screenshots/11b-large-FV6n0u/resource-library-compact.png) |
| Desktop academic filters | [academic-filters-desktop.png](screenshots/11b-library-fwMHup/academic-filters-desktop.png) |
| Populated upload form | [completed-form-desktop.png](screenshots/11b-publish-WFwoxE/completed-form-desktop.png) |
| Review before publication | [review-publication-mobile.png](screenshots/11b-publish-WFwoxE/review-publication-mobile.png) |
| Transfer in progress | [upload-progress-mobile.png](screenshots/11b-publish-WFwoxE/upload-progress-mobile.png) |
| Server-confirmed publication | [publication-confirmed-desktop.png](screenshots/11b-publish-WFwoxE/publication-confirmed-desktop.png) |
| Unconfirmed receipt | [publication-unconfirmed-mobile.png](screenshots/11b-recovery-wFFVWf/publication-unconfirmed-mobile.png) |
| Recovered publication | [recovered-publication-desktop.png](screenshots/11b-recovery-wFFVWf/recovered-publication-desktop.png) |
| PDF preview after mobile resize | [pdf-preview-mobile.png](screenshots/11b-detail-FkzB9A/pdf-preview-mobile.png) |
| Saved resource | [saved-resources-desktop.png](screenshots/11b-saved-KSEU7V/saved-resources-desktop.png) |
| Managed download in progress | [download-progress-mobile.png](screenshots/11b-download-h1gRIu/download-progress-mobile.png) |
| Managed download completed | [managed-download-desktop.png](screenshots/11b-download-h1gRIu/managed-download-desktop.png) |
| Missing local file | [missing-local-file-mobile.png](screenshots/11b-download-h1gRIu/missing-local-file-mobile.png) |
| Restricted resource | [restricted-resource-mobile.png](screenshots/11b-restricted-CnmX4q/restricted-resource-mobile.png) |
| Report confirmation | [report-confirmation-desktop.png](screenshots/11b-report-2WNnHn/report-confirmation-desktop.png) |
| Confirmed safe replacement | [replacement-confirmed-desktop.png](screenshots/11b-edit-7astt3/replacement-confirmed-desktop.png) |
| Resource opened from Home | [home-open-resource-desktop.png](screenshots/11b-home-Z86mv3/home-open-resource-desktop.png) |
| Campus search | [campus-resource-search-mobile.png](screenshots/11b-search-IV4L4K/campus-resource-search-mobile.png) |

## Phase 11B command receipts

Commands without a terminal exit are listed independently. No conclusions about authorization are drawn from availability failures. The frozen Phase 11B inputs are recorded in [the archived 11B manifest](Receipts/Phase11B_Source.sha256). Its SHA-256 is `fdd7146fbf01fdd44ce6fa6dcca60aa75cc23dfefd64163a5dbc0fac123caa47`. The manifest covers repository-tracked and nonignored untracked source, assets, tests, platform files, dependencies, backend and tools. Documentation and generated builds are excluded.

| Label | Check | Status | Exit | Result |
|---|---|---|---:|---|
| `health` | Guarded service health | Passed | 0 | 8 individual pass messages |
| `profiles` | Account / profile regression | Failed | 1 | 5 individual pass messages FAILED Graduation review, dual mailbox verification, preserved claim and revoked prior session AssertionError Unexpected HTTP 503 |
| `cms` | Structured CMS | Failed | 1 | 3 individual pass messages AssertionError [ERR_ASSERTION]: HTTP 503 |
| `academic-formats` | Four formats and exact size boundaries | Passed | 0 | 9 individual pass messages |
| `community` | Community regression | Failed | 1 | 10 individual pass messages FAILED authors edit and remove their own comment and post; removed photos lose access TimeoutError  phase09.mjs:70 |
| `acceptance` | Independent community row/file access | Passed | 0 | 15 individual pass messages |
| `drafts` | Trusted submission receipts | Passed | 0 | 17 individual pass messages |
| `community-recovery` | Realtime recovery | Passed | 0 | 16 individual pass messages |
| `feed-search` | Hybrid feed / campus search | Failed | 1 | 6 individual pass messages FAILED published resource and project discovery Error  phase10.mjs:38 |
| `academic-r2` | Additional academic R2 controls | Passed | 0 | 3 individual pass messages |
| `build-stop` | Owned shutdown for build isolation | Passed | 0 |  |
| `analysis` | Flutter analyzer | Failed | 1 |  |
| `tests` | Flutter suite | Failed | 1 | 130 passed, 1 failed |
| `embedded` | Embedded backend suite | Passed | 0 | 34 test passes |
| `architecture` | R1 / FR-111 and R3 embedded gates | Passed | 0 |  |
| `web` | Web debug build | Passed | 0 |  |
| `linux` | Linux debug build | Passed | 0 |  |
| `android` | Android debug APK | Passed | 0 |  |
| `render-start` | Owned restart for rendering | Passed | 0 |  |
| `switch` | Live file retrieval during account switch | Passed | 0 | 1 passed, 0 failed |
| `final-stop` | First shutdown observation interrupted | Blocked | — | No terminal receipt |
| `check-build-stop` | Verified owned shutdown before final-source checks | Passed | 0 |  |
| `check-runtime` | check runtime | Passed | 0 |  |
| `check-storage-limit` | check storage limit | Passed | 0 | 1 individual pass messages |
| `check-validator` | check validator | Passed | 0 |  |
| `final-academic-access` | final academic access | Passed | 0 | PDF preview and XLSX delivery verified, wrong parent/version and Office preview denied |
| `final-android` | final android debug build | Passed | 0 |  |
| `final-cms-legacy` | final cms legacy | Passed | 0 | Historical member authenticated and personalProfile preserved the original CMS ID |
| `final-linux` | final linux debug build | Passed | 0 |  |
| `final-local-health` | final local health | Passed | 0 | 8 individual pass messages |
| `final-local-profiles` | final local profiles | Blocked | — | 2 individual pass messages |
| `final-local-start` | final local start | Passed | 0 |  |
| `final-render-start` | final render start | Passed | 0 |  |
| `final-render-stop` | final render stop | Passed | 0 |  |
| `final-sqlite` | final sqlite | Passed | 0 | 11 individual pass messages |
| `final-web` | final web debug build | Passed | 0 |  |
| `fixed-analysis` | fixed analysis | Passed | 0 |  |
| `fixed-backend` | fixed backend | Passed | 0 | 35 test passes |
| `fixed-feed-search` | fixed feed search | Passed | 0 | 17 individual pass messages |
| `fixed-tests` | fixed tests | Passed | 0 | 131 passed, 0 failed |
| `fixed-ui-download` | Rendered download (corrected) | Passed | 0 | 8 individual pass messages |
| `fixed-ui-edit` | Rendered edit (corrected) | Passed | 0 | 7 individual pass messages |
| `fixed-ui-home` | Rendered home (corrected) | Passed | 0 | 2 individual pass messages |
| `fixed-ui-publish` | Rendered publish (corrected) | Passed | 0 | 9 individual pass messages |
| `fixed-ui-recovery-observed` | Rendered recovery-observed (corrected) | Passed | 0 | Real upstream receipt, two controlled unavailable lookups and recovery of the identical operation in both viewports |
| `fixed-ui-recovery` | Rendered recovery (corrected) | Failed | 1 | 8 individual pass messages Phase 11 browser step capture publication-unconfirmed Error phase11_ui.cjs:24 |
| `fixed-ui-search` | Rendered search (corrected) | Passed | 0 | 2 individual pass messages |
| `fixed-validator` | fixed validator | Passed | 0 | 5 test passes |
| `ui-admin` | Rendered admin | Passed | 0 | 2 individual pass messages |
| `ui-detail` | Rendered detail | Passed | 0 | 4 individual pass messages |
| `ui-download` | Rendered download | Failed | 1 | 2 individual pass messages Phase 11 browser step capture download-progress Error phase11_ui.cjs:24 |
| `ui-edit` | Rendered edit | Failed | 1 | 6 individual pass messages Phase 11 browser step open Publish resource Error phase11_ui.cjs:24 |
| `ui-form` | Rendered form | Passed | 0 | 8 individual pass messages |
| `ui-home` | Rendered home | Failed | 1 | 1 individual pass messages Phase 11 browser step capture home-open-resource Error phase11_ui.cjs:24 |
| `ui-large` | Rendered large | Passed | 0 | 5 individual pass messages |
| `ui-library` | Rendered library | Passed | 0 | 8 individual pass messages |
| `ui-publish` | Rendered publish | Failed | 1 | 2 individual pass messages Phase 11 browser step open Select department Error phase11_ui.cjs:24 |
| `ui-recovery` | Rendered recovery | Failed | 1 | 2 individual pass messages Phase 11 browser step open Select department Error phase11_ui.cjs:24 |
| `ui-refit` | Rendered refit | Passed | 0 | 4 individual pass messages |
| `ui-report` | Rendered report | Passed | 0 | 6 individual pass messages |
| `ui-restricted` | Rendered restricted | Passed | 0 | 2 individual pass messages |
| `ui-saved-complete` | Rendered saved complete | Passed | 0 | 2 individual pass messages |
| `ui-saved` | Interrupted saved-resource capture, both image files exist | Blocked | — | 2 individual pass messages |
| `ui-search` | Rendered search | Failed | 1 | Phase 11 browser step open Search campus Error phase11_ui.cjs:24 |

### Reproduction commands

`STACK=campconnect-p03-3bc388814164176a`; `LOCAL=.phase03/$STACK`. Raw private workspace credentials are excluded from these records.

```sh
python3 tools/phase03.py health $STACK
python3 tools/phase03.py profiles $STACK
python3 tools/phase03.py cms $STACK
python3 tools/phase03.py academic-formats $STACK
python3 tools/phase03.py community $STACK
python3 tools/phase03.py acceptance $STACK
python3 tools/phase03.py drafts $STACK
python3 tools/phase03.py community-recovery $STACK
python3 tools/phase03.py feed-search $STACK
python3 tools/phase03.py academic-r2 $STACK
python3 tools/phase03.py stop $STACK
flutter analyze --no-pub
flutter test --no-pub --concurrency=2 --reporter expanded
npm --prefix supabase test
node --test supabase/integration/architecture-gates.mjs
flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=build/phase11-web --dart-define-from-file=$LOCAL/test.json
flutter build linux --debug --no-pub --dart-define-from-file=$LOCAL/test.json
flutter build apk --debug --no-pub --dart-define-from-file=$LOCAL/test-android.json
python3 tools/phase03.py start $STACK
CAMPUS_PHASE11_STACK=$STACK flutter test --no-pub tools/phase11_delivery_test.dart
python3 tools/phase03.py stop $STACK
python3 tools/phase03.py stop $STACK
python3 tools/phase03.py academic-size $STACK
node --test supabase/tests/academic_validation.test.mjs
python3 tools/phase03.py academic-access-final $STACK
flutter build apk --debug --no-pub --dart-define-from-file=$LOCAL/test-android.json
python3 tools/phase03.py cms-legacy-profile $STACK
flutter build linux --debug --no-pub --dart-define-from-file=$LOCAL/test.json
python3 tools/phase03.py health $STACK
python3 tools/phase03.py profiles $STACK
python3 tools/phase03.py start $STACK
python3 tools/phase03.py start $STACK
python3 tools/phase03.py stop $STACK
node tools/phase05_browser.mjs
flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=build/phase11-web --dart-define-from-file=$LOCAL/test.json
flutter analyze --no-pub
npm --prefix supabase test
python3 tools/phase03.py feed-search $STACK
flutter test --no-pub --concurrency=2 --reporter expanded
node tools/phase07_ui.cjs $STACK p11-download
node tools/phase07_ui.cjs $STACK p11-edit
node tools/phase07_ui.cjs $STACK p11-home
node tools/phase07_ui.cjs $STACK p11-publish
node tools/phase07_ui.cjs $STACK p11-recovery
node tools/phase07_ui.cjs $STACK p11-recovery
node tools/phase07_ui.cjs $STACK p11-search
node supabase/tests/academic_validation.test.mjs
node tools/phase07_ui.cjs $STACK p11-admin
node tools/phase07_ui.cjs $STACK p11-detail
node tools/phase07_ui.cjs $STACK p11-download
node tools/phase07_ui.cjs $STACK p11-edit
node tools/phase07_ui.cjs $STACK p11-form
node tools/phase07_ui.cjs $STACK p11-home
node tools/phase07_ui.cjs $STACK p11-large
node tools/phase07_ui.cjs $STACK p11-library
node tools/phase07_ui.cjs $STACK p11-publish
node tools/phase07_ui.cjs $STACK p11-recovery
node tools/phase07_ui.cjs $STACK p11-refit
node tools/phase07_ui.cjs $STACK p11-report
node tools/phase07_ui.cjs $STACK p11-restricted
node tools/phase07_ui.cjs $STACK p11-saved-complete
node tools/phase07_ui.cjs $STACK p11-saved
node tools/phase07_ui.cjs $STACK p11-search
```

### Screenshot inventory

The original 16 images are preserved at the top level. New browser runs have separate directories. Real Flutter Web production entry, debug compilation, synthetic loopback accounts.

| Screenshot | Viewport in pixels |
|---|---|
| [admin-resource-review-desktop.png](screenshots/11b-admin-1FSkM5/admin-resource-review-desktop.png) | 1440 × 960 |
| [admin-resource-review-mobile.png](screenshots/11b-admin-1FSkM5/admin-resource-review-mobile.png) | 390 × 844 |
| [pdf-preview-desktop.png](screenshots/11b-detail-FkzB9A/pdf-preview-desktop.png) | 1440 × 960 |
| [pdf-preview-mobile.png](screenshots/11b-detail-FkzB9A/pdf-preview-mobile.png) | 390 × 844 |
| [resource-details-desktop.png](screenshots/11b-detail-FkzB9A/resource-details-desktop.png) | 1440 × 960 |
| [resource-details-mobile.png](screenshots/11b-detail-FkzB9A/resource-details-mobile.png) | 390 × 844 |
| [pdf-preview-desktop.png](screenshots/11b-detail-m7NxtL/pdf-preview-desktop.png) | 1440 × 960 |
| [pdf-preview-mobile.png](screenshots/11b-detail-m7NxtL/pdf-preview-mobile.png) | 390 × 844 |
| [resource-details-desktop.png](screenshots/11b-detail-m7NxtL/resource-details-desktop.png) | 1440 × 960 |
| [resource-details-mobile.png](screenshots/11b-detail-m7NxtL/resource-details-mobile.png) | 390 × 844 |
| [resource-details-desktop.png](screenshots/11b-download-PR1DTH/resource-details-desktop.png) | 1440 × 960 |
| [resource-details-mobile.png](screenshots/11b-download-PR1DTH/resource-details-mobile.png) | 390 × 844 |
| [download-progress-desktop.png](screenshots/11b-download-h1gRIu/download-progress-desktop.png) | 1440 × 960 |
| [download-progress-mobile.png](screenshots/11b-download-h1gRIu/download-progress-mobile.png) | 390 × 844 |
| [managed-download-desktop.png](screenshots/11b-download-h1gRIu/managed-download-desktop.png) | 1440 × 960 |
| [managed-download-mobile.png](screenshots/11b-download-h1gRIu/managed-download-mobile.png) | 390 × 844 |
| [missing-local-file-desktop.png](screenshots/11b-download-h1gRIu/missing-local-file-desktop.png) | 1440 × 960 |
| [missing-local-file-mobile.png](screenshots/11b-download-h1gRIu/missing-local-file-mobile.png) | 390 × 844 |
| [resource-details-desktop.png](screenshots/11b-download-h1gRIu/resource-details-desktop.png) | 1440 × 960 |
| [resource-details-mobile.png](screenshots/11b-download-h1gRIu/resource-details-mobile.png) | 390 × 844 |
| [author-edit-desktop.png](screenshots/11b-edit-2fxmXB/author-edit-desktop.png) | 1440 × 960 |
| [author-edit-mobile.png](screenshots/11b-edit-2fxmXB/author-edit-mobile.png) | 390 × 844 |
| [Incomplete attempt (diagnostic only)](screenshots/11b-edit-2fxmXB/incomplete-viewport.png) | 1440 × 960 |
| [resource-details-desktop.png](screenshots/11b-edit-2fxmXB/resource-details-desktop.png) | 1440 × 960 |
| [resource-details-mobile.png](screenshots/11b-edit-2fxmXB/resource-details-mobile.png) | 390 × 844 |
| [selected-replacement-desktop.png](screenshots/11b-edit-2fxmXB/selected-replacement-desktop.png) | 1440 × 960 |
| [selected-replacement-mobile.png](screenshots/11b-edit-2fxmXB/selected-replacement-mobile.png) | 390 × 844 |
| [author-edit-desktop.png](screenshots/11b-edit-7astt3/author-edit-desktop.png) | 1440 × 960 |
| [author-edit-mobile.png](screenshots/11b-edit-7astt3/author-edit-mobile.png) | 390 × 844 |
| [replacement-confirmed-desktop.png](screenshots/11b-edit-7astt3/replacement-confirmed-desktop.png) | 1440 × 960 |
| [resource-details-desktop.png](screenshots/11b-edit-7astt3/resource-details-desktop.png) | 1440 × 960 |
| [resource-details-mobile.png](screenshots/11b-edit-7astt3/resource-details-mobile.png) | 390 × 844 |
| [selected-replacement-desktop.png](screenshots/11b-edit-7astt3/selected-replacement-desktop.png) | 1440 × 960 |
| [selected-replacement-mobile.png](screenshots/11b-edit-7astt3/selected-replacement-mobile.png) | 390 × 844 |
| [oversize-file-desktop.png](screenshots/11b-form-pfQswz/oversize-file-desktop.png) | 1440 × 960 |
| [oversize-file-mobile.png](screenshots/11b-form-pfQswz/oversize-file-mobile.png) | 390 × 844 |
| [selected-file-desktop.png](screenshots/11b-form-pfQswz/selected-file-desktop.png) | 1440 × 960 |
| [selected-file-mobile.png](screenshots/11b-form-pfQswz/selected-file-mobile.png) | 390 × 844 |
| [unsupported-file-desktop.png](screenshots/11b-form-pfQswz/unsupported-file-desktop.png) | 1440 × 960 |
| [unsupported-file-mobile.png](screenshots/11b-form-pfQswz/unsupported-file-mobile.png) | 390 × 844 |
| [upload-form-desktop.png](screenshots/11b-form-pfQswz/upload-form-desktop.png) | 1440 × 960 |
| [upload-form-mobile.png](screenshots/11b-form-pfQswz/upload-form-mobile.png) | 390 × 844 |
| [home-resource-entry-desktop.png](screenshots/11b-home-5HDbAx/home-resource-entry-desktop.png) | 1440 × 960 |
| [Incomplete attempt (diagnostic only)](screenshots/11b-home-5HDbAx/incomplete-viewport.png) | 1440 × 960 |
| [home-open-resource-desktop.png](screenshots/11b-home-Z86mv3/home-open-resource-desktop.png) | 1440 × 960 |
| [home-resource-entry-desktop.png](screenshots/11b-home-Z86mv3/home-resource-entry-desktop.png) | 1440 × 960 |
| [large-text-library-mobile.png](screenshots/11b-large-FV6n0u/large-text-library-mobile.png) | 390 × 844 |
| [large-text-library-tablet.png](screenshots/11b-large-FV6n0u/large-text-library-tablet.png) | 768 × 1024 |
| [resource-library-compact.png](screenshots/11b-large-FV6n0u/resource-library-compact.png) | 360 × 800 |
| [resource-library-desktop.png](screenshots/11b-large-FV6n0u/resource-library-desktop.png) | 1440 × 960 |
| [resource-library-tablet.png](screenshots/11b-large-FV6n0u/resource-library-tablet.png) | 768 × 1024 |
| [academic-filters-desktop.png](screenshots/11b-library-fwMHup/academic-filters-desktop.png) | 1440 × 960 |
| [academic-filters-mobile.png](screenshots/11b-library-fwMHup/academic-filters-mobile.png) | 390 × 844 |
| [library-search-desktop.png](screenshots/11b-library-fwMHup/library-search-desktop.png) | 1440 × 960 |
| [library-search-mobile.png](screenshots/11b-library-fwMHup/library-search-mobile.png) | 390 × 844 |
| [resource-library-compact.png](screenshots/11b-library-fwMHup/resource-library-compact.png) | 360 × 800 |
| [resource-library-desktop.png](screenshots/11b-library-fwMHup/resource-library-desktop.png) | 1440 × 960 |
| [resource-library-mobile.png](screenshots/11b-library-fwMHup/resource-library-mobile.png) | 390 × 844 |
| [resource-library-tablet.png](screenshots/11b-library-fwMHup/resource-library-tablet.png) | 768 × 1024 |
| [upload-form-desktop.png](screenshots/11b-publish-GskUNk/upload-form-desktop.png) | 1440 × 960 |
| [upload-form-mobile.png](screenshots/11b-publish-GskUNk/upload-form-mobile.png) | 390 × 844 |
| [completed-form-desktop.png](screenshots/11b-publish-WFwoxE/completed-form-desktop.png) | 1440 × 960 |
| [completed-form-mobile.png](screenshots/11b-publish-WFwoxE/completed-form-mobile.png) | 390 × 844 |
| [publication-confirmed-desktop.png](screenshots/11b-publish-WFwoxE/publication-confirmed-desktop.png) | 1440 × 960 |
| [review-publication-desktop.png](screenshots/11b-publish-WFwoxE/review-publication-desktop.png) | 1440 × 960 |
| [review-publication-mobile.png](screenshots/11b-publish-WFwoxE/review-publication-mobile.png) | 390 × 844 |
| [upload-form-desktop.png](screenshots/11b-publish-WFwoxE/upload-form-desktop.png) | 1440 × 960 |
| [upload-form-mobile.png](screenshots/11b-publish-WFwoxE/upload-form-mobile.png) | 390 × 844 |
| [upload-progress-desktop.png](screenshots/11b-publish-WFwoxE/upload-progress-desktop.png) | 1440 × 960 |
| [upload-progress-mobile.png](screenshots/11b-publish-WFwoxE/upload-progress-mobile.png) | 390 × 844 |
| [Incomplete attempt (diagnostic only)](screenshots/11b-recovery-kfEy7W/incomplete-viewport.png) | 1440 × 960 |
| [upload-form-desktop.png](screenshots/11b-recovery-kfEy7W/upload-form-desktop.png) | 1440 × 960 |
| [upload-form-mobile.png](screenshots/11b-recovery-kfEy7W/upload-form-mobile.png) | 390 × 844 |
| [completed-form-desktop.png](screenshots/11b-recovery-mCpghG/completed-form-desktop.png) | 1440 × 960 |
| [completed-form-mobile.png](screenshots/11b-recovery-mCpghG/completed-form-mobile.png) | 390 × 844 |
| [Incomplete attempt (diagnostic only)](screenshots/11b-recovery-mCpghG/incomplete-viewport.png) | 1440 × 960 |
| [review-publication-desktop.png](screenshots/11b-recovery-mCpghG/review-publication-desktop.png) | 1440 × 960 |
| [review-publication-mobile.png](screenshots/11b-recovery-mCpghG/review-publication-mobile.png) | 390 × 844 |
| [upload-form-desktop.png](screenshots/11b-recovery-mCpghG/upload-form-desktop.png) | 1440 × 960 |
| [upload-form-mobile.png](screenshots/11b-recovery-mCpghG/upload-form-mobile.png) | 390 × 844 |
| [upload-progress-desktop.png](screenshots/11b-recovery-mCpghG/upload-progress-desktop.png) | 1440 × 960 |
| [upload-progress-mobile.png](screenshots/11b-recovery-mCpghG/upload-progress-mobile.png) | 390 × 844 |
| [completed-form-desktop.png](screenshots/11b-recovery-wFFVWf/completed-form-desktop.png) | 1440 × 960 |
| [completed-form-mobile.png](screenshots/11b-recovery-wFFVWf/completed-form-mobile.png) | 390 × 844 |
| [publication-unconfirmed-desktop.png](screenshots/11b-recovery-wFFVWf/publication-unconfirmed-desktop.png) | 1440 × 960 |
| [publication-unconfirmed-mobile.png](screenshots/11b-recovery-wFFVWf/publication-unconfirmed-mobile.png) | 390 × 844 |
| [recovered-publication-desktop.png](screenshots/11b-recovery-wFFVWf/recovered-publication-desktop.png) | 1440 × 960 |
| [recovered-publication-mobile.png](screenshots/11b-recovery-wFFVWf/recovered-publication-mobile.png) | 390 × 844 |
| [review-publication-desktop.png](screenshots/11b-recovery-wFFVWf/review-publication-desktop.png) | 1440 × 960 |
| [review-publication-mobile.png](screenshots/11b-recovery-wFFVWf/review-publication-mobile.png) | 390 × 844 |
| [upload-form-desktop.png](screenshots/11b-recovery-wFFVWf/upload-form-desktop.png) | 1440 × 960 |
| [upload-form-mobile.png](screenshots/11b-recovery-wFFVWf/upload-form-mobile.png) | 390 × 844 |
| [upload-progress-desktop.png](screenshots/11b-recovery-wFFVWf/upload-progress-desktop.png) | 1440 × 960 |
| [upload-progress-mobile.png](screenshots/11b-recovery-wFFVWf/upload-progress-mobile.png) | 390 × 844 |
| [report-confirmation-desktop.png](screenshots/11b-report-2WNnHn/report-confirmation-desktop.png) | 1440 × 960 |
| [report-form-desktop.png](screenshots/11b-report-2WNnHn/report-form-desktop.png) | 1440 × 960 |
| [report-form-mobile.png](screenshots/11b-report-2WNnHn/report-form-mobile.png) | 390 × 844 |
| [resource-details-desktop.png](screenshots/11b-report-2WNnHn/resource-details-desktop.png) | 1440 × 960 |
| [resource-details-mobile.png](screenshots/11b-report-2WNnHn/resource-details-mobile.png) | 390 × 844 |
| [restricted-resource-desktop.png](screenshots/11b-restricted-CnmX4q/restricted-resource-desktop.png) | 1440 × 960 |
| [restricted-resource-mobile.png](screenshots/11b-restricted-CnmX4q/restricted-resource-mobile.png) | 390 × 844 |
| [saved-resources-desktop.png](screenshots/11b-saved-HkuiiZ/saved-resources-desktop.png) | 1440 × 960 |
| [saved-resources-mobile.png](screenshots/11b-saved-HkuiiZ/saved-resources-mobile.png) | 390 × 844 |
| [saved-resources-desktop.png](screenshots/11b-saved-KSEU7V/saved-resources-desktop.png) | 1440 × 960 |
| [saved-resources-mobile.png](screenshots/11b-saved-KSEU7V/saved-resources-mobile.png) | 390 × 844 |
| [campus-resource-search-desktop.png](screenshots/11b-search-IV4L4K/campus-resource-search-desktop.png) | 1440 × 960 |
| [campus-resource-search-mobile.png](screenshots/11b-search-IV4L4K/campus-resource-search-mobile.png) | 390 × 844 |
| [Incomplete attempt (diagnostic only)](screenshots/11b-search-nvcjOw/incomplete-viewport.png) | 1440 × 960 |
| [academic-filters-desktop.png](screenshots/academic-filters-desktop.png) | 1440 × 960 |
| [academic-filters-mobile.png](screenshots/academic-filters-mobile.png) | 390 × 844 |
| [library-search-desktop.png](screenshots/library-search-desktop.png) | 1440 × 960 |
| [library-search-mobile.png](screenshots/library-search-mobile.png) | 390 × 844 |
| [oversize-file-desktop.png](screenshots/oversize-file-desktop.png) | 1440 × 960 |
| [oversize-file-mobile.png](screenshots/oversize-file-mobile.png) | 390 × 844 |
| [resource-library-compact.png](screenshots/resource-library-compact.png) | 360 × 800 |
| [resource-library-desktop.png](screenshots/resource-library-desktop.png) | 1440 × 960 |
| [resource-library-mobile.png](screenshots/resource-library-mobile.png) | 390 × 844 |
| [resource-library-tablet.png](screenshots/resource-library-tablet.png) | 768 × 1024 |
| [selected-file-desktop.png](screenshots/selected-file-desktop.png) | 1440 × 960 |
| [selected-file-mobile.png](screenshots/selected-file-mobile.png) | 390 × 844 |
| [unsupported-file-desktop.png](screenshots/unsupported-file-desktop.png) | 1440 × 960 |
| [unsupported-file-mobile.png](screenshots/unsupported-file-mobile.png) | 390 × 844 |
| [upload-form-desktop.png](screenshots/upload-form-desktop.png) | 1440 × 960 |
| [upload-form-mobile.png](screenshots/upload-form-mobile.png) | 390 × 844 |


## Phase 11C terminal receipts

All service commands below used `python3 tools/phase03.py ACTION campconnect-p03-3bc388814164176a`. The historical 11B profile and community full-suite exits remain failed. The focused 11C exits qualify their remaining scenarios. The complete CMS suite has a new passing terminal receipt.

| Action | Exit | Observed boundary |
|---|---:|---|
| health | 0 | Eight preflight checks. [Host and service observations](Receipts/Preflight.md) |
| cms | 0 | Four live groups including the final legacy login and personalProfile. [Receipt](Receipts/cms-2026-12-14T060416_0000.json) |
| profiles-graduation | 0 | Dual OTPs and preserved claim, fresh Alumni profile, old private-profile and protected Home requests both 401. [Receipt](Receipts/profiles-graduation-2026-12-14T060522_0000.json) |
| community-author, first | 1 | Joined peer comment controls passed. Post-edit request omitted title, gateway returned 400 at 06:06:18 UTC. [Receipt](Receipts/community-author-2026-12-14T060602_0000.json) |
| community-author, corrected request | 0 | Four exact non-owner 403s, owner edits/deletions, confirmed replay, three removed-photo 400s and byte comparison for the still-readable control. [Receipt](Receipts/community-author-2026-12-14T060738_0000.json) |
| academic-replacement-final, first invocation | 2 | Runner argument validation stopped before service execution. The new action was registered in dispatch but omitted from the parser choices. Both now share one mapping. [Receipt](Receipts/academic-replacement-final-2026-12-14T060826_0000.json) |
| academic-replacement-final | 0 | Empty peer intent denied, two real replacement payloads produced one winner and one rejected revision. Late replay preserved bytes and receipt. [Receipt](Receipts/academic-replacement-final-2026-12-14T060845_0000.json) |
| academic-delivery-contract | 1 | Published raw read, wrong-class parent and expired stage controls passed. Authorized 16-byte request returned HTTP 200 with the entire 8,192-byte file. The 206 assertion failed. [Receipt](Receipts/academic-delivery-contract-2026-12-14T060955_0000.json) |
| stop | 0 | Stopped the named stack. [Receipt](Receipts/stop-2026-12-14T061029_0000.json) |
| Independent shutdown verification | 1 then 0 | The initial port verifier mistook an automatic port placeholder for a number. The corrected check verified refusal on the two published ports, released owner lock and zero matching verification jobs. [Receipt](Receipts/shutdown-check.json) |

Source verification and artifact checks used `node --check` on the three edited integration scripts, the runner command registry, `sha256sum -c --quiet Documentation/Phase11/Source.sha256`, and the screenshot checksum list. The [archived 360-entry Phase 11C manifest](RangeReceipts/Phase11C_Source.sha256) SHA-256 is `ccef6d24b22ad85e7d23aee2476e24fcc582fcb816c392d794d9fcd24dbfe44c`. Its four differences from 11B are the three service test scripts and their Python dispatcher. Production inputs and existing Flutter, SQL and embedded test inputs remained unchanged. [Owner review](OwnerReview/INDEX.md)
