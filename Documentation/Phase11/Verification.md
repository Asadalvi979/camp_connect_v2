# Phase 11 verification ledger

Local synthetic data only. All times in the ledger are UTC. A zero exit is required for a suite pass. An individual assertion printed before a failed exit is credited only to that assertion. Logs with no terminal receipt are interrupted.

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

The previous CMS failure was HTTP **504** at the synthetic Admin password login, `phase08a.mjs:51`, after the academic correction request. That call goes directly to local Auth through the gateway. The successful conflict, case-normalization and cross-role controls preceded it. The 11B run reached the final legacy-account verification, then returned HTTP 503 on line 55. Nested login and profile calls on that line have different boundaries; the retained response does not independently distinguish both.

The historical profile runner reported a private-fixture negative expectation returning 503. The earlier harness preserved the stage but omitted its call site and request ID. Edge request `e60fb03a-7017-4eb8-811e-4e7a00c29cc2` reached the Auth boundary before command parsing at 14:20:13 UTC. In 11B the entire same private fixture, access, replacement and resubmission sequence passed. A later check of the old student session after graduation returned 503 at line 248 instead of the required 401/403. Profile verification remains failed.

Preflight passed PostgreSQL 17.12, Auth, REST, Storage, Mailpit, Studio, Edge method handling and Realtime connection checks. A separate Auth deadline was recorded at 14:21:30 UTC. During the sequential 11B run, memory pressure was visible with 4 GiB swap occupied and about 417 MiB available at one sample. Earlier samples showed the local Edge process near 2 GiB RSS. These establish constrained host conditions. They do not identify the cause of each request or prove pool saturation, a restart, or a resource authorization defect. The earlier bookmarking connection timeout and separate worker CPU-limit cancellations retain their original classifications.

Full academic formats passed on 11B, including both actual boundary PDFs, rejection of the oversized intent, failed-validation cleanup, owner-bound staged association, and byte comparison of all four published formats. Historical failing exits remain above.

## Phase 11B command receipts

Commands without a terminal exit are listed independently. No conclusions about authorization are drawn from availability failures. The rebased working-tree inputs are recorded in [Source.sha256](Source.sha256). Use `sha256sum -c Documentation/Phase11/Source.sha256` from the repository root. Manifest SHA-256 is `e2f3163ab5c8c8e5ccf7e61e69a59b68afcf47bf46b572d238af5f7993a1d6be`. The manifest covers repository-tracked and nonignored untracked source, assets, tests, platform files, dependencies, backend and tools. Documentation and generated builds are excluded.

| Label | Check | Status | Exit | Result |
|---|---|---|---:|---|
| `health` | Guarded service health | Passed | 0 | 8 individual pass messages |
| `profiles` | Account / profile regression | Failed | 1 | 5 individual pass messages FAILED Graduation review, dual mailbox verification, preserved claim and revoked prior session AssertionError Unexpected HTTP 503 |
| `cms` | Structured CMS | Failed | 1 | 3 individual pass messages AssertionError [ERR_ASSERTION]: HTTP 503 |
| `academic-formats` | Four formats and exact size boundaries | Passed | 0 | 9 individual pass messages |
| `community` | Community regression | Failed | 1 | 10 individual pass messages FAILED authors edit and remove their own comment and post; removed photos lose access TimeoutError  phase09.mjs:70 |
| `acceptance` | Independent community row/file access | Passed | 0 | 15 individual pass messages |
| `drafts` | Trusted submission receipts | Blocked | — | 8 individual pass messages |
| `community-recovery` | Realtime recovery | Not Run | — |  |
| `feed-search` | Hybrid feed / campus search | Not Run | — |  |
| `academic-r2` | Additional academic R2 controls | Not Run | — |  |
| `build-stop` | Owned shutdown for build isolation | Not Run | — |  |
| `analysis` | Flutter analyzer | Not Run | — |  |
| `tests` | Flutter suite | Not Run | — |  |
| `embedded` | Embedded backend suite | Not Run | — |  |
| `architecture` | R1 / FR-111 and R3 embedded gates | Not Run | — |  |
| `web` | Web debug build | Not Run | — |  |
| `linux` | Linux debug build | Not Run | — |  |
| `android` | Android debug APK | Not Run | — |  |
| `render-start` | Owned restart for rendering | Not Run | — |  |
| `switch` | Live file retrieval during account switch | Not Run | — |  |
| `final-stop` | Final owned shutdown | Not Run | — |  |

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
```

### Screenshot inventory

The original 16 images are preserved at the top level. New browser runs have separate directories. Real Flutter Web production entry, debug compilation, synthetic loopback accounts.

| Screenshot | Viewport in pixels |
|---|---|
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
