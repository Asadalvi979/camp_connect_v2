# Preliminary Flutter design contract

## Private conversations on wide and compact screens

Use the shell’s available content width and scaled type to decide when the inbox and conversation fit side by side. Keep the reading area and composer within 720 logical pixels. Keep the participant header above the conversation. Message actions have dedicated targets beside the bubble. Notification counts occupy space inside the button. [Visual review](Phase14A/Visual_Review.md)


## Approved production system · Phase 06B

The production tokens live in [JournalTokens](../lib/design/journal_tokens.dart) and [campusTheme](../lib/design/campus_theme.dart). Primary #173A4A, accent #A66D2A, paper #F7F7F2, white surfaces, ink #192F39, selected navigation #2C4D59, sidebar #153544, muted #53656A, boundary #73827F, focus #966016 and divider #D8DED9. Success #246749, warning #784F13, error #A13831. Serif headings and Inter body. The crest uses contained rendering. Branding approval remains open.

Use level surfaces, 7-pixel controls, 10-pixel cards, 8-pixel gaps, 16-pixel mobile insets and 24-pixel sections. Theme buttons and icon buttons reserve at least 48 pixels. Forms use labelled, growing inputs and inline validation. Restrict the reading area to 790 and workspace to 1160 where compatible. Navigation changes at 680 and 1120. A second Home column requires 1280 and sufficient local space. Carousel page settling takes 180 ms with ease-out cubic and jumps for reduced motion. Gallery focus returns to the originating image. [Component inventory and boundaries](CampConnect_Phase_06B_Completion_Report.md)


## Phase 06A.1 · refinement under review

Academic Journal now has a denser member Home, a contained institutional crest, a dedicated F04 page and an adaptive F07 composer. The isolated review package explains layout, fields, ownership controls and receipt language. Owner approval is pending. [Phase 06A.1 refinement report](CampConnect_Phase_06A_Refinement_Report.md)


## Phase 06A candidate · awaiting owner approval

Academic Journal keeps the existing Inter and Liberation Serif families, proposes a common member shell and gives the authorized campus feed priority. Student and Alumni examples, three alternative boards, token measurements and recovery language are available in an isolated Flutter entry. The production design contract and formal adoption decision remain with the owner. [Phase 06A report](CampConnect_Phase_06A_Completion_Report.md)


**State:** preliminary engineering/design contract. The owner approved the product direction. Final palette, fonts, breakpoints, component variants and Home preview await Phase 06 review. [Screen and form inventory](SCREENS.md)

CampConnect is an English-language campus service. The interface should feel modern, classic, professional, clean and minimal. Prioritize reading discussions, responding to requests, identifying permission boundaries and completing academic forms. Use authentic campus imagery only where it helps the task. Admin queues need density, legible evidence and deliberate decisions.

