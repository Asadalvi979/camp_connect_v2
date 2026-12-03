# SRS implementation audit — 29 November 2026

This is a code/requirements audit, not a production acceptance certificate. Implemented means the corresponding local/emulator workflow exists; native Android, production delivery, load, accessibility and recovery claims require separate validation. No completion percentage is inferred.

## Priority backlog

1. Release blockers: production Firebase/email setup, institutional identity verification decision, native Android tests, cache/logout privacy review, App Check/rate controls, and deployment/backup plan.
2. Remaining Must requirements: community management, full resource moderation states (subject to the approved link-only adaptation), CMS reservation release, offline SQLite drafts/fallback and review-outcome email.
3. UX completion: general profile discovery, avatar upload, privacy controls, richer directory/resource filters, final terms, accessibility and exact design comparison.
4. Optional later: FCM push, private communities, following and announcement comments.

## Approved changes to the original SRS

- Update 2 December: latest user instruction restores Web-only administration; native admin UI/data access is gated before building the workspace. The earlier mobile-admin decision is superseded.
- Senior students and approved alumni can mentor.
- Drive-link resources were explicitly approved before direct uploads.
- This increment adds announcements, access controls and identity/announcement alerts; account deletion and CMS release are not silently treated as done.

## Functional requirements

| ID | Status | Evidence / remaining work |
| --- | --- | --- |
| FR-001 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-002 | Partial | Numeric OTP works only in emulators; approved email delivery provider is not configured. |
| FR-003 | Partial | OTP/alumni gates exist; institutional validation of student records is not integrated. |
| FR-004 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-005 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-006 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-007 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-008 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-009 | Partial | Semester-based category follows user-approved rules; independent institutional validation is absent. |
| FR-010 | Superseded / withdrawn | Withdrawn into FR-074. |
| FR-084 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-085 | Partial | Status/reason and in-app updates exist; required email outcomes are not configured. |
| FR-086 | Partial | Queue exists; submission/wait-time presentation and review SLA tracking missing. |
| FR-087 | Pending | CMS reservation-release workflow not implemented. |
| FR-088 | Pending | Senior-to-alumni migration/personal-email re-verification not implemented. |
| FR-089 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-090 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-091 | Pending | Deletion-request and retention workflow not implemented. |
| FR-092 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-100 | Partial | Terms checkbox exists; final Terms/Guidelines content and navigation pending. |
| FR-011 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-012 | Pending | Avatar storage/upload pending. |
| FR-013 | Partial | Bio/skills and selected fields exist; full interests/links coverage needs completion. |
| FR-014 | Partial | Academic profile display exists; department data and institutional verification need review. |
| FR-015 | Partial | Professional profile fields exist; confirm all SRS attributes and alumni UX. |
| FR-016 | Partial | Mentor profiles are viewable; general member-profile discovery/visibility is incomplete. |
| FR-017 | Optional deferred | Not implemented in the current agreed MVP. |
| FR-093 | Partial | No member email/CMS exposure in existing directories; optional-field visibility controls missing. |
| FR-094 | Partial | Loaded messaging/mentor directories exist; student semester/department discovery incomplete. |
| FR-018 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-019 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-020 | Partial | Announcements now appear on Home; recent community activity feed needs completion. |
| FR-021 | Partial | Unread bell exists; member pending-request summary is not consolidated on Home. |
| FR-022 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-023 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-024 | Optional deferred | Not implemented in the current agreed MVP. |
| FR-025 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-026 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-027 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-028 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-029 | Partial | Admin creation exists; edit/archive/remove community workflows are missing. |
| FR-030 | Partial | Existing create actions are protected; remaining management workflows are absent. |
| FR-095 | Optional deferred | Not implemented in the current agreed MVP. |
| FR-096 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-031 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-032 | Partial | Search covers loaded mentors; dedicated company/industry/year filters are incomplete. |
| FR-033 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-034 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-035 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-036 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-037 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-038 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-097 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-098 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-039 | Approved adaptation | User approved Drive-link sharing as the first resource phase; direct uploads remain deferred. |
| FR-040 | Approved adaptation | Drive URL validation exists; file byte/type/size inspection is outside link-only scope. |
| FR-041 | Approved adaptation | Valid links publish immediately without pre-approval. |
| FR-042 | Partial | Loaded title/course/semester search exists; subject/category coverage and full-catalog search are limited. |
| FR-043 | Approved adaptation | Resources open externally in Drive; in-app download/access control is deferred. |
| FR-044 | Partial | Listing metadata exists; category and displayed upload date need completion. |
| FR-045 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-046 | Partial | Published/Removed only; Under Review and Restricted missing. |
| FR-047 | Partial | Dismiss/remove supported; restriction/approval state workflow missing. |
| FR-048 | Pending | Resource moderation outcome alerts pending. |
| FR-099 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-049 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-050 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-051 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-052 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-053 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-054 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-055 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-056 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-101 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-102 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-103 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-057 | Partial | Request authorization exists; explicit exclusion of admin-member hybrid accounts requires review. |
| FR-058 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-059 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-060 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-061 | Pending | Private chat file attachments pending. |
| FR-062 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-063 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-104 | Partial | Stable conversation pairs prevent duplicate requests; configurable global pending cap/cooldown missing. |
| FR-064 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-065 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-066 | Optional deferred | Not implemented in the current agreed MVP. |
| FR-067 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-068 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-105 | Optional deferred | Not implemented in the current agreed MVP. |
| FR-069 | Implemented (local UI) | Web-only admin UI restored on 2 December; backend custom-claim authorization unchanged. |
| FR-070 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-071 | Superseded / withdrawn | Withdrawn into FR-029. |
| FR-072 | Superseded / withdrawn | Withdrawn into FR-064. |
| FR-073 | Partial | Post/resource/project/reported-message moderation exists; comment reporting/moderation incomplete. |
| FR-074 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-075 | Partial | Implemented decisions are audited; CMS release and explicit private-project moderation workflows missing. |
| FR-076 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-106 | Implemented (local) | See module sources and emulator/browser validation below. |
| FR-107 | Partial | Open/Actioned/Dismissed exist; In Review and uniform resolution metadata incomplete. |
| FR-108 | Implemented (UI test) | Native admin receives web-direction screen; widget test verifies no Firebase data access. Native device validation remains pending. |
| FR-077 | Partial | Responsive member/admin web layouts tested; native Android parity still unverified. |
| FR-078 | Pending | No SQLite draft persistence implemented. |
| FR-079 | Pending | No local bookmark/download inventory implemented. |
| FR-080 | Partial | Loading/error/server confirmation exist; comprehensive offline/queued-state UX missing. |
| FR-081 | Partial | Sign-out exists; explicit UID-scoped SQLite cleanup and Firestore-cache clearance unverified. |
| FR-082 | Pending | No web SQLite capability detection/fallback implemented. |
| FR-083 | Partial | Stable IDs cover content, messages and admin saves; account control retry UX still needs end-to-end recovery review. |

