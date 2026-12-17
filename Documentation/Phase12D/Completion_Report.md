# Phase 12D · Duplicate CMS registration

## Final owner acceptance · 16 December 2026

The project owner granted qualified local acceptance of Phase 12, including refinements 12A–12D. The concurrent signup HTTP 500, CMS enumeration protection and all prior production release blockers remain open. [Final acceptance record](../Phase12/Final_Acceptance.md)

## Historical Phase 12D engineering recommendation

**Accept the local duplicate-registration correction with one recorded provider limitation.** Submitting a CMS ID already held by a Student or Alumni now returns HTTP 409. The same applicant can correct the four-digit suffix and continue to email verification. Two simultaneous first-time signups can still produce HTTP 500 for the losing request. Both local database reconstructions recorded exactly one Auth identity and one current claim for that race. Final acceptance rests with the project owner. [Verification](Verification.md)

## Cause and correction

1. Flutter submits the applicant’s managed session, degree program and four-digit suffix with the normal Supabase Auth signup request.
2. Previously, Auth inserted the new user, which fired the database registration trigger. The trusted writer attempted to reserve the canonical CMS ID inside that transaction. PostgreSQL raised SQLSTATE `23505` at the `cms_one_owner` index. The transaction rolled back and the Auth provider translated the insert failure into `unexpected_failure` / HTTP 500. The old Flutter message suggested a possible duplicate for unrelated server failures too. The normal browser signup, a separate public signup, the private Auth diagnostic and an unchanged original claim independently establish this path. [Sanitized diagnostics](Receipts/constraint-diagnostics.json)
3. Forward migration `202612160003` adds a read-only before-user-created hook. It derives the canonical value from managed catalog records, validates the structured suffix and returns a neutral HTTP 409 for a committed claim. Invalid structured input handled by the hook receives HTTP 422. The function has a fixed search path and its execute grant is restricted to the Auth service. The existing registration transaction still validates eligibility, consent and catalog rules, writes the origin and enforces global uniqueness. The 28 predecessor migrations are unchanged. [Migration](../../supabase/migrations/202612160003_registration_guard.sql) · [Supabase hook contract](https://supabase.com/docs/guides/auth/auth-hooks/before-user-created-hook)
4. Flutter recognizes the controlled response. The verified-applicant registration command also returns neutral conflict feedback. The submitted form remains editable and keeps the permitted fields. The production-entry browser reached the OTP screen after correcting only the suffix. Offline and service failures have separate retry feedback. The authentication screen layout, anchored menus and password/OTP lifecycle are preserved. [Browser evidence](Verification.md#browser-evidence)

> Registration could not continue. Check your registration details or contact campus support.

## Simultaneous first claims

The provider calls the hook before the transaction that creates the Auth identity. Two applicants can both see a previously free ID. The unique index commits one claim and rejects the other insert. The losing transaction rolls back, and this provider version wraps its failure as HTTP 500. A later normal submission receives HTTP 409. Ownership and privacy were checked directly, including the absent losing account and claim. [Provider signup implementation](https://github.com/supabase/auth/blob/v2.199.0/internal/api/signup.go) · [Real-service checks](Verification.md#real-service-acceptance)

Keep the database transaction authoritative. A public availability query would expose registration state. Moving the reservation into the earlier hook would create a separate write that could outlive a failed signup. A transaction-scoped advisory lock inside the hook would release before the later Auth transaction. A universal HTTP 500 rewrite would hide service failures. A fully controlled response for every simultaneous first claim remains open for a provider-supported transactional error mapping.

## Review boundary

All new service and browser evidence uses disposable local identities and captured local mail. Existing production gates for hosted Auth and Brevo, institutional catalog and identity data, deployment authorization, and physical-device accessibility remain open. Phase 13 collaboration code and the Phase 12C selector implementation are covered by the source comparison. The owner review ZIP includes the earlier Phase 12 evidence and the new verification ledger. [Source comparison](Receipts/source-comparison.json) · [Project risks](../RISKS.md)