| Concern | Contract | Existing evidence and Phase 06 review |
|---|---|---|
| Navigation | Phone member destinations are Home, Communities, Explore, Messages and Profile. Wide desktop/web uses a persistent sidebar. Admin uses its own adaptive shell on all supported platforms. Keep secondary destinations labelled, back navigation predictable, and restored/deep links authorized. | [Shell](../lib/design/campus_shell.dart) already contains bottom/rail/sidebar variants. Home takes a separate masthead branch. Existing 700/1100 logical-pixel thresholds are observations. Review actual content widths before adopting breakpoints. |
| Home | Make the authorized latest-first hybrid feed and eligible announcements legible. Keep requests, shortcuts and notifications easy to reach. | Current [Home](../lib/features/member_home.dart) emphasizes sessions and grouped activity. Review phone/wide Home together before applying a design broadly. |
| Type, color and spacing | Use a small reusable type hierarchy, semantic foreground/background pairs, consistent edges and spacing and one icon family. Distinguish action/state through text or shape as well as color. | [Theme](../lib/design/campus_theme.dart) and [Home style](../lib/design/member_home_style.dart) use Material 3, Inter and Liberation Serif with navy/gold. Selected token contrast was checked in Phase 00. Verify variants, contrast in context and text scaling. |
| Interaction | At least 48 × 48 logical-pixel touch targets, visible keyboard focus, logical traversal, meaningful labels and accessible validation announcements. Use tooltips or persistent labels for unfamiliar icons. | Shared buttons request 48-pixel height. A moderation override requests 44. Measure actual hit regions, focus return and screen-reader order on supported clients. |
| Components | Reuse shell, notices, loading/empty states, form inputs, profile header, cards, image gallery and status components where appropriate. | [Shared components](../lib/features/ui_components.dart) reduce repeated patterns. Audit variants at narrow, tablet and wide sizes, including large text and long values. |
| Forms | Label required fields. Validate as soon as actionable, retain values on failure, focus the first invalid field. Preview posts/resources/projects/announcements, expose upload progress, preserve authorized drafts and confirm destructive operations. | Existing community/project/resource/announcement editors contain preview patterns. The resource preview is metadata-only. Use F01–F16 for field and role coverage. |
| Motion | Use brief, interruptible transitions to explain state or navigation. Provide reduced-motion alternatives and immediate authoritative feedback after confirmation. | Home/loading include reduced-motion handling. Gallery navigation uses a fixed animation. Verify interrupted gestures, keyboard navigation and reduced motion. |

## State vocabulary

| State | What the user sees and can do |
|---|---|
| Loading / empty | Announce progress; show actionable empty guidance only after an authorized query finishes. |
| Offline / local draft | Identify device-only saved work or volatile unsaved work. Explain which actions need connectivity. |
| Pending / confirmed | Show submission progress, prevent duplicate taps, distinguish server acknowledgement from local save. |
| Validation / failure | Attach actionable errors to fields, keep input, expose safe retry. |
| Denied / blocked / restricted | Give a concise reason appropriate to the viewer and a safe destination. Hide private titles, previews, names and counts that might reveal the target. |
| Deleted / unavailable | Show a tombstone or missing-file state as applicable. Preserve submitted report evidence separately. |
| Irreversible action | Identify target and consequence, require deliberate confirmation and a reason when policy calls for one. |

UI UX Pro Max is the primary Flutter reference. Impeccable supports native audits, Taste supplies visual principles, and Emil skills inform gesture/motion quality. [Agent responsibilities](../AGENTS.md) · [Acceptance plan](TESTING.md)

## Phase 07 account workflows

Authentication uses a centered, scrollable Academic Journal form on compact and wide screens. S03 uses a single pasteable numeric field, destination masking and a resend countdown. S06 previews a portrait before upload. S34 explains the audience next to each visibility switch. The production routes inherit Inter, Liberation Serif, Material focus and control sizing from `campusTheme()`. The default crest retains its existing aspect and approval dependency. See the [rendered evidence](Phase07/screenshots/) and [Phase 07 report](CampConnect_Phase_07_Completion_Report.md).

## Phase 08 academic management

S02 groups personal, academic and security controls and presents the two versioned provisional consent notices. S06 uses a constrained profile, role-specific section cards and adjacent edit/settings actions. Profile editing keeps academic display separate from a reviewed change request. Searchable selectors support parent changes, paging, inactive history and retry. A08 keeps lifecycle controls beside their records on wide screens and below the record on narrow screens. Desktop navigation uses compact spacing and 48-pixel targets. [Rendered evidence](Phase08/screenshots/)

## Phase 08.1 structured registration

On wide screens registration places degree program and admission cohort side by side; compact widths and large text stack them. A numeric field accepts four ASCII digits and a read-only live preview retains leading zeros. The private owner profile shows the recorded CMS identity below its actions. Empty catalog searches offer Clear filters. [CMS-01 requirements amendment](Phase08A/CMS_Amendment.md)

## Phase 09 community evidence

Community discussion reuses the Academic Journal shells, contained-image carousel, scoped arrow keys and full-screen gallery. Rendered evidence records desktop and compact Web separately. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

