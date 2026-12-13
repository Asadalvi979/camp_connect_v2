# CampConnect Phase 07 completion report

**Authentication, account management, profiles and privacy · 12 December 2026**

## 1. Executive summary

CampConnect now supports Appendix F registration for Students and Alumni, personal profile editing, enforced visibility preferences, private verification evidence, account settings and reviewed graduation on the original Auth UUID. The production Flutter entry uses the Academic Journal design system. The strongest local evidence is a signup-to-review journey through real Supabase Auth, Mailpit, PostgreSQL, Edge, REST and private Storage.

**The local implementation is ready for owner review.** Production acceptance remains blocked by R1, institutional policies, privileged session controls, live email qualification and outstanding device tests. Only synthetic identities and named local services were used. The engineering changes are uncommitted.

Final checks passed 104 Flutter tests, 17 embedded backend tests, 11 Chrome SQLite checks and seven new real-service account groups. Android, Linux and Web debug builds succeeded. The screenshot set contains 42 production-entry captures.

## 2. Starting repository and test baseline

Started on `main` at `c01d3bb72054c6c0f8ec11ec0e975ed85b8020b6`. The index was empty. The initial short status contained 31 entries, including seven untracked entries for Phase 06B. Existing tracked changes and both earlier design previews were retained. The SRS file at `Documentation/SRS/CampConnect_SRS_v1.3.docx` matched the designated SHA-256, `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`.

**Passed before changes.** Locked offline dependency resolution, clean Flutter analysis, 99 Flutter tests, 14 embedded backend test files, 9 real identity checks and 17 receipt checks. The latter two ran on `campconnect-p03-bf9d162aaba9d5a6`. The 99 include historical UI previews.

## 3. Implemented authentication architecture

Supabase Auth issues tokens and verifies mailbox challenges. The Auth database trigger calls the existing registration authority. PostgreSQL owns the role, state, claim, reviewer, revision, epoch and revocation cutoff. The Flutter account flow resolves this state before constructing a workspace. Administrators retain a distinct route and authorization path. New profile, evidence and request actions use the existing serializable dispatch on the server.

Study the activation path in the [account access diagram](Phase07/account-access.html). The executable boundaries are in `lib/main.dart`, `lib/features/identity_gate.dart`, `supabase/functions/campus/database.mjs` and the forward migrations listed in §18.

## 4. Student registration

F01 collects full name, recorded CMS ID, university email, department, degree program, current semester, password, confirmation and consent. The exact domain is checked in Flutter and independently in PostgreSQL using the authenticated address. The CMS ledger retains its transactional uniqueness, case-collision index and controlled release history. Signup creates a pending identity and claim. Confirmation advances an eligible Student to Active.

**Resolved discrepancy.** The previous composer imposed a term/course/four-digit CMS pattern that the institution had not approved. The form now accepts the recorded identifier subject to safe length and character checks. `ProvisionalAcademicCatalog` accepts existing academic labels and retains the existing 1–8 semester range. Program/semester compatibility, CMS format and institutional assurance remain open. A successful OTP verifies mailbox access.

## 5. Alumni registration and review

F02 requires a personal email, department, degree and four-digit graduation year alongside name, CMS ID, password confirmation and consent. Verified Alumni enter Pending Admin Review. Real tests exercised applicant isolation, reviewer assignment, correction, approval, rejection, reopening and reservation release across the Phase 04 and Phase 07 suites. Synthetic approval establishes the behavior of the workflow. Authenticity of real institutional records requires a separate verification policy.

## 6. OTP implementation and actual policy enforcement

S03 has a single logical numeric input with digit filtering, paste, autofill, masking of the destination, resend feedback and a countdown. GoTrue enforces six digits, a five-minute validity window and the immediate resend cooldown in the tested configuration. A real replacement challenge succeeded after the wait and the superseded challenge failed. The application gives one combined invalid-or-expired message because the service can report the same error for both.

**Blocked.** The proposed five incorrect attempts per individual challenge is unqualified. Neither a Flutter counter nor a general Auth request quota establishes that property. Release requires an Auth-side or universally enforced verification boundary, operator configuration review, and independent checks across supported verification paths. OTP values are absent from application logs, SQLite and this report.

