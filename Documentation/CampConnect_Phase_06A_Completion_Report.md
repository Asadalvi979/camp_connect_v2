# CampConnect Phase 06A · Home design review

**11 December 2026 · Candidate awaiting project-owner approval**

| Compare the choices | Review the proposed Home | Inspect the states |
|---|---|---|
| [Three Flutter design boards](Phase06A/screenshots/directions.png) | [Student on mobile](Phase06A/screenshots/home-390x844.png) · [Student on desktop](Phase06A/screenshots/home-1440x900.png) · [Alumni on desktop](Phase06A/screenshots/alumni-1440.png) | [Component showcase](Phase06A/screenshots/components.png) · [12 recovery states](Phase06A/screenshots/recovery.png) |

## 1. Executive summary

Academic Journal is the recommended direction. It keeps CampConnect's navy, gold and serif identity, puts a readable community post at the center of Home, and gives desktop Home the same navigation as other member destinations. The owner can run the separate Flutter preview, switch between Student and Alumni, compare three directions and review form and recovery examples without credentials. Actual Linux and Chrome renders and 61 passing Flutter tests support this review. Global adoption requires a separate decision.

## 2. Starting repository state

Work began on `main` at `fcdd03dc824ca306ced6ad59b511d6d6fd5ab503`, tracking `origin/main`, with 31 modified tracked paths and 11 untracked entries. Those included identity, persistence, service, test and documentation work. Phase 06A added preview-only Flutter files, a test file and design evidence, plus targeted updates to the project registers. The designated SRS SHA-256 matched `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`; the Word document's main body and 35 tables supplied the baseline. [Starting Git status](Phase06A/starting-git-status.txt) · [SRS](SRS/CampConnect_SRS_v1.3.docx)

## 3. Skills used and their contributions

| Installed skill / collection | Application | Adaptation |
|---|---|---|
| UI UX Pro Max · `ui-ux-pro-max` | Flutter stack reference for adaptive layout, target sizes, native form controls and reading hierarchy. | Reused the project's existing typefaces and Flutter theme as the base. |
| Impeccable · `impeccable` | Native audit and adaptation references guided inspection of phone clipping, whitespace, typography and second-pass focus/feedback. | Evaluated actual Flutter renders and tested interactions. |
| Taste Skill · `design-taste-frontend` | Common edges, restrained surface treatment and clear editorial hierarchy. | Rejected hero composition and web implementation dependencies. The event poster is content supplied by a synthetic society. |
| Emil Kowalski · `emil-design-eng`, `review-animations` | Immediate button feedback, ordered-image navigation, interruptibility and reduced motion. | Flutter PageView and Material controls handle gestures, keyboard and navigation. |
| Archify · `archify` | Clear distinction between production identity, candidate shell and isolated review entry in the navigation diagram. | Embedded a source-grounded Mermaid diagram in the review document. No external diagram generator was needed. |

The documents skill was also used to inspect the authoritative Word source. Skill hooks and installation scripts were unnecessary.

## 4. UI/UX research findings

LinkedIn informed contextual post controls, Facebook the distinction between chronological and discovery feeds, WhatsApp short in-place filters, Discord community context, Classroom audience and draft clarity, and GitHub structured choices. Evidence includes official guidance, a public issue interface and legible WhatsApp/GitHub images. Discord's direct graphics request returned HTTP 403, and Facebook's captured comparison image was blank. The research notes record the evidence and limits for each product. [Research and primary sources](Phase06A/Research.md)

## 5. Existing UI audit

The existing Home was rendered at 390×844 and 1440×900 on Chrome using synthetic data in the named disposable loopback environment. The mobile bottom navigation and typography are worth keeping. On desktop, a Home-only masthead replaces the workspace sidebar, and a large discovery callout pushes discussion down the page. Current form validation, draft recovery, authorization gates and image controls provide a functional foundation. [Existing interface audit](Phase06A/Existing_UI_Audit.md) · [Before, phone](Phase06A/screenshots/existing-390.png) · [Before, desktop](Phase06A/screenshots/existing-1440.png)

## 6. Three proposed design directions

| Board | Defining choice | Main tradeoff |
|---|---|---|
| Academic Journal | Warm paper, ink-blue navigation and serif headings | Requires discipline to keep small metadata readable. |
| Campus Commons | Warmer, greener community panels with rounded shapes and more space | Fewer readable posts fit above the fold. |
| Network Desk | Cool slate, tighter rows and compact sans-serif headings | Works well for queues but can feel dense in a social feed. |

