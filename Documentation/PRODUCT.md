# CampConnect product baseline

**Baseline:** [CampConnect SRS v1.3](SRS/CampConnect_SRS_v1.3.docx), 10 December 2026. Exact path `Documentation/SRS/CampConnect_SRS_v1.3.docx`. SHA-256 `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. The owner designated v1.3 for development. Formal team, supervisor and institutional sign-off remain pending.

CampConnect connects current Students and verified Alumni of Riphah International University, Sahiwal. Active members discover people, discuss within authorized communities, seek or provide mentorship, share academic files, find project collaborators and communicate privately. Admins verify applicants, manage academic data and communities, publish announcements, moderate submitted reports and manage accounts on each supported platform.

## Acceptance boundary

- MVP includes every Must. Should items are planned unless formally deferred. Could items need a scope decision. Withdrawn identifiers stay in the register. [Requirement register](TRACEABILITY.md)
- Roles are Student, Alumni and trusted Admin. Semester is academic data. Student mailbox OTP on `@student.riphahsahiwal.edu.pk` and CMS reservation establish the agreed affiliation process. University records are unavailable for independent CMS ownership verification. Alumni use personal-email OTP plus Admin review.
- Mobile, native desktop and responsive web are product categories. Android is the initial mobile baseline. Exact desktop OSes, browsers and iOS inclusion await OI-04. English member and Admin experiences use mobile bottom navigation and wide sidebars.
- Home combines General Campus, eligible joined-community posts and eligible announcements, latest first. Shared actions require online confirmation. Academic files are private, validated PDF/DOCX/PPTX/XLSX up to 10,000,000 bytes each. Private chat and workspace contents are participant-scoped.
- Flutter/Dart and Supabase remain the application stack. PostgreSQL is authoritative. SQLite without Drift provides approved local persistence. Brevo delivers Supabase-generated authentication emails.

## Historical references

[SRS v1.2](SRS/CampConnect_SRS_v1.2.docx), the [v1.2 ERD](ERD/CampConnect_ERD_v1.2.drawio), [use cases](UseCases/), [sequence diagrams](../Design/SequenceDiagrams/) and [earlier Home UX guide](../output/pdf/CampConnect-UX-Guide.pdf) describe prior iterations. The [Phase 00 audit](CampConnect_Phase_00_Project_Audit.md) records implementation evidence at commit `3f635c607f5235803fb1e2ea0d2b34160430926f`. Files remain intact. Features such as scheduled sessions already have code but remain future scope in the SRS. They do not displace Must work.

Product changes need an owner decision recorded against the baseline. See [confirmed decisions and open issues](DECISIONS.md), [architecture](ARCHITECTURE.md) and [roadmap](ROADMAP.md).
