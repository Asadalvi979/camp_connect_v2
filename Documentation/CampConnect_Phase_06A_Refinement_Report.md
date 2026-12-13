# CampConnect Phase 06A.1 · Academic Journal refinement

## Owner decision recorded 12 December 2026

The owner approved the candidate with the ordered carousel amendment and authorized production integration. Desktop arrows, touch/trackpad paging, position, keyboard access, contained images, gallery focus return and last-image restoration are the approved contract. The screenshots and preview regressions below remain historical evidence. [Decision register](DECISIONS.md) · [Production evidence](CampConnect_Phase_06B_Completion_Report.md)


**11 December 2026 · Ready for project-owner review.** The first post author now appears **134 px higher on both phone sizes**. Students and Alumni can reach pending mentorship actions from the heading, project creation has its own page, and posting starts by choosing an eligible community. The original Phase 06A candidate remains available alongside the refinement.

[Phone comparison](Phase06A1/comparison-mobile.png) · [Desktop comparison](Phase06A1/comparison-desktop.png) · [Project editor comparison](Phase06A1/comparison-project.png) · [Post composer comparison](Phase06A1/comparison-post.png)

## Community post carousel update

The owner requested one image at a time for multi-image posts. The feed card and F07 composer review now use the same carousel and preserve the author's attachment order. Its position counter, labelled arrows, horizontal gestures and keyboard controls work in the card. Selecting the image opens the lightbox at that position. Closing it returns to the last viewed image. The earlier comparison sheets below document the original refinement.

[Desktop card](Phase06A1/screenshots/carousel-desktop.png) · [Mobile card, first image](Phase06A1/screenshots/carousel-mobile-first.png) · [Mobile card, second image](Phase06A1/screenshots/carousel-mobile.png) · [Full-screen image](Phase06A1/screenshots/carousel-lightbox.png)

The carousel revision passed static analysis and all **92 Flutter tests**. Five new tests cover in-card paging and lightbox return, keyboard traversal across three images, trackpad pan with vertical feed scrolling, small horizontal wheel deltas and single-image behavior. The existing composer test now checks both positions after a reorder. Chrome also exercised the desktop arrows, a burst of small horizontal wheel events, keyboard navigation, an emulated mobile swipe and opening/closing the viewer at the selected image. A physical trackpad and phone were not used in this verification.

## What changed

| Area | Original candidate | Refined candidate |
|---|---|---|
| Brand | Generic book on the wide sidebar; phone wordmark. | Original Sahiwal institutional crest in its original proportions, paired with the single-line CampConnect wordmark. The review host identifies synthetic roles. Production branding is specified separately. |
| Mobile Home | Separate date, heading, composer and shortcut rows preceded the feed. Supporting requests appeared below the posts or in secondary navigation. | One composer row, tighter heading and filter spacing, direct My request / 2 requests action, five bottom destinations and a campus drawer available at the top. Resources, Projects, Mentorship and Announcements are accessible without scrolling the feed. |
| Tablet and desktop | Adaptive navigation existed; supporting modules were less discoverable at intermediate widths. | Persistent labelled sidebar on wide screens, named rail on intermediate screens, search with matching destinations, and a visible mentorship link at all widths. The capped reading column preserves the line length at 1920 px. |
| Post anatomy | One prominent poster, bookmark action and limited ownership context. | Author, community, time and contextual menu precede the content. Ordered media opens full-screen. Reaction and comment actions show counts. Fixtures include text, a single invitation, mixed-aspect multiple images, long content and an announcement. |
| Permissions | Bookmark appeared on social posts. | Removed social bookmarking. Menu items depend on a stable synthetic actor identity. Owners see edit/delete; other members see report. Report leaves the item visible. The product's server still has to enforce these decisions. |
| Project creation · F04 | Long modal with mostly text inputs. | Dedicated scrollable page with Project details, Team requirements and Additional information. Removable skills and roles, a positive team-size selector, future date picker and validated HTTPS links preserve all Appendix F fields. Save and exit and Preview project stay available at the bottom. |
| Community post · F07 | Same modal at phone and desktop sizes. | Full-screen mobile editor and bounded desktop dialog with community, body, optional category, ordered thumbnails, add/remove/reorder, validation, draft state and preview. Text-only and image-only posts are valid. |
| Recovery and showcase | Twelve state samples and a small action gallery. | Twelve receipt-aware states plus focus, error, destructive confirmation, structured selection, upload progress, loading, empty and denied examples. Drafts saved in the preview last for the review session. |