F06 shows approved artwork with a contained aspect ratio and a semantic label. The F07 picker, composer preview and post card share the category label.

## Phase 10 · Home and discovery

Home follows the approved 06A.1 reading order. The date, Campus feed heading, compact composer and filters precede a bounded, lazy feed. At wide widths an adjacent column shows actual campus information. Compact users can open the overview above the feed. Post cards and their contained, manually paged galleries are shared with discussion. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

The resource library, details, editor and device inventory use the Academic Journal theme and existing shell. Course and category selection reuses the central catalog picker. The upload form is a full page with four field groups. File selection and progress have text equivalents. Web PDF controls include page navigation, zoom, page text and an exit through the enclosing Flutter route. Native clients offer an authorized export to a local document reader. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)

The academic library uses bounded content, scrollable collection tabs, a collapsed filter panel with an active count and adaptive selector columns. The form groups details, academic information, document selection and sharing consent. Native and browser qualification are tracked separately.

## Phase 12 mentorship

S15 uses a single form with a selected mentor, managed category, subject, purpose and expected guidance. S16/S17 use Pending, Active, Completed and History groups with role-specific decisions and a shared detail view. Mentor cards use initials and visible availability. Labels and confirmations carry the interaction feedback. See the Phase 12 screenshot index for the exercised widths and roles.

## Phase 12B · 15 December 2026

The public authentication shell uses the existing campus crest, photograph, Inter controls and Liberation Serif headings. At 960 logical pixels with sufficient height and text space the brand and form share the width 42/58. Compact views place the crest and form in one scroll area. Mentor cards group professional identity, permitted profile fields, availability and relationship actions. A wide shell switches to the labelled-by-tooltip compact rail above 150% equivalent text scaling. [Rendered assessment](Phase12B/Authentication_UI_Audit.md)

## Phase 12B.1 · Public authentication

S01 uses a centered 448-logical-pixel form with the existing crest and wordmark. S02 pairs short fields on wide screens, adapts to one column on mobile, and renders the read-only prefix and editable suffix inside a single CMS field. The public academic menus reuse permitted options for the current form, distinguish loading, empty, search and failure states, and offer Retry. [Owner visual checkpoint](Phase12B/Owner_Correction/Visual_Review.md)

## Phase 13 project collaboration

Project discovery uses the existing sidebar, rail or bottom navigation, an adaptive card grid, text search and expandable filters. Cards pair a numeric seat count with a capacity indicator and a written recruitment state. The F04 review presents the submitted fields before publication. Team discussion keeps a single attachment control beside the composer. The screenshot index identifies the views actually inspected and the remaining accessibility boundaries.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 12C registration dropdowns

S02 uses a white, field-width overlay for admission session, degree program and Student semester. Tapping an option immediately updates its field. The overlay starts two logical pixels below the control and grows to a maximum of 264 logical pixels. When the viewport or keyboard leaves insufficient room below it, the menu can use the space above. Selected rows show a check mark. Long catalogs provide inline search. Multiple departments can be filtered within the degree menu. [Visual evidence](Phase12C/Screenshot_Index.md)

## Project collaboration · Phase 13A

Compact layouts use horizontally scrollable Explore and project scopes. Directory cards lead with identity, role and skill details and show capacity as text. Managed category menus share the registration anchor. Structured terms support keyboard entry and individual edits. Project detail separates consequential actions. Discussion places a labelled composer below the dated thread and exposes authorized attachment type and size. [Current project surfaces](Phase13A/Visual_Review.md)

## Phase 14 · Private messaging

The Messages destination uses Academic Journal controls and typography. On wide screens the inbox sits beside the thread. On compact screens a conversation opens as a dedicated route. Message actions use a contextual menu, the composer keeps attachment selection beside text and send, and state labels distinguish Sent, Delivered and Read. [Rendered evidence](Phase14/Screenshot_Index.md)
