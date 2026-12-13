# CampConnect Phase 09 · Communities and discussions

**Current owner disposition · December 13, 2026.** Qualified local acceptance authorizes Phase 10. The subsequent engineering sections preserve the observations and recommendation presented to the owner.

> Approve qualified local acceptance and proceed with Phase 10. Preserve unresolved publication HTTP 500 and deployment-runtime reliability as mandatory production release blockers. Additional feedback: None.


## 1. Executive summary

The repaired local application passes the original private-post and image authorization gate and publishes photo posts with a trusted receipt. Phase 09 remains open on Realtime delivery reliability described in section 23. Local results apply to the named disposable stack and synthetic accounts. [Verification ledger](Phase09/Verification.md)

## 2. Starting repository and test baseline

Resumed on main at c01d3bb72054c6c0f8ec11ec0e975ed85b8020b6. The index was empty, with 61 modified tracked paths and 57 untracked entries in the saved porcelain inventory. Changes from earlier phases are interleaved. The owner-designated baseline is SRS v1.3, SHA-256 8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862. Prior verification recorded 116 Flutter and 26 embedded backend tests. At resumption the previous build and test processes had ended and the existing disposable stack was stopped.

## 3. Original R1 reproduction

Phases 08 and 08.1 independently recorded six unexpected successes. An Alumni account, an outsider, and a formerly eligible member could each read the protected post and its photo. The owner accepted those existing runs as before-fix evidence. [Phase 08.1 report](CampConnect_Phase_08A_CMS_Completion_Report.md)

## 4. Root causes

The legacy post-read policy checked that the account and community were Active and the post Published. Its photo-read branch checked the attachment path and published parent. Neither read required reviewed membership or a current verified department assignment. The legacy upload membership check did not protect subsequent reads. Migration 010 introduces one current decision for the affected read paths.

The photo HTTP 400 was independent of R1. On the same database and valid PNG fixture the saved Edge build accepted the upload and initial receipt lookup, then rejected the concurrent publication during content decoding. The validator used Node's inflate information object and demanded an exact consumed-byte counter. Replacing that adapter-dependent decoder path with bounded decompression passed the unchanged receipt suite. A separate loopback probe of the installed Edge Runtime v1.81.0 established the exact incompatibility. For that valid PNG, inflateSync with info enabled returned a Buffer directly. There was no engine object or bytesWritten value for the old validator to inspect. The successful run retained digest, structure, ownership, actual-byte, authorization and frozen-payload checks. [Validator](../supabase/functions/campus/community_media.mjs)

## 5. Relational schema

Migration 010 owns community scope, canonical memberships and suggestions. Migration 011 indexes posts, ordered media, comments and reactions from the existing record writer in the same transaction. The December 13 follow-up retires department memberships on eligibility loss and exposes scoped counts for posts and comments. The original record remains the compatibility and receipt payload. Compound references bind discussion children to their community and post. Media positions are ordered and actor reactions are unique per target. [Authority](../supabase/migrations/202612120010_community_authority.sql) · [Discussions](../supabase/migrations/202612120011_community_discussions.sql)

## 6. RLS and shared authorization

Only eligible Active member accounts may participate. The department audience requires a currently available catalog department and a verified assignment. Private content additionally requires a Joined relationship with decision provenance. Directory metadata and discussion content have distinct permissions. REST obtains the subject from the JWT. Storage checks membership, Published parent, author and attached object. The trusted dispatcher fences commands by session and epoch. Direct client access to private authority tables is revoked. [Authorization implementation](../supabase/migrations/202612120010_community_authority.sql)

## 7. Membership and General Campus

Active Students and Alumni are enrolled in the system General Campus community. The owner's decision keeps that membership for as long as the account is Active. Open groups can be joined by eligible users. Private requests, reviewed admission, invitations, removal, leave and cancellation have distinct canonical states. Admin review records the revision and decision provenance. The Admin invitation form searches current eligible members; the trusted command rechecks eligibility when the invitation is accepted. A real invitee could publish after acceptance and lost access when the community was archived. The Admin selector returns at most 20 eligible candidates and rechecks the membership revision on submission. A returning department member needs a new private approval under the approved lifecycle.