## 7. Password login, recovery and change

S01 has a centered email/password form, visibility control, duplicate-submit guard and safe sign-in failure feedback. S05 supports a fresh request and re-entry with a previously received six-digit code. Password and confirmation must match. Recovery binds the Auth result to the current UID and address, handles a password-recovery event, and signs out after a successful reset. Restarting the form requires re-entering the mailbox and code. Secret form values are ephemeral.

S34 reauthenticates the entered current password with a temporary client against the same Supabase Auth service, compares both UIDs, updates the password, then closes that temporary session. The main Flutter session retains its account-owned work. Local Auth tests demonstrated an invalid credential denial, replacement, old-password denial, expired and replayed recovery denial, and a successful same-UID reset. Recovery uses numeric codes in the candidate templates. Universal/app links, resumed OS callbacks and invalidation timing of every other device's already-issued access token remain unqualified.

## 8. Account-status experience

| Authoritative state | Permitted user experience |
|---|---|
| Pending Email Verification | Enter the mailbox code, request another when eligible, or return to login. |
| Pending Admin Review | Inspect own status, history and authorized case material. |
| Needs Information | Read the reviewer’s reason and instructions, attach the requested development fixture and correct the named fields. |
| Active | Enter the member shell or the separate Admin workspace according to canonical role. |
| Rejected | Read the decision. A reviewer must reopen the case or release the claim. |
| Suspended / Deactivated | Read permitted account status and sign out. Existing protected workspaces lose access. |

The gate observes the account and epoch, removes pushed protected routes on change, and retains existing SQLite generation fencing. A prior authenticated session does not establish present member eligibility.

## 9. Evidence storage and reviewer access

A private file reference binds a generated object path to owner UID, kind, identity revision and replacement history. A case can request an exact, nonpersonal test fixture. The trusted backend validates its bytes and the current request before accepting it. Real documents are blocked pending approved types, limits and retention. The 10 MB academic resource rule has no role in this workflow.

Every read goes through `readIdentityFile` and `authorize_file_read`. The service rechecks current session, role, owner state, active reference and case assignment before returning bytes. There are no public or signed URLs in the client. Direct authenticated Storage reads are restricted. Real tests covered applicant and assigned reviewer access, unassigned Admin, member and anonymous denial, replacement and access after a case closes. The UI exposes in-progress, retry and authorized viewing states.

## 10. Needs Information workflow

A07 selects degree, graduation year, or both, records an applicant-facing reason and instructions, and can request the development attachment. S04 renders only the selected correction fields. A revision-matched resubmission with required evidence returns the case to Pending Admin Review. The transition, its event, its notification and the review-mail entry share the backend transaction where applicable. Stale revisions and protected-field changes were denied in local service tests.

History exposes action, status, version and time. Internal approval and fraud references stay in the private event/claim ledgers. Earlier cases that predate structured instructions retain their recorded reason. Real-document collection remains blocked.

## 11. Student-to-Alumni transition

A Student requests graduation review using a personal address. An active administrator records a graduation year and verification reference. Approval alone leaves the account a Student. Secure GoTrue email change requires confirmation of both mailboxes. The database matches the approved address, member epoch, reviewer identity and reviewer epoch before assigning Alumni on the original UUID. Other mailbox changes retain the existing protection. Role change fences the former session.

**Passed locally.** The original UID and CMS claim survived. The first confirmation left the role unchanged. After the second confirmation, a fresh login showed the reviewed year and Alumni role, and the former member token was denied. The migration rehearsal separately retained nine relationship and audit records. A real graduation case and institutional evidence review remain blocked.

## 12. Profile implementation

| Fields | Write and read contract |
|---|---|
| UID, CMS ID, verified email, role, status, reviewer, epoch | Protected identity. Owner access and scoped administrative access only. Ordinary profile editing rejects authority fields. |
| Full name, department, degree, Student semester | Validated editable profile fields. Labels are preserved pending an approved academic catalog. |
| Alumni graduation year | Captured on registration and corrected through review. Graduation approval supplies the year for a transitioning Student. |
| Alumni job title, company, industry | Editable professional fields. |
| Biography, interests, skills, HTTPS links | Optional. Bio and links have distinct visibility preferences. Skills/interests are text entries. |
| Photo | Independent, authenticated upload and read contract described in §13. |