The design retains navy and gold, the warm canvas, white surfaces, Inter and Liberation Serif. The refinement uses Network Desk's tighter information grouping while retaining Academic Journal's typography and navigation. The separate entry reuses the prior theme, avatar, panels and supporting campus content. [Token and interaction specification](Phase06A1/Interaction_and_accessibility.md)

## Measured before and after

Values are the top coordinate of the **first post author's text** in Chrome CSS pixels at 1× device pixel ratio. Both isolated builds were served locally, their Flutter semantics trees were enabled, and the same named text bounding box was read at each size. The earlier fixture's author was Zoya Ahmed; the refined fixture's author is Alina Farooq. The measurements describe initial reading position, not performance or user satisfaction.

| Viewport | Phase 06A | Phase 06A.1 | Movement toward top |
|---|---:|---:|---:|
| 360×800 | 360 px | 226 px | 134 px |
| 390×844 | 360 px | 226 px | 134 px |
| 1440×900 | 378 px | 264 px | 114 px |

## Design and scope decisions

- **Navigation.** The drawer and rail are always available within their respective layouts. Wide Home keeps its labelled sidebar. The proposed automatic breakpoints are sufficient for this candidate; a manual sidebar toggle remains an owner decision if testing identifies a need.
- **Feed.** All posts means eligible items from General Campus and joined groups plus eligible notices. My communities filters to joined interest communities. Notices filters by announcement type and intended audience. The direct request shortcut makes important actions accessible even if the feed later becomes unbounded.
- **Forms.** Project creation uses one page with three sections. Post creation uses one editing step and a reversible preview. Optional fields are labelled. Summaries link to invalid fields, and large-text selectors can display the entire selected name. Both editors distinguish current-session drafts from confirmed publication.
- **Media.** The synthetic campus-route sketch is illustrative. The gallery fits the original portrait photograph and the landscape artwork without cutting off content; this leaves some neutral space for differing aspect ratios. Image ordering is visible, swipeable and reachable by labelled buttons.
- **Recovery.** A timeout can leave publication uncertain. The proposed UI retains the original operation, distinguishes receipt checking from confirmed publication, and separates managed file inventory from verified local bytes. Real storage, authorization and publication remain with their existing subsystems.
- **Skill application.** UI UX Pro Max informed Flutter form structure and touch sizing; Impeccable guided the rendered critique. Taste informed restraint and type hierarchy, Emil Kowalski guided reduced-motion gallery and focus return, and Archify informed the retained shell-to-destination relationships. Existing Phase 06A research and navigation evidence were reused. No external generator or installation hook was needed.

The SRS v1.3 document checksum matched the approved baseline. F04 and F07 were checked against Appendix F, with FR-018–021, FR-025–028, FR-096 and FR-110–112 governing the Home/feed presentation. Production post bookmarks, institutional logo alteration, unrestricted posting and expanding the release platform matrix would need independent approval. [SRS](SRS/CampConnect_SRS_v1.3.docx) · [Screen and form map](Phase06A/Navigation_and_forms.md) · [Phase 05 persistence](SQLITE.md)

## Screenshot index

All Home images below are unscaled Chrome viewport captures. The Linux screenshot includes the native window frame. Comparison sheets scale copies for side-by-side reading; the original full-resolution files are linked separately.

