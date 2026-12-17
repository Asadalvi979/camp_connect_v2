# Authentication and mentorship UI audit

**Owner amendment.** The photograph and split-panel design reviewed below belong to the previous build. The current visual review covers the centered authentication shell, the registration catalog and the combined CMS field. [Phase 12B.1 visual review](Owner_Correction/Visual_Review.md)

## Approved screen contract

| Screen | Required behavior |
|---|---|
| S01 · Login | FR-004/005/089. Registered members and provisioned administrators sign in with email and password. Recovery, invalid credentials, status restrictions and trusted role routing apply. |
| S02 · Register | FR-001/007/009/092/100, F01/F02. Student university email or Alumni personal email, identity and academic fields, consent, managed degree/session, four ASCII digits and generated original CMS ID. Alumni evidence follows the approved case workflow. |
| S03 · Verify email | FR-002/008. Verify a six-digit numeric code, handle invalid/expired input and resend. The local setting is 300 seconds and the resend interval is 60 seconds. |
| S04 · Identity status | FR-003/084/085/089/109. Pending, Needs Information and Rejected applicants have limited access. The authorized reviewer controls approval and reopening. Requested changes can be resubmitted. |
| S05 · Reset | FR-005. Request recovery and complete a secure password reset for the verified identity. |
| S09/S10 · Discovery and public profile | FR-016/031/032/033/057/094. Select a public member profile and current relationship action from the authorized projection. |
| S15 · Request | FR-033 and F08. Select the mentor and managed category, enter subject, purpose and expected guidance, validate and submit. |
| S16/S17 · Workspaces | FR-034–038/097/113. Student and receiving Alumni see permitted details, actions and history. Alumni control future availability. Chat grants follow relationship state, account eligibility and blocks. |

FR-004 and S01 explicitly specify email/password login. FR-002/008 verify the registration email by OTP. The existing Admin uses the same public sign-in screen and a separately authorized workspace. Public registration offers Student and Alumni. A separate public Admin login route does not appear in the baseline. Phase 12B retains that contract. [SRS v1.3](../SRS/CampConnect_SRS_v1.3.docx) · [CMS amendment](../Phase08A/CMS_Amendment.md)

## Rendered comparisons

| Surface | Before | After | Accessibility and limitation |
|---|---|---|---|
| Desktop sign-in, 1440 × 900 | The crest and both fields occupied a narrow island in a largely empty paper-colored canvas. | A dark blue campus panel, existing crest and locally bundled study photograph occupy the left 42%. The form has a distinct white reading surface and clear entry instruction. | The photograph is decorative. The sign-in fields remain in one keyboard sequence. [Before](screenshots/before/login-1440.png) · [After](screenshots/after/login-1440.png) |
| Compact sign-in, 390 × 844 | The brand and form appeared together at the top. | A divider separates the crest from the heading and the short sign-in instruction. Both fields and account creation remain visible in the first viewport. | The compact layout keeps the crest and form in the first viewport. Physical Android behavior requires separate device testing. [Before](screenshots/before/login-390.png) · [After](screenshots/after/login-390.png) |
| Registration, 390 and 1440 | A small two-segment selector identified the roles without explaining their eligibility. | Two full-width role controls show the email/review differences before the personal and academic sections. The generated ID uses a separate tinted field. | The additional role descriptions use more vertical space at 390; registration continues by scrolling. [Before](screenshots/before/student-registration-390.png) · [After](screenshots/after/student-registration-390.png) |
| OTP error, 390 × 844 | Invalid-code feedback appeared beneath the verify, resend and return controls. | The error follows the heading and comes before the empty code field. | The user encounters the error first. Keyboard paste, verify and recovery were exercised with the local mailbox. [Before](screenshots/before/otp-invalid-390.png) · [After](screenshots/after/otp-invalid-390.png) |
| Needs Information, 390 × 844 | A general limited-access notice preceded the case status. | The status leads, followed by explicit instructions to review corrections and resubmit. | The existing case controls are still reachable. Announcements with a physical screen reader await qualification. [Before](screenshots/before/needs-information-390.png) · [After](screenshots/after/needs-information-390.png) |

The 390-pixel CMS captures show the department, program, admission session and four-digit suffix together. Both roles generated the same uppercase sample format with its leading zeros intact. Student registration then requested a semester. Alumni registration requested a graduation year. The limit and cooldown controls appeared directly below the selected mentor, while the persistent mobile navigation stayed visible. [Screenshot index](Screenshot_Index.md)

## Mentor cards and enlarged navigation

At 1440 × 960 with enlarged text, the earlier sidebar broke destination labels across lines, including “Communities” and “Mentorship.” The refined rail shows one icon per destination. The browser selected Mentorship by its accessible name and reached the search field and populated directory. At 390 × 844, the mobile navigation stayed at the bottom. Mentor cards place the name next to the initials, followed by academic or professional information, a written availability state, and the actions. The narrow screen needs scrolling to reach the actions at this text size. [Earlier desktop](screenshots/before/directory-WzM8pL/large-text-directory-1440.png) · [Refined desktop](screenshots/after/directory-AM1ojP/large-text-directory-1440.png) · [Refined mobile](screenshots/after/directory-AM1ojP/large-text-directory-390.png)

For the same synthetic mentor at 1440 × 960, enabling biography visibility added a line below the card's availability and skills and an About section above Education on the public profile. With visibility disabled, Education followed the profile header directly. The browser also checked the profile response and copied the exact visible text from the rendered field. [Visible profile](screenshots/after/biography-NnpYA4/bio-profile-visible-1440.png) · [Hidden profile](screenshots/after/biography-NnpYA4/bio-profile-hidden-1440.png) · [Account switch and privacy controls](Receipts/after-p12-biography-20261215T095358Z.json)

## Mentorship workspaces and request form

At 1440 pixels, the older Alumni settings capture showed the toggle above a loading bar. The refined workspace displayed the availability explanation, editable topics, group controls and actual incoming requests together. The Student workspace gave the pending list a heading and a separate relationship summary. The compact request form kept its category and three labelled fields in one column with individual counters and a reachable submit action. The request detail used dates and icons to locate decisions in the history. Browser checks independently confirmed cancellation, acceptance, ending and completion. [Before and after captures by scenario](Screenshot_Index.md) · [Transition receipts](Verification.md)

## Implementation and review basis

The entry controller retains the Auth SDK and a single Flutter Form. Current user and session are checked again after asynchronous reads. Short feedback/selection transitions respect the device's reduced-motion setting. Role descriptions, OTP paste support, semantic live regions and inline validation use Flutter controls. The CampusShell preserves the member and administrator routes. UI UX Pro Max guided form validation, Impeccable the hierarchy and error review, Taste the restrained composition, Emil Kowalski the motion choices, and Archify the component/responsibility review. Actual command and browser results are recorded per scenario. [Verification](Verification.md) · [Screenshot index](Screenshot_Index.md)