## 8. Community creation and suggestions

Creation is a trusted Admin operation using a catalog category and explicit audience and privacy. Members submit structured suggestions and can view their own status. Admin reviews suggestions and membership requests. The Admin form also accepts an optional image and cover. New artwork is staged in a separate private bucket, validated during the Admin command and displayed with eligible discovery metadata. [Governance commands](../supabase/functions/campus/community_governance.mjs)

## 9. Posts and private media

The local Edge and Storage services accepted text only, image only, text with one image and an ordered album. The test compared retrieved bytes with both uploads in composer order. An author edit reordered existing images and reconciled the same receipt. Invalid content and foreign associations were denied, and another member could not read unpublished staging bytes. Missing upload recovery succeeded using the original operation identifier. F07 supports an optional community category in the composer, preview, local draft and frozen submission. PostgreSQL records the selected catalog ID. Editing can keep a retired category or explicitly clear it.

## 10. Carousel integration

The shared Flutter post card uses PostPhotoCarousel for ordered media, contained images, manual paging, position, keyboard controls, semantic labels and a larger viewer. Authenticated bytes are fetched on demand. A private URL-signing request was denied while an authorized authenticated download succeeded. [Carousel](../lib/design/post_photo_carousel.dart)

## 11. Comments, replies and reactions

Trusted commands enforce one reply level. A deeper reply was rejected on the real stack. Two concurrent helpful reactions by the same actor produced one canonical reaction. Own edit and removal were exercised against the real service. The UI groups replies under a visible parent, and visible targets receive counts from a permission-checked PostgreSQL computed field. [Discussion interface](../lib/features/community_discussion.dart)

## 12. Reporting and moderation

In the real-service test, submitting a report kept its target readable to an eligible peer. An Admin could read the report, while the peer could not retrieve the reporter's record. This evidence concerns community targets only.

## 13. Realtime authorization and revocation

Migration 012 sends an empty application object to eligible personal topics. The pinned Realtime service adds a random transport message ID. The wire test verified that ID against the database and rejected any additional application fields. Consumers must fetch again through the protected data path. A private-topic join acknowledgement and a forbidden join were exercised repeatedly. The same open socket lost access after removal, department transfer and suspension. Positive controls recovered after a new reviewed admission. Both final cold and warm runs passed eight checks. The suite includes a return to the original department. The previous approval stays revoked until a fresh private admission. A previous acknowledged connection missed a committed checkpoint. A later warm join also failed on its first pair. The root cause of the intermittent failure remains open. [Event triggers](../supabase/migrations/202612120012_community_events.sql)

## 14. Legacy migration and reconciliation

All twenty migrations applied on a separately prepared empty stack. Separate historical targets rehearsed both identity rollback and the Phase 09 community transaction rollback followed by committed cutover. Twelve pre-existing community records survived, including a frozen receipt, original image order, ownership, comments, reply, reaction and report. The identity suite also retained three mapped UUIDs, four holds, nine relationship/audit records and a previously acknowledged write. Unmapped scopes remain stored. Ambiguous private membership requires a new reviewed decision. Content associations are indexed only when parent and identity prerequisites are present. [Historical rehearsal](../supabase/integration/rehearse.mjs)

## 15. SQLite and trusted receipts

DraftEditor retains the local draft and freezes the request envelope until the trusted command confirms it. Real services verified initial lookup, concurrent submissions, dropped acknowledgements, stale epochs, conflicting payloads, reconciliation, revocation before retry and a new login resolving the original frozen request. Rejected invalid bytes left no post or receipt. A fresh login is service evidence for reconciliation. Browser restart and widget-level persistence have their own evidence. [Receipt tests](../supabase/integration/phase05.mjs)

