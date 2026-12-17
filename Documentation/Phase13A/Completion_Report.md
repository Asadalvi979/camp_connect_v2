# Phase 13A · Project collaboration owner review

The project directory, creation and application forms, applicant management, detail view and private discussion now use the approved Academic Journal presentation. This package presents the local project UI for the owner’s visual decision. Main-roadmap acceptance remains 13 of 20 phases (65%). Phase 13 final owner approval is pending. Phase 14 remains on hold.

## What changed

- The responsive directory keeps the managed filters, search and paging. Cards show advertised roles, skills, recruitment state and actual occupancy including the creator. The mobile Explore scopes fit a single horizontal row. The filter panel and its menus now keep their expansion and scroll state separately, so opening a dropdown in Explore preserves the directory’s scroll position.
- Project category selection reuses the field-anchored registration menu. F04 and F09 support individually editable skills and roles with case-insensitive duplicate validation and the existing aggregate limit. Changes retain the original draft, preview and operation receipt paths.
- Project details distinguish team actions from consequential lifecycle actions. Applicant cards group pending decisions and history within the authorized result page. Their narratives still use the applicant/creator-only query.
- The workspace uses the authorized project title, sender label, timestamp and protected file metadata. The existing workspace response adds only the project title and a viewer-relative authorship flag. The normal server membership check runs before returning either field. Roles, grants, capacity, lifecycle transitions and file-broker rules are preserved.
- A current participant can select, replace or remove one project attachment. The existing private policy accepts PDF, JPEG and PNG up to 5,000,000 bytes. Format-parser subsets, native export qualification, hosted delivery and in-flight revocation remain open as documented. [Attachment contract](../Phase13/Project_Acceptance.md)

## Review material

Open the screenshot index for before-and-after comparisons. The ZIP includes selected captures, sanitized command receipts, changed source files and review documents. The source manifest covers the complete reproducibility file set in the repository. Historical links resolve in the project checkout.

[Visual review](Visual_Review.md) · [Screenshot index](Screenshot_Index.md) · [Verification and command receipts](Verification.md) · [Filter regression evidence](Receipts/filter-repair.json) · [Current source manifest](Source.sha256)

Phase 12’s qualified acceptance carries forward, including mentorship policy, the approved authentication UI, anchored registration selectors and the combined CMS field. The concurrent signup HTTP 500, CMS enumeration protection and all other production blockers remain mandatory. The migrations and original Phase 13 evidence are preserved. [Phase 12 decision](../Phase12/Final_Acceptance.md) · [Release risks](../RISKS.md)