Each board renders the same post invitation, metadata and action. The comparison specification includes hexadecimal palettes, semantic colors, type, navigation, borders, elevation and accessibility considerations. [Compare boards](Phase06A/screenshots/directions.png) · [Direction specifications](Phase06A/Design_System.md)

## 7. Recommended direction and rationale

Choose Academic Journal. It reuses the licensed fonts already bundled with the app, makes the community and author easy to locate above the post, and gives announcements enough distinction without competing with discussion. A single navy navigation edge anchors the wide layout. The original camera illustration gives a society invitation its own identity without adding decoration to every post.

## 8. Candidate design tokens

Primary #173A4A, accent #A66D2A, paper #F7F7F2, white surfaces and ink #192F39 set the palette. Selected navigation uses #2C4D59 and a pale-gold mark. Liberation Serif distinguishes page and section headings, while Inter handles body text and controls. The specification covers state colors, spacing, component and reading widths, corners, focus rings and motion. Tokens live in the isolated preview theme, which derives from the existing Flutter theme. [Token specification and measured contrasts](Phase06A/Design_System.md) · [Flutter theme](../lib/preview06a/system.dart)

## 9. Component system summary

The showcase includes filled, outlined, tertiary and disabled controls, input, search, a selector, progress and all twelve draft/publication examples. The sample post dialog allows image-only review and image reordering. The project dialog groups required and optional information and preserves input through review. The specification also covers destructive actions, date and multi-selection, sheets, recovery, denial and managed file states. [Component showcase](Phase06A/screenshots/components.png) · [Sample post form](Phase06A/screenshots/post-form.png) · [Sample project form](Phase06A/screenshots/project-form.png)

## 10. Responsive navigation

Phones have Home, Communities, Explore, Messages and Profile on the bottom. The drawer exposes secondary destinations. A 72 px rail takes over at 680 logical px. A 218 px labelled sidebar appears at 1120 and supporting information moves beside the feed at 1280. Large text moves support below and favors the rail. Search, Notifications and profile remain reachable. The diagram and inventory cover all 35 member/access screens and eight Admin destinations, including restricted applicant scope and separate operator navigation. [Navigation architecture and screen map](Phase06A/Navigation_and_forms.md)

## 11. Mobile Home preview

The app bar identifies the member preview, followed by date, page heading, composer, local filters and the newest community post. The first gallery item is a society invitation; swiping or using its labelled arrows reveals the second image. The time and venue are available in text. Posts, comment entry and reactions precede the lower request summary. [360×800](Phase06A/screenshots/home-360x800.png) · [390×844](Phase06A/screenshots/home-390x844.png) · [Second gallery image](Phase06A/screenshots/album-second.png)

## 12. Desktop Home preview

At 1024 px an icon rail makes space for a single reading column. At 1440 and 1920 px, the persistent sidebar, feed and supporting column have different jobs. The right column shows an upcoming event, a project, an academic resource and a mentorship summary. The reading width remains capped on a large monitor. At 768 px support follows the feed in reading order. [Tablet](Phase06A/screenshots/home-768x1024.png) · [1024 desktop](Phase06A/screenshots/home-1024x768.png) · [1440 desktop](Phase06A/screenshots/home-1440x900.png) · [1920 desktop](Phase06A/screenshots/home-1920x1080.png) · [Native Linux window](Phase06A/screenshots/linux-native.png)

## 13. Student and Alumni variations

Maira Khan sees an outgoing portfolio-review request and a link to view it. Hassan Ali sees two incoming requests and an action to review them. The fixture changes the displayed role, identity and mentorship context. Use Preview options to switch. Both variants retain the same chronological feed and destinations. The role switch is local to this entry point. [Alumni phone](Phase06A/screenshots/alumni-390.png) · [Alumni phone, request summary](Phase06A/screenshots/alumni-requests-390.png) · [Alumni desktop](Phase06A/screenshots/alumni-1440.png)

## 14. Form and offline state design