S06 retains in-memory input on transport failure and checks HTTPS links and field lengths. S08 reads the owner's full profile. S10 reads the current allowed member projection. The contact panel uses the existing participant and block contract. Mentorship availability/lifecycle remains with Phase 12. Separate optional contact publication, richer structured skill selectors, and the catalog remain incomplete.

## 13. Profile photo security

The existing file selector accepts a single selected portrait for preview. The Flutter decoder reads actual image content, preserves aspect within a square and sends 128 × 128 RGBA pixels. The server requires a canonical encoding of exactly that pixel buffer, builds a fresh PNG and omits source metadata. The existing 5 MiB source-image picker limit, the square resolution and the private bucket's 128 KiB object ceiling are provisional engineering limits.

Replacing/removing a photo compares the current reference and uses a fresh owner-scoped path. A successful transaction retires the prior reference. Best-effort cleanup deletes bytes through Storage. An interrupted, unreferenced write becomes eligible for cleanup after one hour. Real tests observed normalized PNG content, ownership denial, old-reference denial and physical removal from the object catalog. Production needs scheduled cleanup independent of future uploads and approved retention; previously delivered bytes cannot be recalled.

## 14. Privacy preferences and settings

S34 controls biography and professional-link visibility. The private source keeps the owner’s full values; member-facing account, profile and contact projections receive only the permitted values. Revision checks prevent silent overwrites. Tests verified the change through actual REST reads as a different member. Email and CMS ID are excluded from ordinary member projections.

Settings also exposes own blocks/unblock, authenticated password change, logout, graduation review and deletion requests. Retried deletion requests produce one pending record without removing the UID or shared content. Retention, administrator processing and eventual erasure remain policy and operational gates.

## 15. Admin verification integration

A07 uses a minimal unassigned queue and an assigned applicant detail. It supports taking a review, requesting named corrections, restricted evidence viewing, approval, rejection, history, stale-decision handling and graduation review. New applications show the submission date and elapsed calendar days. The proposed three-working-day target requires a campus calendar and approval. Account verification grants no general access to private conversations or project discussions.

## 16. Session and inactivity controls

PostgreSQL, Edge, Storage delivery and the gate check current account entitlement. Prior regressions cover stale tokens, suspended/deactivated accounts, lost Admin entitlement, private route invalidation and outgoing-owner SQLite cleanup. Phase 07 additionally tested revocation of the Student session after graduation. The production gate and member/admin routing remain separate.

**Blocked.** The proposed 15-minute privileged inactivity rule needs a trusted policy with coverage across REST, Edge, Storage and privileged commands. Current-state fencing does not measure inactivity. Release also requires approved operator recovery and supported-device qualification.

## 17. Local Mailpit results and Brevo staging plan

**Passed locally.** Student and Alumni signup mail, correct/incorrect/expired numeric verification, resend cooldown and replacement, recovery, and secure email change reached the guarded Mailpit environment. Decision notifications are transactionally queued. The local consumer delivered six final-stack notifications. On a separate local run nine notices were captured and a second drain delivered zero. Delivery is at least once across an ambiguous transport acknowledgement.

**Blocked for staging.** Obtain the institution's sender identity, DNS authorization, staging Supabase project, a restricted Brevo SMTP credential, and a list of approved test inboxes. Authenticate the sending domain, configure the Brevo-supplied DKIM records and check DMARC alignment. Review SPF for the actual sending infrastructure and avoid publishing competing SPF records. Confirm the sender in Brevo and test the visible From identity. [Brevo domain authentication](https://help.brevo.com/hc/en-us/articles/12163873383186-Authenticate-your-domain-with-Brevo-Brevo-code-DKIM-DMARC)

