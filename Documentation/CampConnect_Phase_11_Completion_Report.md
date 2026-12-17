# CampConnect Phase 11 engineering report

## 1. Executive summary

The academic library uses a private file broker, catalog-backed creation and durable publication receipts. Graduation, structured CMS and community author deletion passed targeted local acceptance. Phase 11D added authenticated GET delivery to the production PDF preview and exercised revocation, version replacement and exact response bytes. Global R2 and production release remain open. Engineering recommends local academic-file acceptance. The project owner decides the gate before any subsequent phase. The final run passed 131 Flutter tests, 38 backend tests and Android, Linux and Web debug builds. [Final acceptance report](Phase11/Final_Acceptance.md) · [Phase 11D evidence](Phase11/Range_Verification.md)

## 2. Starting repository and baseline

Branch `main`, HEAD `c01d3bb72054c6c0f8ec11ec0e975ed85b8020b6`, empty index. The original start had 67 tracked changes and 81 untracked status entries. Resumption had 80 tracked changes and 97 untracked entries. These counts include earlier user work. SRS v1.3 SHA-256 is `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. The named synthetic stack is `campconnect-p03-3bc388814164176a`, with API on loopback port 54901 and database on 54902. No prior verification wrapper was still running at resumption. During the later owner-requested continuation the existing workspace had advanced to clean commit `0d6581bf202c48b133408c46c778139a3187617f`. The source manifest, rather than either historical commit alone, identifies the release checks.

## 3. Original R2 reproduction

Phase 00 found academic resources accepted Google Drive URLs and only the post-photo bucket was defined. The Phase 02 independent acceptance specification covers A09, A10, A11 and A28. The older executable architecture gate covered different risks. The pre-change source and obsolete URL-based tests provide before evidence. No terminal receipt for an original standalone R2 executable was located. Treat the expanded executable checks as an implementation of the specified cases.

## 4. Root-cause analysis

The old `verified-academic-files` runner stopped on its first `resolveDraft` after validated staging and before calling `submitDraft`. At 13:56:19 UTC the most recent operation was `3a343a93-5ce4-46d3-bf1c-151f2e41b329`. The storage object and validated stage existed. The resource, attachment and receipt were absent. At 13:56:54 UTC request `907afad6-3375-4728-a6ee-e1b52bb192bc` failed at live Auth before command parsing. The old client omitted request IDs, preventing a conclusive match. Its exact frozen payload was unavailable. The stage was left intact. There was no submission transaction to classify as rolled back in that run.

A separate request `8eed9452-0cde-4c6a-84c6-dfee3a40aa52` at 13:54:23 UTC reached dispatch and reported a PostgreSQL connection timeout during bookmarking. Its preceding PDF publication `828cfaea-eaef-4b31-8e78-6376b9c0ddb8` had object, association, resource and receipt. Native runtime logs also recorded worker CPU-limit cancellations. Their timing cannot explain every historical HTTP error. Gateway, Storage and the receipt SQL have no confirmed common failure. Later gateway evidence distinguishes a 504 during the CMS Admin password login from the subsequent legacy-account profile check returning 503 after a successful login. The previously failing profile case reached resubmitAlumni with missing evidence. That scenario passed in 11B; a separate old-session profile lookup returned 503. No evidence warrants changing the CMS format or bypassing Auth. The correction classifies transient Auth and identified database transport failures, preserves opaque request IDs, and bounds resource receipt retries.

## 5. Relational resource schema

Migration 006 adds private resource and immutable file-version records, catalog references, revision and current-version ownership constraints, indexes, reconciliation evidence and storage policies. Migration 007 adds academic discovery indexes. Safe metadata remains available through the existing projection.

## 6. Structured form implementation

Phase 11B uses four form sections, side-by-side academic selectors where space permits, a labelled document picker, inline error feedback, consent and separate draft deletion. The library uses bounded content, compact collection tabs, active-filter counts and file-type cards with human-readable sizes. The compact rail puts the original crest on a contrasting surface. The Flutter editor collects title, description, resource category, department, program, semester, course offering, optional academic session, sharing confirmation and one document. Selections use the approved catalog. The trusted publication transaction checks dependencies and current availability.

## 7. File policy and validation

PDF, DOCX, PPTX and XLSX are allowed. The decimal ceiling is 10,000,000 actual bytes. The worker checks the descriptor, byte count, digest and parsed structure. Office validation bounds decompression, verifies parts, relationships, CRC and content type. The PDF profile conservatively limits accepted structures. Structural validation does not provide a malware verdict. Scanning policy, support for more PDF structures and operational resource budgets remain release decisions.

## 8. Private Storage authorization

The academic bucket is private. A member can create bytes only against the authorized upload intent. Persistent objects remain at immutable keys. Publication promotes the database association. Reads run through live status, resource state and current-version checks. The projection carries no transferable URL.

## 9. Publication and trusted receipts

SQLite retains the operation ID and frozen envelope. The backend commits the resource, attachment association and receipt together. Following an uncertain send the resource editor asks for the receipt and displays publication-unconfirmed feedback. A transient lookup gets one additional attempt after 650 ms. Permanent authorization and validation errors bypass that retry. Specific recovery outcomes are in the ledger.

## 10. Resource preview and download

The viewer receives authorized bytes, verifies digest and length and exposes a PDF preview where supported. Web uses the bundled PDF.js viewer. Office documents use protected downloads. Managed open revalidates current entitlement. An exported copy is under the user's control.

## 11. Bookmark and managed download behavior

A bookmark stores the resource ID. Managed file metadata and actual bytes are account scoped. Local inventory distinguishes a missing copy from an available copy. Sign-out and account generation changes fence in-flight operations.

## 12. Platform-specific file handling

Android uses app-private storage and the system document destination picker. Linux uses the private app store and a desktop save dialog. Web uses the browser cache and SQLite-backed inventory. Compile, viewport and device evidence are reported separately.

## 13. Historical bearer-link reconciliation

The migration holds unqualified historical files for review, retains original private evidence, and strips bearer addresses from the public resource projection. External copies and old provider grants require a separate hosted review.

## 14. Reporting and moderation

Reporting preserves ordinary access. Authorized Admin review can record reasons, restrict, dismiss, remove or restore eligible versions. The uploader receives safe decision feedback. The reporter is retained within the protected report.

## 15. Home and search integration

The corrected discovery regression passed all 17 groups. The previous fixture attempted to replay an epoch-16 receipt at epoch 20. Its original project still existed. Discovery now uses a separate deterministic synthetic fixture per owner and epoch. Resource cards and campus search consume authorized metadata. The library supports academic filtering, bounded pages and a cursor. Opening a result and downloading the file separately recheck access.

## 16. Original R2 before-and-after results

The former link-based path lacked controlled byte validation and revocation. The private broker and migration address that design. The independent case results and outstanding evidence determine R2 disposition.

## 17. Expanded security acceptance

See the [independent R2 matrix](Phase11/R2_Acceptance.md) and [case and command ledger](Phase11/Verification.md). A service timeout or HTTP 5xx is a failed availability check and provides no authorization evidence.

## 18. Actual Flutter and backend results

The corrected full Flutter suite passed all 131 tests and static analysis finished cleanly. The initial 130-pass/one-failure run exposed a reversed kind and draft ID in the new restart test. The original embedded suite passed 35 tests. Phase 11D subsequently passed **38 backend tests**, both independent architecture gates passed and the browser SQLite suite passed all 11 groups. The earlier 127-test Flutter run is retained as historical evidence.

## 19. Migration and historical reconciliation

The clean reconstruction applied 23 migrations. The historical rehearsal verified rollback of five original academic records and preserved metadata on committed reconciliation. Both dedicated rehearsal stacks shut down successfully. No hosted migration was performed.

## 20. Platform builds and runtime evidence

Earlier debug Android, Linux and Web builds exited zero. Chromium was run against the real Flutter entry with a synthetic account. Native device runtime, physical storage export and deployment-runtime behavior require separate evidence.

## 21. Screenshot inventory

The owner-review archive contains 57 verified, refined Phase 11B images. Each image maps to a successful run, viewport and original capture path. [Owner-review archive](Phase11/CampConnect_Phase11B_OwnerReview.zip) · [Screenshot index](Phase11/OwnerReview/INDEX.md)

The [screenshot inventory](Phase11/Verification.md#screenshot-inventory) retains the original 16 images and the separate 11B capture directories. New Chromium captures include the bounded library, filter columns, compact and enlarged text, inline upload errors, verified document details, protected PDF preview, saved resources, restriction, report submission and authorized Admin review. Incomplete captures are labelled in the ledger. The refitted mobile viewer displays the entire PDF page at its default zoom.

## 22. Changed files and executed commands

The verification ledger records commands and source identity. Main changes are the two forward migrations, academic function modules and dispatch, the Flutter resource editor, library, previews, managed download repository, account-scoped SQLite, and guarded test tools. Earlier dirty-tree files remain part of the baseline. The later continuation refined the Flutter resource form, selector layout, card presentation and crest, added accessible transfer status, corrected the PDF viewport handling, and updated the Phase 08A/10/11 guarded harnesses, validator tests, local persistence test and browser evidence tools. No new migration was required for 11B.

## 23. Updated requirement and risk disposition

FR-039–048 and FR-114, BR-009–011 and BR-015 depend on the trusted file path. A09/A10/A11/A28 and the Phase 02 file contract govern independent acceptance. The academic whole-file controls have local receipts. In 11C an authorized 16-byte preview request returned all 8,192 bytes. Phase 11D supplies an authenticated GET with an exact 16-byte partial result and per-request revocation. R2 remains open for the remaining file classes and deployment qualification.

## 24. Remaining blockers

Keep hosted academic and community access review, historical bearer grants and incident review, malware scanning and retention policy, deployment Realtime qualification and historical publication reliability open. Institutional catalog approval, CMS ownership, OTP limits, Admin inactivity, Brevo delivery, identity-document retention, deletion policy, physical-device qualification, accessibility, operational backup/restore and release approval remain independent gates.

## 25. Recommended Phase 12 scope

At the Phase 11 handoff, the recommendation was to await owner review before assigning mentorship work. The later Phase 12 decision approved local academic-file acceptance and authorized mentorship. [Owner decision](DECISIONS.md#phase-12-owner-authorization)

The project owner accepted the Phase 11D academic subset of A09, A10, A11 and A28 for local use. [Range verification](Phase11/Range_Verification.md)