The Appendix F mapping preserves all sixteen forms, required and optional fields, role, validation, preview, submission and feedback boundaries. F04 and F07 are the representative interactive examples. Other forms have presentation contracts. The recovery gallery distinguishes unsaved, saving, saved locally, save failure, waiting, submitting, checking, retry, authorization blocked, confirmed, missing media and unavailable storage. Receipt uncertainty retains the stable operation and directs the user to check publication. Download inventory alone does not establish local file availability. [Field map and limits](Phase06A/Navigation_and_forms.md) · [Recovery states](Phase06A/screenshots/recovery.png) · [Phase 05 contract](SQLITE.md)

## 15. Accessibility and motion decisions

Primary text on paper, status text on tints, input outlines and focus colors were measured using WCAG relative luminance. White on the primary button measures 12.07:1 and the selected gold icon on the selected navigation background 5.95:1. Tests exercise 200% text scaling, long content, Flutter's labelled touch-target and Android 48 px target guidelines on mobile Home, keyboard Tab/Enter/Escape, and reduced-motion image traversal. Accessible status labels communicate the recovery step. End-to-end screen reader, speech input, contrast mode and physical-device testing are still required. [Measurements and manual qualification](Phase06A/Design_System.md)

## 16. Visual audit results

| Inspection | Finding and action |
|---|---|
| First compact render | The brand name split across lines at 360 px, and the last composer shortcut wrapped. Removed the redundant phone brand icon, tightened shortcut padding, and added the role under the wordmark. The final 360 capture shows all three shortcuts on one line. [First iteration](Phase06A/screenshots/iteration-360.png) · [Final](Phase06A/screenshots/home-360x800.png) |
| Tablet and small desktop | A side column would leave insufficient reading width. The rail and single feed let body text wrap naturally, with support below. At 1024×768 gallery details extend below the fold and remain reachable by scrolling. |
| Desktop | Navigation, composer, feed and dated support share a common top alignment. Additional width at 1920 becomes outer margin, preserving the line length. The main post and one primary action remain recognizable without reading the panel headings. |
| Status feedback | Chrome semantics found an invalid spoken upload percentage. Corrected the progress semantics to a valid percentage and gave disabled filled buttons a light background. Re-rendered the showcase and checked its accessibility tree. |
| Reading and role clarity | Added the event time to prose and identified the visible preview role on small and intermediate widths. The original poster, explicit image order and distinct notice heading help separate an attachment from navigation. |
| Remaining tradeoffs | A compact rail depends on tooltips or assistive labels. The mobile role summary requires scrolling or direct navigation. The full structured project workflow deserves a dedicated page in production. Owner review should address those choices. |

## 17. Actual test results

| Check | Result |
|---|---|
| `flutter analyze --no-pub` | Passed with no issues. |
| `flutter test --no-pub --concurrency=2 --reporter expanded` | **61 passed**, including all 45 existing tests and 16 new preview tests. |
| Responsive and interaction tests | All six requested sizes, both sides of the three breakpoints, role variation, destination changes, large text, long content, keyboard open/dismiss, gallery/reaction updates, form errors, image-only preview, recovery vocabulary, component rendering, target labels and contrast passed. [Tests](../test/phase06a_preview_test.dart) |
| Web debug build | `flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run -t lib/main_preview06a.dart --output=build/phase06a-web` succeeded. Headless Google Chrome rendered the built application, with device pixel ratio 1 and only its serving origin allowed. The capture harness observed zero external requests. |
| Linux debug build and runtime | `flutter build linux --debug --no-pub -t lib/main_preview06a.dart` succeeded. Launched the native binary with temporary XDG data/config, identified its own X11 window by PID and captured the rendered GTK window. |
| Device inventory | `flutter devices` found Linux x64, Ubuntu 26.04.1 LTS and Google Chrome 158.0.8127.88. Phone and tablet images are simulated Chrome viewports. No Android device appeared. |
| Corrections during verification | Initial analysis reported braces in candidate code. Early capture/test runs found the progress semantics assertion, and an added guideline test initially disposed its handle too late. Corrected each and reran. The 45 existing test assertions were retained. |
| Service coverage | Phase 06A changed no shared integration code. The earlier 14 embedded suites, 11 browser persistence checks and 17 receipt checks remain Phase 05 evidence; they were not counted in this phase's run. |

## 18. Screenshot and artifact paths

All review images are PNGs under [Phase06A/screenshots](Phase06A/screenshots/). Starting Git evidence, research, existing-interface critique, design measurements, screen inventory and form mapping are in [Phase06A](Phase06A/). The six Home files have their exact render dimensions in the filename. The native Linux capture includes the window decoration and has a separate 1332×819 image size. Before/after and ancillary captures are linked in sections 5–16.

