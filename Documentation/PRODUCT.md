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

## Phase 08.1 structured registration

F01 and F02 assemble an original admission cohort, a degree program CMS code and four ASCII digits into one permanent identity. [CMS-01 requirements amendment](Phase08A/CMS_Amendment.md)

## Phase 10 · Home and discovery

S07 combines General Campus, eligible joined groups and addressed notices. My communities selects joined, non-default groups. S09 searches active member profiles. Additional search categories open the existing community, resource and project destinations. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

Active Students and Alumni can publish confirmed academic documents with a department, degree program, semester, course offering and resource category. The form requires a title, description, file and permission to share. Academic year is optional. A report opens a case and preserves visibility. Owner deletion and an Admin restriction or removal stop new deliveries. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)

For owner review, Phase 11 interprets the SRS academic resource ceiling as decimal 10 MB, exactly 10,000,000 bytes inclusive across client, trusted validator and bucket.

## Phase 12 mentorship

Active Students request guidance from available Active Alumni using a managed category, subject, purpose and expected guidance. Both participants retain terminal history. Alumni can pause intake and select guidance topics. Acceptance enables communication subject to blocks and current account access.

## Phase 12B · 15 December 2026

The owner approved a maximum of three simultaneous Pending mentorship requests per Student and a 72-hour rejection cooldown for the same Student and Alumni. Subject, purpose and guidance retain the 200/2,000/2,000 bounds. [Decision and examples](Phase12B/Mentorship_Policy.md)

## Phase 13 project collaboration

Active Students and Alumni can publish a project, discover teams, apply for an advertised role, review their applications and collaborate in their current teams. F04 requires a managed project category, title, description, expected outcome, skills, roles, total team size and difficulty. F09 requires a preferred advertised role, skills, experience and motivation. Project deadlines, duration, supporting links and application portfolio links are optional. The creator occupies the first seat.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 14 · Private messaging

Active Students and Alumni can request a conversation with one introduction, review requests and message a previously accepted contact. Either party can block new contact and keep authorized history. The inbox and chat distinguish a committed send, a fetched message and an explicit read. Direct-message attachments have their own approved formats and limits. [Messaging contract](Phase14/Messaging_Acceptance.md) · [Files](Phase14/Message_File_Acceptance.md)
