# CampConnect design audit — 2 December 2026

## Reference and inspection limits

Source: user-supplied `CampConnect UI (1).fig`, exported 2026-12-02 06:54 UTC. Decoded the embedded Kiwi schema and Zstandard canvas without changing the source. 3 visible pages: Research & UI kit, Mobile, Web & Admin; one internal canvas stores variables. Inventoried all 3,336 nodes, 34 symbols, 19 variables, 99 screen/state frames plus the research board, and 575 nodes with prototype interactions. See `figma-inventory.json` for exact frame IDs, dimensions, tokens, components and links.

Reviewed layout reconstructions of all 100 top-level frames and their source layer data. These are locally reconstructed HTML previews, NOT native Figma exports: vector paths, nested instance auto-layout and text shaping are not faithfully rendered. No claim of native prototype playback, vector-icon parity or pixel-perfect sign-off. Live Figma/MCP remains unavailable. No tablet-specific frames exist; intermediate layouts must adapt between 390×844 and 1440×1024 references.

## Concise implementation audit

| Area | Current issue | Translation / reuse |
| --- | --- | --- |
| Theme | Teal/navy/background/muted values differ; repeated literals; Material defaults leak into inputs/buttons | Centralize original variables, Inter hierarchy, 10px controls, border-only cards; preserve Material semantics/focus |
| Authentication | Mobile brand embedded in centered form; desktop form too narrow; success painted red; no password visibility control | Figma brand header, 440px desktop form, bounded scroll on short displays, semantic feedback, visible password toggle |
| Workspace | Header spans sidebar; no tablet rail or discover links; web bottom padding is hardcoded | Sidebar alongside main header; compact member navigation, tablet rail, secondary actions; preserve five destinations |
| Home | Oversized promotional panel repeats generic copy; relevant tools buried in Explore | Figma restrained greeting, actual announcements, Mentorship/Resources/Projects shortcuts; no static demo content |
| Directory / mentorship | Explore starts directly on mentor list; modal profile has weak hierarchy; no general public profile endpoint | Reuse existing public messaging directory fields and role labels; separate people discovery from mentorship without exposing private account docs |
| Communities / resources / projects | Single stretched column; inconsistent headers, filters and action sizes | Content-driven responsive card grid, shared section heading and state patterns; preserve existing mutations and link-only resources |
| Discussion | Feed stretches full browser width; post composer is generic dialog | Bounded reading width, consistent author/content/actions hierarchy; retain ownership, join and moderation checks |
| Messages | Detached full-page chat on desktop, arbitrary bottom gap; role lookup already works | Focused mobile thread; bounded wide conversation composition; retain requests/blocking/read counters and contact roles |
| Profile | Bare about/skills section and generic edit dialog | Card-based profile identity and sections, explicit academic/professional information; no invented photo upload |
| Admin | Mobile access contradicts latest instruction; five-item shell hides Users/Announcements | Web-only UI guard; seven administrative destinations and shared styling; backend role checks unchanged |
| States | Plain text errors mixed with cards; all status pills green; few actionable retries | Semantic status tones, consistent accessible feedback/empty/loading components; do not claim offline persistence |

All ten Flutter source files and existing widget tests were reviewed. SRS v1.2 Appendix D and FR-077–083, FR-069/108 define responsive and platform behavior; latest user instruction restores Web-only administration, superseding the earlier mobile-admin request.

## Coverage and functional boundaries

- S01–S06: existing login/register/OTP/reset-request/status/profile-edit flows. Reset completion is Firebase-hosted; do not replace with an insecure local reset form.
- S07–S17: Home/Profile/Explore/Communities/discussion and mentorship exist. General directory can reuse limited public directory fields; full privacy-aware public profile discovery remains a separate functional gap.
- S18–S20: retain approved Google Drive sharing. Source Figma upload/download/file-size controls depend on deferred direct-upload backend.
- S21 Saved/downloads: absent persistence and download inventory; not represented as functional by adding dummy cards.
- S22–S30: projects/applications/team discussion/messages/requests/blocking exist. No private attachment backend.
- S31–S33: announcements/notifications/reports exist; keep real permitted destination links.
- S34: deletion request and profile-visibility backend absent. Existing logout/block/password recovery remain available.
- A01–A07: overview/users/community creation/announcements/reports/audit/alumni review exist. Community edit/archive, CMS release, extra moderation states remain gaps from the existing SRS audit.