## 19. Preview launch commands

From the repository root with the existing Flutter SDK and dependencies, run either debug target:

```sh
flutter run --no-pub -d linux -t lib/main_preview06a.dart
flutter run --no-pub -d chrome -t lib/main_preview06a.dart
```

Use the top-right Preview options for Student, Alumni, Design directions or Component showcase. Select **Compare all recovery states** inside the showcase. For a direct Linux launch with a specific variant:

```sh
flutter run --no-pub -d linux -t lib/main_preview06a.dart --dart-define=PREVIEW_ROLE=alumni
flutter run --no-pub -d linux -t lib/main_preview06a.dart --dart-define=PREVIEW_VIEW=boards
```

To reproduce the self-contained Chrome build locally:

```sh
flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run -t lib/main_preview06a.dart --output=build/phase06a-web
python3 -m http.server 8066 --bind 127.0.0.1 --directory build/phase06a-web
```

Open `http://127.0.0.1:8066/` for Student, or append `?role=alumni`, `?view=boards`, `?view=components` or `?view=states`. Stop the local process with Ctrl+C. The candidate uses in-memory sample data and bundled assets. It requires no account, Supabase stack or credentials. Launch the ordinary entry point for the real product workflows.

## 20. Changed files

| Area | Phase 06A change |
|---|---|
| Preview entry and UI | [main_preview06a.dart](../lib/main_preview06a.dart), [system.dart](../lib/preview06a/system.dart), [home.dart](../lib/preview06a/home.dart), [feed.dart](../lib/preview06a/feed.dart), [poster.dart](../lib/preview06a/poster.dart), [review.dart](../lib/preview06a/review.dart) |
| Tests | [phase06a_preview_test.dart](../test/phase06a_preview_test.dart) |
| Review package | This report, [Research.md](Phase06A/Research.md), [Existing_UI_Audit.md](Phase06A/Existing_UI_Audit.md), [Design_System.md](Phase06A/Design_System.md), [Navigation_and_forms.md](Phase06A/Navigation_and_forms.md), [starting-git-status.txt](Phase06A/starting-git-status.txt) and [rendered screenshots](Phase06A/screenshots/) |
| Project records | [DESIGN.md](DESIGN.md), [PROGRESS.md](PROGRESS.md), [TRACEABILITY.md](TRACEABILITY.md), [DECISIONS.md](DECISIONS.md), [RISKS.md](RISKS.md) and [CHANGELOG.md](CHANGELOG.md) |

No production route imports the preview. No new application dependency, schema, role, hosted configuration or production Home change was introduced in this phase. The working tree retains preceding development changes.

## 21. Remaining blockers

R1 remains an independently failing release gate for unauthorized community reads. R2 blocks managed academic file delivery. R3 retains identity and operator qualification. R4 device-storage and retention qualifications remain recorded in Phase 05. Android device input, Apple and Windows runtimes, real screen readers and usability review with Students and Alumni remain unverified here. The preview provides no evidence that the Phase 10 feed enforces audience permissions. [Risk register](RISKS.md)

## 22. Owner decisions and approval checklist

- [ ] Select Academic Journal, Campus Commons or Network Desk, or record specific requested changes.
- [ ] Review mobile and wide Home side by side. Confirm the five phone destinations, desktop sidebar, rail labels and placement of support content.
- [ ] Review Student and Alumni request summaries. Confirm chronology, membership filters and the place of announcements.
- [ ] Approve typography, palette, selected/focused states, target sizes and reduced-motion behavior for the next design iteration.
- [ ] Review the two form samples and all twelve recovery messages, including the distinction between local save and server publication.
- [ ] Record any required device, screen-reader or stakeholder qualification and identify its owner.
- [ ] Record the owner's name, date, chosen direction, amendments and explicit Phase 06B authorization in the decision register.

## 23. Recommended Phase 06B scope

Upon explicit owner approval, agree the first integration slice for shared tokens and one member shell, qualify its focus order and layouts on selected devices, and integrate approved components incrementally with existing real flows. Keep production identity, permissions, SQLite drafts and receipt handling in place. Real feed aggregation, academic file delivery, Admin redesign and the remaining modules belong to their approved domain phases. Phase 06B has not started.