| Review surface | Rendered evidence |
|---|---|
| Student Home · phones | [360×800](Phase06A1/screenshots/home-360x800.png) · [390×844](Phase06A1/screenshots/home-390x844.png) |
| Student Home · tablet and desktop | [768×1024](Phase06A1/screenshots/home-768x1024.png) · [1024×768](Phase06A1/screenshots/home-1024x768.png) · [1440×900](Phase06A1/screenshots/home-1440x900.png) · [1920×1080](Phase06A1/screenshots/home-1920x1080.png) |
| Alumni Home | [390×844](Phase06A1/screenshots/alumni-390.png) · [1440×900](Phase06A1/screenshots/alumni-1440.png) |
| Project creation and review | [Phone](Phase06A1/screenshots/project-390.png) · [Desktop](Phase06A1/screenshots/project-1440.png) · [Team and optional fields](Phase06A1/screenshots/project-team.png) · [Project preview](Phase06A1/screenshots/project-preview.png) · [Validation summary](Phase06A1/screenshots/project-errors.png) |
| Post creation and media | [Phone](Phase06A1/screenshots/post-390.png) · [Desktop dialog opened from Home](Phase06A1/screenshots/post-1440.png) · [Escape with an edited draft](Phase06A1/screenshots/escape-draft.png) · [Full-screen second image](Phase06A1/screenshots/gallery-390.png) |
| Feed variants | [Text-only post, notice and single-image invitation](Phase06A1/screenshots/feed-text.png) · [Single image and long discussion](Phase06A1/screenshots/feed-long.png) |
| Component and recovery states | [Showcase with focused input](Phase06A1/screenshots/components.png) · [Destructive confirmation](Phase06A1/screenshots/confirmation.png) · [All twelve recovery states](Phase06A1/screenshots/states.png) |
| 200% text | [360 px Home](Phase06A1/screenshots/home-360-large.png) · [Project editor](Phase06A1/screenshots/project-large.png) · [Post composer](Phase06A1/screenshots/post-large.png) |
| Native and historical | [Native Linux window](Phase06A1/screenshots/linux-native.png) · [Original 06A review and images](CampConnect_Phase_06A_Completion_Report.md) |

## Running the two candidates

From the repository root, launch the refined debug entry with the existing SDK and packages. The top-right menu switches synthetic roles and opens the showcase. The Home request button, campus menu, post media and composer controls are interactive. The original entry remains available for comparison.

```sh
flutter run --no-pub -d linux -t lib/main_preview06a1.dart
flutter run --no-pub -d chrome -t lib/main_preview06a1.dart
flutter run --no-pub -d linux -t lib/main_preview06a.dart
```

To reproduce the locally served review build:

```sh
flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run -t lib/main_preview06a1.dart --output=build/phase06a1-web
python3 -m http.server 8066 --bind 127.0.0.1 --directory build/phase06a1-web
```

At `http://127.0.0.1:8066/`, use `?role=alumni` for Alumni; `?view=project&sample=1`, `?view=project-preview` or `?view=post&sample=1` for form samples; and `?view=components`, `?view=gallery` or `?view=states` for the galleries. Add `text=200` to a query to review 200% text. On desktop, opening the post composer **from Home** shows its actual modal presentation. Review-session data resets when the application closes.

## Verification and accessibility

The refined Home and form captures were inspected at their saved dimensions. On the two standard phone renders the direct request action and all five bottom destinations remain visible, with the composer and beginning of the post above the fold. At 768 and 1024 px the rail leaves the feed legible. At 1440 and 1920 px the sidebar and supporting column flank a capped feed. The 200% examples wrap headings and stack footer actions. The mobile and desktop editors measure at least 48 logical pixels for the primary and secondary actions, close control and title-field height in the tested configurations.