Configure custom SMTP on the **server** using the Brevo relay, TLS port, SMTP login and a dedicated SMTP key. Store and rotate the credential in the authorized server secret store. Apply the reviewed confirmation, recovery and email-change templates. Validate Auth per-user and project rate limits against Brevo quotas. Use separate staging secrets and an explicit callback allowlist. [Brevo Supabase integration](https://developers.brevo.com/docs/supabase-smtp-integration) · [Supabase SMTP](https://supabase.com/docs/guides/auth/auth-smtp) · [Auth email templates](https://supabase.com/docs/guides/auth/auth-email-templates) · [Auth rate limits](https://supabase.com/docs/guides/auth/rate-limits)

Exercise signup, resend, recovery, both change notifications and review decisions on approved staging inboxes. Inspect delivery, delay, spam placement, bounce/suppression handling and sender alignment. Add bounded retries, delivery monitoring and support procedures for the review-mail worker. The local worker targets Mailpit only. Hosted credentials, configuration, external email and deliverability were outside this authorization.

## 18. Database migrations and reconciliation

| Forward migration | Effect |
|---|---|
| `202612120001_account_management.sql` | Adds the five private tables, bucket, registration checks, profile projection update, mail queue, and graduation transition. |
| `202612120002_case_reference.sql` | Separates the displayed release reason from the internal reference in the authoritative record and reconciles previous release projections. |
| `202612120003_private_file_delivery.sql` | Restricts direct authenticated Storage reads and adds the per-viewer authorization function for trusted delivery. |

**Passed.** The final empty stack reconstructed through all migrations. A separate legacy stack rehearsed the pre-cutover rollback and committed mapping, retained three mapped UUIDs, held four unresolved cases, preserved nine relationship/audit records and an acknowledged write. The existing migration history remained intact. See [migration guidance](MIGRATION.md). A migration candidate initially caused a 403 on CMS release. The forward fix restored the existing guarantee, and all nine real identity checks passed.

## 19. Responsive and accessibility evidence

Actual Flutter Web production-entry captures cover compact and desktop layouts; the public flow includes a 320-pixel compact view, a 768-pixel tablet view and an enlarged-text login. Production controls inherit the shared theme. Registration and recovery work with a single logical field per value, visible error text and keyboard input. Flutter tests include 200% registration, invalid profile links and password confirmation. The historical responsive and reduced-motion checks remain in the full suite.

Rendered inspection found a duplicate portrait on profiles and misleading fallback text for a rejected legacy account. The profile header now renders a single portrait and the status copy follows the decision. Flutter Web mobile emulation does not qualify physical touch hardware, IME insets or native assistive technology. VoiceOver, TalkBack, Windows screen readers, physical accessibility testing and formal compliance remain **Not Run**.

## 20. Actual Flutter and backend test results

See the [verification record](Phase07/Verification.md) for counts, exit codes, intermediate failures and platforms. Embedded tests use PostgreSQL through PGlite with Auth/transport stand-ins. The real service suites run against Supabase and Mailpit. Historical previews are included only in the total Flutter regression count. The independent R1 assertion is reported separately from passing application suites.

## 21. Screen adoption and requirement status

Scope derives from v1.3 §§3.1–3.2, the linked account/admin/security requirements, BR-001–005, 014, 016, 017, 019 and 020, UC-01–03, 17, 18, 20 and the blocking portion of UC-23, Appendix D and forms F01–F03/F13. A01–A04 and the related session/role coverage remain subject to platform and institutional gates.

| SRS IDs and priority | Screens | Local evidence and remaining status |
|---|---|---|
| FR-001–003, 007, 092, 100 · Must | S02–04 | Real Student and Alumni signup, mailbox verification, race-safe reservation, exact Student domain, consent and active/limited routing. FR-003/092 partial pending institutional CMS rules; legal consent text is provisional. |
| FR-004–006, 009 · Must | S01, S04, S05, S34 | Password login/reset, logout, role/status routing and cleanup exercised locally. Release-device qualification remains open. |
| FR-008 · Must | S03 | Actual cooldown, expiry, replacement and invalid-code checks passed. Per-challenge attempt cap blocked. |
| FR-010 · Withdrawn | Admin | Superseded by FR-074 in the SRS. |
| FR-084, 085, 087–090, 109 · Must | S04, A07, S34 | Versioned review, release, private fixture, secure graduation and separated Admin provisioning tested. FR-085 production mail and FR-109 real-document collection remain blocked. |
| FR-086, 091 · Should | A07, S34 | Calendar waiting time and deletion request implemented. Working-day SLA, final disposition and retention await policy. |
| FR-011, 014–016 · Must; FR-012, 013, 093 · Should | S06, S08, S10, S34 | Role-specific editing, real file tests, projection privacy and protected-field denial. Optional contact details, catalog and full device qualification remain open. |
| FR-017 · Could; FR-094 · Must | S08, S10, Explore | Following deferred. Full server-side Student discovery belongs to Phase 10. |
| FR-062, 067–070, 074–075, 106, 108 | S04, S10, S34, A07 | Own blocks, in-app notices, audit, permissioned review and role-aware navigation covered to the extent described here. Full messaging and administrative suites retain their phase ownership. |
| FR-082, 083, 120 · Must | Account shell and applicable forms | SQLite fallback, generation fencing and trusted receipts regression-tested. Only F01–03/F13 fall within this phase's form work. |

NFR-002–004, 006–007, 009–014, 016, 018–021 apply in part. No measured campus-load target, production HTTPS configuration, institutional security approval or whole-app accessibility compliance is asserted.

## 22. Platform build and runtime results

Android debug APK, native Linux debug bundle and local Web debug output are listed in the [verification record](Phase07/Verification.md). Browser checks used Chrome and a loopback-bound Flutter production entry. A build is compile evidence. Physical Android, iOS, macOS and Windows runtime qualification, cross-device callbacks and native screen-reader checks remain open. Account administration continues to use the same role gate on supported client platforms.

## 23. Screenshot paths

[Production screenshots](Phase07/screenshots/) use synthetic test accounts. Files use the workflow name followed by `-mobile.png` or `-desktop.png`. The verification record lists names and actual capture outcomes. Representative views include [login](Phase07/screenshots/login-mobile.png), [Needs Information](Phase07/screenshots/needs-information-desktop.png), [restricted evidence](Phase07/screenshots/secure-evidence-mobile.png) and [privacy settings](Phase07/screenshots/settings-privacy-desktop.png).

## 24. Changed files and executed commands

The [verification record](Phase07/Verification.md) lists commands and grouped changed paths. Production work is in the existing Auth flow, the account backend, additive migrations and scoped account/profile/review widgets. Each historical fixture change has a replacement assertion for the SRS requirement. See the [traceability register](TRACEABILITY.md) and [decisions](DECISIONS.md).

## 25. R1–R4 risk disposition

| Risk | Disposition |
|---|---|
| R1 · P0 | **Failed, open.** The independent FR-111 community privacy assertion still fails. No release clearance or broader community-media adoption. |
| R2 · P0 | **Deferred, open.** Academic resource authorization, file validation and migration belong to Phase 11. |
| R3 · P0 | **Partially qualified, open.** Canonical identity, native-eligible routing, recovery, reviewer access and graduation gained evidence. OTP attempts, trusted Admin inactivity, operator policy and target-device qualification remain open. |
| R4 · P1 | **Open.** Linux/Chrome persistence, account fencing and receipts have regression evidence. Remaining target-device isolation and recovery require qualification. |

## 26. Remaining decisions and blockers

**Blocked.** Institutional CMS format and assurance, authoritative academic catalog, approved consent text, crest authorization, accepted evidence types/size/retention, deletion policy, production delivery authorization, trusted OTP-attempt limits and Admin inactivity policy.

**Deferred.** Academic catalog management, full directory filters, mentorship lifecycle, messaging extensions, full Admin workspace and independently scheduled production workers.

**Not Run.** External Brevo delivery, production database migration, physical device journeys, iOS/Windows/macOS builds, production load tests, external accessibility certification and real applicant verification.

## 27. Recommended Phase 08 scope

After owner review, establish authoritative departments, degree programs and semester compatibility; assign catalog ownership; reconcile existing free-text values without discarding historical labels; test deactivation and registration lookup on the named disposable stack. Phase 08 implementation requires separate authorization.