## Non-functional requirements

| ID | Assessment |
| --- | --- |
| NFR-001 | No p95 latency benchmark. |
| NFR-002 | Firebase Auth manages passwords; no duplicate password store found. |
| NFR-003 | Rules/callables enforce existing workflows; production security review and institutional source remain. |
| NFR-004 | Participant/team privacy tested; broader local cache privacy remains open. |
| NFR-005 | Local emulators use HTTP; production HTTPS not deployed/tested. |
| NFR-006 | Shared theme and responsive layouts exist; this phase receives browser UX review, not full design sign-off. |
| NFR-007 | Common errors are handled; comprehensive offline/failure matrix not complete. |
| NFR-008 | Announcement fan-out is paginated; no 3,000-user/300-concurrent load test. |
| NFR-009 | Feature modules and tests exist; existing large workspace files could be split in a later refactor. |
| NFR-010 | Chrome widths tested; native Android/device/browser support matrix pending. |
| NFR-011 | Atomic identity/content/membership/admin operations tested; audit remaining edge cases before release. |
| NFR-012 | Direct uploads not present; Drive permissions remain external. |
| NFR-013 | OTP/mentorship limits exist; broad abuse limits and production login behavior need review. |
| NFR-014 | Existing admin mutations audited; unimplemented workflows remain. |
| NFR-015 | No deployed backup/recovery procedure or restore drill. |
| NFR-016 | Labels and responsive layouts reviewed; formal WCAG/text-scale/keyboard audit not complete. |
| NFR-017 | Lists use bounded pages; several searches apply only to loaded results. |
| NFR-018 | Pagination exists; image compression/download-size enforcement deferred with uploads. |
| NFR-019 | App Check not enabled. |
| NFR-020 | Password policy exists; configurable admin inactivity timeout missing. |
| NFR-021 | Current UI is English. |

## Evidence map

- Source of requirements: `Documentation/SRS/CampConnect_SRS_v1.2.docx`; logical model: `Documentation/ERD/CampConnect_ERD_v1.2.drawio`.
- Account/community/mentorship: `functions/index.js`, `lib/main.dart`, `lib/features/campus_workspace.dart`, `lib/features/mentorship.dart`.
- Messaging/resources/projects/notifications/administration: matching files under `functions/` and `lib/features/`; `firestore.rules` and `firestore.indexes.json`.
- Backend validation: `functions/test/accounts.cjs`, `projects.cjs`, `notifications.cjs`, `administration.cjs`.
- UI validation: Flutter analysis/widget tests/web build; scripted Chrome flows and inspected mobile/desktop screenshots described in milestone documents.
- Uploaded PDF designs informed shared colors/cards/layouts; exact Figma pixel matching is not certified by this audit.