| Check | Evidence |
|---|---|
| Flutter static analysis | Passed. `flutter analyze --no-pub` reported no issues across the workspace. |
| Original refinement regression | **87 passed** before the carousel revision. This includes the 61-test Phase 06A baseline and 26 refinement tests. `flutter test --no-pub --concurrency=2 --reporter expanded`. The retained tests and [refinement tests](../test/phase06a1_refinement_test.dart) exercise responsive navigation, the compact signature, owner controls, eligibility filters, form validation, date selection, ordered media, role-scoped session saves, keyboard dismissal/focus return, target labels/sizes, scaled text and reduced motion. |
| Runtime | Debug Web build with bundled renderer, served on loopback in Chrome 158.0.8127.88. The screenshot harness allowed only its serving origin and observed zero off-origin requests. In a separate run of the final build, Chrome typed into the editor, triggered the discard decision with Escape, selected Keep editing, reopened the decision and confirmed discard. Linux debug build launched on Ubuntu 26.04.1 LTS; the native capture was selected by the application's window PID. |
| Contrast | Primary button 12.07:1, body on paper 12.97:1, visible field outline on white 4.02:1 and focus ring on white 5.27:1. The state text/tint pairs were measured separately. [Contrast table and motion behavior](Phase06A1/Interaction_and_accessibility.md) |
| Preservation | SHA-256 checks covered the original preview source, its test file and all 19 original screenshots. The prior candidate remains directly runnable via its own entry. |

The first verification passes exposed a keyboard dismissal issue and a Material surface assertion in the showcase. The compact layout test also used fallback font metrics. The fixes brought clean dismissal, a discard prompt for edited input, visible ink surfaces and layout checks using the same bundled fonts as the rendered app. The installed device list contained Chrome and Linux. Phone and tablet renders use sized Chrome viewports.

## Changed files

- The [new entry point](../lib/main_preview06a1.dart) hosts the isolated refinement. [Home](../lib/preview06a1/home.dart), [feed cards](../lib/preview06a1/posts.dart), [media](../lib/preview06a1/media.dart), [forms](../lib/preview06a1/forms.dart) and [showcase](../lib/preview06a1/showcase.dart) contain the candidate code.
- [Refinement tests](../test/phase06a1_refinement_test.dart), [review images and comparisons](Phase06A1/) and the [interaction specification](Phase06A1/Interaction_and_accessibility.md) provide review evidence.
- [Design](DESIGN.md), [progress](PROGRESS.md), [traceability](TRACEABILITY.md), [decisions](DECISIONS.md), [risks](RISKS.md) and the [changelog](CHANGELOG.md) record the candidate and pending owner decision.

## Limitations and release gates

The fixture choices and menus illustrate what an eligible user should see. Authorization, real feed aggregation, private attachment delivery, durable SQLite saves and trusted publication receipts require their real subsystems. This review does not change their release status. R1 covers unauthorized community reads, R2 managed academic files, R3 remaining identity/operator qualification, and R4 includes device storage, retention and remaining platform qualification.

Physical Android input, operating-system screen readers, speech input, Apple/Windows runtime behavior and a student/alumni usability study remain unverified. The preview's keyboard inset test simulates an open software keyboard. The compact crest is visible in the comparisons, but the university must approve any official minimum display size. The rail's tooltips and semantics need a real assistive-technology pass. The mobile drawer makes secondary modules available in one action; direct request access uses some heading space at 200% text.

## Owner approval checklist

- [ ] Confirm the crest and wordmark treatment subject to institutional branding review.
- [ ] Approve or amend the mobile reading density, automatic rail/sidebar transitions and direct request shortcut.
- [ ] Review Student and Alumni variants, eligible feed filters, contextual menus and image navigation.
- [ ] Approve or amend F04's dedicated page, F07's responsive composer, persistent form actions and session-versus-publication language.
- [ ] Record the intended release devices and remaining accessibility/usability qualifications.
- [ ] Record the project owner's decision, date, amendments and separate authorization for Phase 06B.

## Recommended Phase 06B integration sequence

After owner approval, first agree the exact token and branding choices and record device qualifications. Next integrate the approved common shell with the existing member routes and authorization gate. Then connect approved F04/F07 presentation to the existing SQLite draft and receipt workflows, with keyboard, restart, permission-change and acknowledgement-loss regression coverage. Qualify the remaining screens incrementally in their assigned phases. No global adoption or Phase 06B implementation was performed.
