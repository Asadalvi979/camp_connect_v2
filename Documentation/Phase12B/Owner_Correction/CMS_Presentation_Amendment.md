# CMS-01a · Registration presentation

The owner approved this presentation correction on 15 December 2026 for S02, F01 and F02. It updates the Phase 08A CMS-01 presentation and the Phase 12B visual recommendation. FR-001, FR-003, FR-007, FR-092 and the original claim-release rules continue to govern registration. FR-004 retains email/password sign-in. FR-002 and FR-008 retain email verification. [CMS-01](../../Phase08A/CMS_Amendment.md) · [SRS v1.3](../../SRS/CampConnect_SRS_v1.3.docx)

1. Choose the original admission session from the managed catalog.
2. Choose a CMS-coded degree program. Its catalog parent supplies the required department. The degree menu can filter by department. A program change clears any semester tied to the previous program. A session change retains a compatible degree and semester.
3. Enter the four ASCII digits in the CMS ID field. The session code and the canonical program code form a read-only prefix in that field. For example, entering `0044` with the synthetic F24 and BSSE selections displays `F24-BSSE-0044`. A narrow field can wrap the editable suffix within the same outline. The form rejects non-ASCII digits and overlength edits. Short values receive a validation message.

Student registration still requires a valid semester. Alumni registration retains the graduation year, optional approved historical catalog, recorded academic details when applicable, and the application review process. A separate display of the full identifier has been removed.

The existing PostgreSQL writer reconstructs the identifier from authoritative session and program IDs, the program–department relationship and the exact four digits. Its consistency checks, cross-role atomic uniqueness, ownership history, graduation behavior and claim release rules remain authoritative. All 25 historical migration files match the preceding Phase 12B manifest. The examples in this review come from the disposable synthetic catalog. Institutional catalog approval remains open.
