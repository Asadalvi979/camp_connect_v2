# CampConnect development instructions

## Authority and scope

Use the latest project-designated SRS baseline, currently [v1.3](Documentation/SRS/CampConnect_SRS_v1.3.docx). Apply this precedence in order: latest approved SRS, explicit project-owner decisions, approved architecture/design decisions, verified implementation, generic skill recommendations. See [decision status](Documentation/DECISIONS.md) for formal sign-off and unresolved institutional questions. Surface conflicts to the owner with the affected IDs. Historical files and passing legacy tests carry evidence of earlier behavior.

Read [progress](Documentation/PROGRESS.md), the [roadmap](Documentation/ROADMAP.md), relevant rows in [traceability](Documentation/TRACEABILITY.md), and the affected domain contract before implementing. Work on one approved phase. A roadmap entry or design proposal does not authorize implementation. Preserve user changes and untracked source documents.

## Engineering and evidence

- Prefer incremental changes, typed domain values, reusable Flutter components and focused tests. Justify new dependencies, navigation/state-management changes and schema transitions in the decision register.
- PostgreSQL owns shared data and permissions. Enforce authorization and RLS on every access path including Storage and Realtime. Keep service-role, database and SMTP secrets out of Flutter. Never hardcode production secrets or bypass authorization to make a feature work.
- Use the named disposable workspace from `tools/phase03.py` for local migrations, fixtures and service tests. Keep hosted link metadata and server credentials outside the Flutter build. Use mock or synthetic identities only in isolated fixtures. Production functionality must use the authorized real subsystem. Apply [private-content rules](Documentation/SECURITY.md) and [environment boundaries](Documentation/DEPLOYMENT.md).
- Preserve migration history. Use forward, reviewed changes with reconciliation and recovery evidence. Never silently edit historical migrations or execute destructive or production migrations without authorization.
- Preserve meaningful tests. Change an obsolete expectation with its SRS citation and a replacement assertion. Never weaken tests merely to pass or invent outcomes. State the environment, actual result and any untested boundary.
- On completion, update traceability, progress, risk status and decisions with evidence. Report blockers and limitations. Record significant baseline or contract changes in the changelog.

## Installed design and architecture skills

Read the relevant installed `SKILL.md` before matching work. Names below identify the collection responsibilities. The [Phase 00 assessment](Documentation/CampConnect_Phase_00_Project_Audit.md#5-installed-skills-assessment) gives the individual tools and limitations.

| Skill | CampConnect use |
|---|---|
| `ui-ux-pro-max` | Primary Flutter UI/UX and design-system reference. |
| `impeccable` | Native Flutter design audit, accessibility critique and polish. |
| `design-taste-frontend` | Transferable visual principles such as typography, alignment and plain copy. |
| `archify` and `archify-pr` | Architecture, entity relationships, workflows and material change diagrams grounded in source. |
| Emil Kowalski collection, including `emil-design-eng`, `gestures`, `review-animations` and `animation-performance` | Interaction quality, interruptibility, gesture behavior and motion review. Translate observations into Flutter semantics and measure on the supported target. |

Use the SRS for product choices. HTML/CSS/React, Expo, web hero layouts and DOM assumptions have no automatic application to Flutter. Third-party skill installation, updates and hooks require authorization.

## Production design governance

Use `lib/design/journal_tokens.dart` and `campusTheme()` for Academic Journal colors, borders, spacing, control targets, motion, widths and typography. Body and controls use Inter. Editorial headings use Liberation Serif. Preserve the aspect of the campus crest. Keep Student and Alumni in the identity-gated CampusShell. Use five compact destinations below 680, a rail through 1119 and a labelled sidebar from 1120. At 1280 consider a Home support column when content and text scale fit. Keep Admin separate. Preview entry points and samples belong to design history.

Use CommunityPostCard and PostPhotoCarousel for compatible authorized surfaces. Keep upload order, contained images, manual paging and scoped keyboard controls. Qualify private image delivery against R1 before extending it. Route completed and failed operations through DraftEditor and trusted receipts. Reuse the existing theme and Material control variants, retain 48-pixel action targets, and verify keyboard, 200% text, reduced motion, mobile and wide layouts when changing these components. [Design system](Documentation/DESIGN.md)
