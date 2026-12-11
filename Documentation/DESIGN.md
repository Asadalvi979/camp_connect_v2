# Preliminary Flutter design contract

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
