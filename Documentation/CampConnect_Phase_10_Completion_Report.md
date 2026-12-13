# CampConnect Phase 10 · Production Home, hybrid feed and discovery

## 1. Executive summary

The Student and Alumni Home now opens a chronological feed over the authorized community posts and announcements in PostgreSQL. Campus search queries the server and opens existing member, community, project and resource destinations. Synthetic accounts on the owned local stack exercised both permitted reads and explicit denials. Local engineering verification is complete and the phase is ready for owner review. The [verification ledger](Phase10/Verification.md) records individual attempts, terminal results, rendered evidence and outstanding qualifications.

## 2. Recorded Phase 09 owner acceptance

On December 13, 2026 the project owner recorded this decision.

> Approve qualified local acceptance and proceed with Phase 10. Preserve unresolved publication HTTP 500 and deployment-runtime reliability as mandatory production release blockers. Additional feedback: None.

The [Phase 09 report](CampConnect_Phase_09_Completion_Report.md) and [Phase 09B report](CampConnect_Phase_09B_Realtime_Closure_Report.md) retain the earlier failures and engineering recommendations. The owner authorized local development progression.

## 3. Starting repository state and baseline

The working branch was `main` at `c01d3bb72054c6c0f8ec11ec0e975ed85b8020b6`. The initial inventory recorded 67 modified tracked paths, 72 untracked entries and an empty Git index. Existing work was retained. The owned service workspace was stopped at entry. Phase 09B reported 122 Flutter tests, 28 embedded backend tests, two architecture gates, 11 browser SQLite groups and 20 migrations through 202612130004. Its five cold and five warm Realtime cycles belong to that historical baseline. [Phase 09B evidence](Phase09B/Verification.md)