## Design system and verification plan

Source palette: navy #16324F, teal #0F766E, background #F5F7FA, muted #627184, border #DFE5EB, tint #E8F4F1, danger #B42318/#FEF0EF, warning #8A5700/#FFF5DD. Spacing: 4/8/12/16/20/24/32. Inter regular/medium/semibold/bold. Controls: radius 10, touch targets at least 48; source desktop actions 44 may be enlarged for accessibility. Member sidebar 232; admin 240; desktop header 80; compact header 64. Desktop grids replace stretched mobile lists, while reading/forms remain bounded.

Validate analysis, existing tests, targeted responsive/role-gate tests, web build and browser flows using existing emulator demo data. Check 390/768/1440 widths, narrow 320 and enlarged text, keyboard focus, dialogs, role restrictions and existing mutations. Native device and production acceptance require separate verification. Record actual results rather than treating compilation as visual acceptance.


## Implemented revision

- Added a shared theme, authentication brand panel, adaptive member/admin shell, semantic feedback, loading components, natural-height grids and bounded reading/form layouts.
- Updated authentication, member Home/Profile/Communities/Explore, mentorship, resources, projects, discussions, messaging, notifications and administrative surfaces without replacing Firebase models or callable operations.
- Explore now offers a public people directory using the existing authorized messaging-directory projection. Names, roles and departments remain the only public fields; no private email/CMS records are queried.
- Desktop conversations retain a contact list beside the thread. Tablet navigation uses a rail; compact member navigation retains five destinations. Web administration has seven discoverable destinations and a compact drawer; native administration stops before fetching administrative records.
- Preserved Google Drive resource sharing, existing role badges, pending/blocked account controls, ownership checks and all existing backend integrations. No package dependency or backend/rules changes.

## Verification results — 2–3 December 2026

- `flutter analyze`: no issues.
- `flutter test`: all six tests passed, including 320/390/768/1440 shell sizes at 1.5 text scale, short desktop authentication, password visibility and native administration guard before Firebase access.
- `flutter build web --debug`: successful, including the Wasm dry run. The actual browser review uses the JavaScript build; this does not certify a deployed Wasm application.
- Chromium with local Auth/Firestore/Functions demo fixtures: real login validation, password visibility, sign-in and logout passed. A message sent through the existing callable appeared in the conversation and persisted on reopening; the profile Save action completed through `saveProfile`.
- Final Chromium sweep on 3 December passed member navigation at 390/768/1440 widths, directory/profile routes, mentorship/resources/projects, editor dialogs, conversations, all seven desktop admin destinations and pending/suspended accounts. No uncaught page errors or Flutter overflow/exception diagnostics were recorded. Admin counts were verified against local fixtures; the compact web administration drawer successfully opened the Users screen and closed after selection. Firestore listen cancellations during route changes/sign-out are expected.
- Visual review caught and corrected the wide conversation list appearing only during loading, its vertical alignment, and the Firebase web warning obscuring compact navigation. The emulator entry point now reserves warning space globally. Admin metrics use permitted account/report/community queries, and account-update rendering handles sign-out without null-user exceptions. This illustrates why build success alone was insufficient.

This revision is not full SRS completion. The deferred functionality listed above remains deferred. Physical Android/iOS devices, production Firebase, native Figma prototype playback and exact exported-render pixel comparisons were not tested. The visible Firebase emulator warning belongs only to local development. Production readiness still requires those acceptance checks and completion of the separate functional backlog.