## 16. Original FR-111 gate

The independent service runner recorded 15 passing checks including setup, logins and the original positive and negative controls. The owner read both protected resources. All six original denials passed after the repair. 

## 17. Expanded security acceptance

Additional real-service checks exercised RLS, authenticated Storage, signed URL denial, Edge, Home, removal, one-level replies, reactions and reporter isolation. Author deletion withdrew both the post and its photo. [Detailed results](Phase09/Verification.md)

## 18. Regression results

Flutter passed 117 tests, including a restart after selecting and explicitly clearing a post category on an author edit. The embedded backend passed 28 across 18 files. The standard service suite passed 14 groups, identity 9, accounts/profiles 7, catalog 5, CMS 4, receipts 17, expanded communities 11, independent architecture gates 2 and browser SQLite 11.

## 19. Platform evidence

Android, Linux and Web produced debug builds. The browser tests exercised real local interactions and SQLite persistence. Native devices, iOS, macOS and Windows were not qualified in this run.

## 20. Rendered evidence

The production Flutter entry was captured at desktop and compact viewport sizes. The paired images include directory, requests and suggestions, review, private discussion, album, replies, reactions, report feedback, recovered draft and publication feedback. [Evidence](Phase09/Verification.md)

## 21. Changed files and commands

Phase 09 changes span migrations 010–012, the four December 13 migrations for eligibility, counts, categories and artwork, campus Edge governance, media validation, trusted receipts, Home filtering, integration fixtures, Flutter community directory, review, discussion, editor, composer and authenticated photos, the shared carousel and card, member Home, test coverage, local verification tools and the canonical documentation. The artwork and post-category changes also touched the SQLite draft field allowlist, offline editor routing, community photo selection, database rehearsal and service regressions. The mixed working tree also contains earlier phase work. [Command and file inventory](Phase09/Verification.md)

## 22. Requirements and risks

FR-022–030 and FR-110–112 cover membership, authoring and discussion. F06/F07 cover creation and publishing. The verified R1 REST/Storage correction is scoped to the local stack. Hosted containment, supported native runtime coverage, independent institutional identity assurance and production release approval remain separate gates. [Traceability](TRACEABILITY.md) · [Risks](RISKS.md)

## 23. Remaining decisions and blockers

Keep Phase 09 open. A warm topic-join check failed again during the first pair on the completed schema. One earlier Realtime checkpoint committed while the client was subscribed but never reached that client before the deadline. A streaming-WAL readiness check produced repeatable positive results on this stack. The runtime log showed service reinitialization near the later failure. Three subsequent timed checks admitted the owner and denied the unrelated member. The initiating cause and the earlier committed-event loss remain unresolved. Verify readiness on the intended nonproduction runtime before release. The owner selected the community category domain for F07. The optional category, author edits and retired values are covered by the service and SQLite checks. Preserve the institutional catalog, R2 and deployment decisions from earlier phases. No hosted environment was inspected. If an older build served real data, its operator must establish affected subjects and object links, restrict access, retire previously issued links and determine incident follow-up from its own logs.

## 24. Scope after Phase 09

Keep the next phase at the owner approval gate until mandatory publication, confidentiality, regression and review evidence is accepted.

## 25. Phase 09B acceptance update · December 13, 2026

Phase 09 remains open. Five cold and five warm cycles passed 80 event groups and 30 private-topic authorization pairs on the final 20-migration schema. The original FR-111 and photo-publication gates passed again. The strict disconnected-publication run failed in the initial submission of case two with HTTP 500. Two complete strict reruns subsequently passed, including three separately journaled disconnects each. The cause of the original server exception remains unknown. The complete production browser run passed ten checkpoints, including revocation and account switching. The Phase 09B report supersedes the earlier transport-only disposition. [Phase 09B closure report](CampConnect_Phase_09B_Realtime_Closure_Report.md) · [Final local evidence](Phase09B/Verification.md)