The extracted SRS v1.3 tables identify S07, S09 and their neighboring workflow IDs. The verified document digest is `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. The structured CMS amendment continues to apply. [SRS](SRS/CampConnect_SRS_v1.3.docx) · [CMS amendment](Phase08A/CMS_Amendment.md)

## 4. Implemented Home architecture

The identity-gated CampusShell opens CampusFeed. The central lazy list retrieves one authorized projection per page. The composer, context panels and post interactions reuse their domain destinations. The compact overview asks the existing Home function for requests and work without building a second community timeline. Admin continues to enter its own workspace. [Member shell](../lib/features/campus_workspace.dart) · [Home](../lib/features/campus_feed.dart) · [Overview](../supabase/functions/campus/home.mjs)

## 5. Hybrid feed eligibility

Each post belongs to one community. Home reads the existing post record and its relational authorization projection. The server checks the requesting live session, eligible member, published post, active community, audience, membership and private approval. General Campus remains automatic for Active members. Department access depends on authoritative academic assignment. A member can discover the approved name of a private group before admission. Its posts, attachments and counts require membership. [Database projection](../supabase/migrations/202612130005_home_and_discovery.sql)

## 6. Feed query and pagination contract

The definer function resolves the caller from Auth, fixes its search path and restricts execution. It selects eligible keys in descending order by timestamp, item kind, community and stable record ID, then enriches the bounded page with author, community, ordered media, own helpful state and discussion counts. It accepts a complete four-part cursor. Flutter requests 20 rows plus one lookahead and maintains up to three pages. On subsequent advances the first displayed page drops out. A return-to-newest action is available. Refresh rechecks the whole current window. [Pagination controller](../lib/backend/campus_pages.dart)

## 7. Feed filters

**All posts** combines eligible groups, including General Campus, with addressed notices. **My communities** shows posts from the member's eligible non-default communities. **Notices** returns current published announcements for the member’s audience. The server excludes department-scoped announcement records pending the Phase 15 audience contract. Filters restart at the newest page in their own scope.

## 8. Post interactions and carousel integration

Home and community discussion share DiscussionPost, CommunityPostCard, counts, moderation actions, replies and helpful reactions. A report preserves the published post until a moderation decision. The existing carousel preserves upload order, contains the image, supports manual paging and exposes its position. The full-screen viewer uses the existing keyboard and focus behavior. Home text and photo actions first choose a joined community and then open its regular draft editor. The project action opens the existing project draft flow. [Discussion](../lib/features/community_discussion.dart) · [Carousel](../lib/design/post_photo_carousel.dart)

## 9. Student and Alumni Home behavior

Both roles use the same community authorization contract. The support area shows current notices, published project/resource previews and the signed-in member’s pending mentorship requests. Students see outgoing requests and Alumni see incoming requests. Campus overview provides access to existing requests and work on compact displays. Empty sections state what is available. The authenticated shell retains shortcuts and the notification entry.

## 10. Explore and member directory

Explore’s People destination opens a server-backed directory of eligible public member projections. The user can search by name, skills and supported academic or professional attributes, select a role, and narrow by department, program or applicable semester. Selecting a person opens S10. Role changes clear incompatible academic selections. Results have bounded pages, clear filters, empty feedback and retry. [Discovery](../lib/features/campus_discovery.dart) · [Existing profile destination](../lib/features/people_directory.dart)

## 11. Search architecture and confidentiality

Campus search supports People, Communities, Resources and Projects. Its invoker-privilege function uses record RLS, parameterized substring matching, a 100-character limit and a stable ID cursor. Results contain display fields. The projection omits CMS IDs, email addresses, hidden biography, contact information, verification material, post contents and campus-wide match totals. The client debounces typing for 300 ms and disposes the superseded result subscription. [Search implementation](../supabase/migrations/202612130005_home_and_discovery.sql)

## 12. Academic catalog integration

Discovery uses the existing academic repository and dependent selectors. Department selection constrains programs, and program selection constrains semesters. Public profile projections retain historic display labels. Filtering uses relational identifiers through a narrow member-visibility predicate. Directory filters confer no additional community or file permissions. [Selectors](../lib/features/academic_selectors.dart) · [Catalog](../lib/backend/academic_catalog.dart)

## 13. Realtime recovery and revocation

Home and discovery reuse the account/session-bound authorized read coordinator. A signal fences in-flight work, queues a fresh read and revalidates the whole visible page window. Explicit refresh, reconnect and foreground reconciliation cover missed and duplicate signals. Once a denial or changed membership is observed, the display drops the affected rows. Private images require authorized delivery on subsequent reads. Previously delivered bytes remain subject to device behavior. The initial strict run timed out on the personal subscription before publication. The repeat passed all 16 groups, including three disconnected publications. [Refresh coordinator](../lib/backend/authorized_refresh.dart) · [Verification](Phase10/Verification.md)

## 14. SQLite and trusted receipt preservation

Feed pages and search history stay in transient memory. The existing SQLite account generation, draft recovery, frozen submissions, durable operation IDs and trusted receipt resolution continue to own post/project drafts. Account switching fences pending reads and discards the prior session window. The 17-group receipt suite, independent privacy gate and 11-group browser SQLite suite passed. [SQLite contract](SQLITE.md)

## 15. Performance observations

The local guarded fixture recorded a 105 ms authenticated feed HTTP read, a 12.416 ms eligibility/ordering candidate plan and a 0.378 ms directory candidate plan on its first completed run. These are single observations on synthetic data. The new partial published-post index supports ordered access. Search bounds response sizes and can scan eligible candidates for substring matches. The final authenticated RPC plans returned 21 rows each. PostgreSQL reported 117.158 ms for the feed and 51.070 ms for People search. The separately timed feed HTTP request took 186 ms. The previous 21-row run measured 66.823 ms and 28.183 ms respectively. Campus-scale p95 latency, concurrency, memory and delivery bandwidth require representative staging measurements.

## 16. Responsive and accessibility verification

Home follows the approved Academic Journal composition, heading hierarchy, fonts and theme. Compact layouts expose the overview before the feed. Tablet uses the established rail. Wide layouts constrain the feed and show a separate campus column when width and text scale permit. Browser review prompted tighter Home filter spacing and an avatar on the composer. Campus search keeps its query and category controls accessible while the results scroll. Browser capture sizes, large-text coverage and remaining manual checks appear in the ledger. Review used UI UX Pro Max for Flutter layout, Impeccable for hierarchy and accessibility, Taste for alignment and typography, and Emil’s interaction guidance for gallery controls. The local browser used reduced motion. The shared widget suite exercises focus, keyboard, scroll restoration and 200% text. Native assistive technology, hardware trackpads and physical safe areas require device testing. [Approved comparison](Phase06A1/comparison-desktop.png) · [Rendered evidence](Phase10/Verification.md)

## 17. Actual Flutter and backend results

The final Flutter suite passed 126 tests (122 established plus four focused paging tests). They cover window reauthorization, an account switch during a pending read, retry after a failed older page, and returning to newest after advancing past three pages. Static analysis found no issues. All 28 embedded backend tests across 18 files, both architecture gates and 11 browser SQLite groups passed. The ledger supplies terminal exits, unsuccessful first attempts and subsequent runs. [Command receipts](Phase10/Verification.md)

## 18. Independent FR-111 results

The unchanged independent suite passed all 15 checks on the named local stack before and after the feature work. These checks cover direct reads and Storage boundaries independently of the Flutter screen. Hosted security and potential incident review remain release gates. [Independent runner](../tools/phase03.py) · [Results](Phase10/Verification.md)

## 19. Real-service feed and search acceptance

The final suite passed 17 grouped checks using local Auth, REST, Edge, PostgreSQL and Storage. They covered eligible groups and notices, account denials, bounded inputs, public profile fields, requests during pagination, reports and interactions, removal, ordered private media, deterministic ties, changed academic eligibility, suspension, archive and deletion. It also checked repeatable directory cursors, the compact overview, and published project and resource results returned without private membership data or file URLs. Synthetic academic and suspension transitions rolled back after their positive and negative controls. The first attempt exposed a fixture deletion payload error and is retained separately. [Service checks](../supabase/integration/phase10.mjs)

## 20. Migration changes

Forward migration `202612130005_home_and_discovery.sql` adds the chronology index, two public read projections and a private academic lookup predicate. Existing post, membership, identity and catalog authorities remain in place. The upgraded local stack reports the 21-file chain. A separate empty workspace also applied all 21 migrations successfully and shut down. The independent historical workspace passed six rollback and cutover groups covering twelve community records, three mapped identities, four held mappings and a previously acknowledged write. The main, clean and historical stacks each returned exit 0 on shutdown. [Migration](../supabase/migrations/202612130005_home_and_discovery.sql) · [Evidence](Phase10/Verification.md)

## 21. Platform builds and runtime evidence

Web, Linux and Android debug builds use guarded local manifests. The captured runtime is Flutter Web in Chromium with synthetic Auth sessions. APK and Linux compilation establish build compatibility. Physical Android, iOS, macOS, Windows and release packaging have separate qualification needs.

## 22. Screenshot paths

The [screenshot inventory](Phase10/Verification.md#rendered-evidence) links all 32 captures with their dimensions, including six Student Home viewports, two Alumni views, two large-text views, a lightbox, populated project and resource searches, and account isolation. Evidence comes from the regular application entry and synthetic local records. The ledger retains the earlier locator failures and identifies each later successful capture.

## 23. Changed files and executed commands

Phase 10 adds `lib/backend/campus_pages.dart`, `lib/features/campus_feed.dart`, `lib/features/campus_discovery.dart`, the forward SQL migration, `supabase/integration/phase10.mjs`, `tools/phase10_ui.cjs` and `test/phase10_pages_test.dart`. Integration points include campus_workspace, people_directory, member_home, community_composer, community_discussion, the overview Edge function, and the guarded Phase 03 and production-browser runners, and synthetic fixtures under `supabase/integration/fixtures/`. The phase updates the product, design, screen, architecture, database, security, SQLite, migration, decisions, traceability, testing, risks, roadmap, progress and changelog records. Earlier uncommitted changes share this worktree. The main workspace was `campconnect-p03-3bc388814164176a`, clean reconstruction ran in `campconnect-p03-393c613dbae4a155`, and historical cutover ran in `campconnect-p03-dd7748cda0508fff`. [Command ledger](Phase10/Verification.md)

## 24. Updated requirement and risk disposition

| SRS scope | Phase 10 disposition |
|---|---|
| FR-018, FR-020, FR-110, FR-111 · S07 | Local service coverage for chronological mixed feed, notices and current authorization. Hosted privacy and operational assurance remain open. |
| FR-019, FR-021 · S07 | Existing shortcuts and role-specific authorized context integrated. Full notification behavior belongs to Phase 15. |
| FR-016, FR-031–032, FR-093–094 · S09/S10 | Bounded public discovery, member-role and dependent academic filtering, existing profile destination. |
| FR-022–028 · S11–S14 | Existing community publication, discussion, reactions and report operations reused. Local tests preserve independent privacy and write checks. |
| FR-042, FR-051, FR-065, FR-067–068 | Supported resource, project, announcement and notification entries integrated. Their full lifecycles remain with their roadmap owners. |
| NFR-001, NFR-003, NFR-006–008, NFR-010, NFR-012, NFR-016, NFR-018 | Bounded local evidence for privacy, paging, accessibility and delivery. Production capacity and accessibility sign-off remain open. |

## 25. Remaining dependencies and blockers

Mandatory production gates include historical publication HTTP 500 qualification, deployment-runtime Realtime and availability, hosted community security and possible incident review, bearer-link handling, R2 managed academic files, institutional academic catalog approval, independent CMS ownership, OTP attempt limits, trusted Admin inactivity, actual Brevo delivery, identity document policy and retention, account deletion policy, physical device and accessibility qualification, production backup/restore and release approval. Chromium exercised initial network error and retry. A focused Flutter test verified that retry after an older-page timeout rechecks current access and omits removed rows. Rendering that specific failure in a browser, every shortcut on every platform, and native assistive technology remain separately unverified. [Risk register](RISKS.md)

## 26. Recommended Phase 11 scope

Subject to a separate owner decision, Phase 11 should qualify managed academic resource Storage, authenticated downloads and the 10 MB per-file rule, reconcile legacy bearer links, and connect authorized Home/search results to the verified resource lifecycle. Later roadmap owners retain mentorship, collaboration, messaging, full announcements/notifications and comprehensive administration. [Roadmap](ROADMAP.md)
