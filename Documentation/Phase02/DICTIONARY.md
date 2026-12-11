# PostgreSQL data dictionary

Proposed contract for architecture review, 10 December 2026. PostgreSQL owns shared state. `auth.users.id` is an external Supabase-managed UUID. The following 45 application tables use a single-column primary key, named below. All FKs are indexed for referencing-row checks where the listed access path or an existing unique index does not already cover them. Reassess redundant indexes with measured plans. UTC instants use timestamptz. “Required input” means no SQL default. “Server UUID” means immutable trusted generation. Proposed enumerations use explicit DB checks. Bounded text fields reject whitespace-only required values; arrays contain individually validated elements; strict structured input rejects unknown keys. System columns, timestamps and actor attribution are server controlled.

Foreign keys use RESTRICT by default, including actor and case targets. Archive, tombstone or end membership instead of cascading historical records. Where policy later permits erasure, scrub identifying material behind stable pseudonymous keys, release related blobs with hold checks, and then purge children before parents under an approved plan. For optional social edges, own remove clears that edge. Raw app rows and object listings have no general client grant; access below describes the least-privileged projection/command. [Permission matrix](PERMISSIONS.md) · [Lifecycle rules](LIFECYCLES.md) · [Field migration](../MIGRATION.md) · [Structured forms](FORMS.md)

## Identity

### accounts

Auth-linked authority and revocation. FR-001–009,074,084–092.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `uid` | uuid | No | Required input | PK, FK → auth.users.id |
| `role` | text | No | Required input | student, alumni, admin |
| `status` | text | No | Required input | pending_email, pending_review, needs_info, active, rejected, suspended, deactivated |
| `email` | text | No | Required input | — |
| `email_verified_at` | timestamptz | Yes | NULL | — |
| `epoch` | integer | No | 0 | — |
| `changed_at` | timestamptz | No | now | — |
| `deletion_requested_at` | timestamptz | Yes | NULL | — |
| `created_at` | timestamptz | No | now | Registration instant |
| `email_kind` | text | No | Required input | university, personal, provisioned |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** PK uid; epoch ≥0, private email. One Auth identity per account.
- **Access and ownership.** Read by owner limited status or authorized identity Admin. Mutations through Auth callback, identity transition, provisioner.
- **Index candidate.** status,changed_at,uid for review and revocation.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** accounts/{uid}, Auth user.id and verified email.

### cms_claims

Reservation and release ledger. FR-001,007,087,092.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `uid` | uuid | No | Required input | FK → accounts.uid |
| `cms_norm` | text | No | Required input | — |
| `reserved_at` | timestamptz | No | now | — |
| `released_at` | timestamptz | Yes | NULL | — |
| `released_by` | uuid | Yes | NULL | FK → accounts.uid |
| `reason` | text | Yes | NULL | — |

- **Integrity.** Unique cms_norm and unique uid separately where unreleased; release time, actor and reason together. Serialize normalization changes.
- **Access and ownership.** Read by own claim or identity Admin. Mutations through registration or audited Admin release.
- **Index candidate.** partial open claims ensure uniqueness.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** cmsReservations/{key}.uid and accounts.cmsId.

### profiles

Public member card with optional field restrictions. FR-011–017,093,094.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `uid` | uuid | No | Required input | PK, FK → accounts.uid |
| `full_name` | text | No | Required input | — |
| `biography` | text | Yes | NULL | — |
| `skills` | text[] | No | {} | — |
| `interests` | text[] | No | {} | — |
| `links` | text[] | No | {} | — |
| `contact` | text | Yes | NULL | — |
| `visibility` | jsonb | No | {} | — |
| `updated_at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** PK uid. Visibility keys and values allowlisted; omissions use approved default. Validate URLs; email never returned in member contact.
- **Access and ownership.** Read by active member masked card; owner or identity Admin. Mutations through owner profile editor.
- **Index candidate.** lower(full_name),uid for directory.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** profiles and accounts by uid.

### student_academics

Current Student placement. FR-014,088,094.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `uid` | uuid | No | Required input | PK, FK → accounts.uid |
| `semester_id` | uuid | No | Required input | FK → semesters.id |
| `verified_at` | timestamptz | Yes | NULL | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** PK uid. Program and department derived from semester parent. Retain history across graduation.
- **Access and ownership.** Read by member card or own registration. Mutations through identity or authorized academic update.
- **Index candidate.** semester_id,uid for filtering.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** accounts/profiles.department,program,semester.

### alumni_details

Graduate credential and professional profile. FR-015,031–033,038,088.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `uid` | uuid | No | Required input | PK, FK → accounts.uid |
| `program_id` | uuid | No | Required input | FK → programs.id |
| `graduation_year` | integer | No | Required input | — |
| `job_title` | text | Yes | NULL | — |
| `employer` | text | Yes | NULL | — |
| `industry` | text | Yes | NULL | — |
| `expertise` | text[] | No | {} | — |
| `professional_link` | text | Yes | NULL | — |
| `available` | boolean | No | false | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** PK uid. Year validated against application date. Approved Active Alumni only for directory/mentorship.
- **Access and ownership.** Read by self or eligible masked member projection. Mutations through review approval; owner professional editor.
- **Index candidate.** program_id,graduation_year,uid for alumni filters.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** profiles and accounts professional fields, mentorshipAvailable.

### consents

Versioned Terms and Community Guidelines. FR-100.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `uid` | uuid | No | Required input | FK → accounts.uid |
| `kind` | text | No | Required input | terms, guidelines |
| `version` | text | No | Required input | — |
| `accepted_at` | timestamptz | No | now | — |

- **Integrity.** Unique uid,kind,version. Both current documents required for registration.
- **Access and ownership.** Read by own or authorized identity Admin. Mutations through registration acceptance.
- **Index candidate.** unique lookup for registration.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** No evidenced version pair; flag missing.

### reviews

Initial Alumni or graduation case. FR-084–088,106,109.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `applicant` | uuid | No | Required input | FK → accounts.uid |
| `kind` | text | No | Required input | initial, graduation |
| `state` | text | No | Required input | pending_email, pending, needs_info, approved, rejected |
| `proposed_email` | text | No | Required input | — |
| `otp_verified_at` | timestamptz | Yes | NULL | — |
| `program_id` | uuid | No | Required input | FK → programs.id |
| `graduation_year` | integer | No | Required input | — |
| `professional_link` | text | Yes | NULL | — |
| `submitted_at` | timestamptz | No | now | — |
| `decided_at` | timestamptz | Yes | NULL | — |
| `assigned_to` | uuid | Yes | NULL | FK → accounts.uid |
| `revision` | integer | No | 1 | — |
| `original_submission` | jsonb | No | Required input | Bounded versioned first submission snapshot visible only in the authorized case |

- **Integrity.** One open case per applicant and kind; trusted OTP bound to proposed address and case. Identity changes versioned.
- **Access and ownership.** Read by applicant or assigned authorized reviewer. Mutations through verified applicant submit; reviewer command.
- **Index candidate.** state,submitted_at,id for reviewer queue.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** accounts alumni review status, reason and auditLog.

### review_events

Review history and requested corrections. FR-085,086,106,109.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `review_id` | uuid | No | Required input | FK → reviews.id |
| `actor` | uuid | No | Required input | FK → accounts.uid |
| `action` | text | No | Required input | submit, request_info, resubmit, assign, approve, reject, reset |
| `fields` | text[] | No | {} | — |
| `reason` | text | Yes | NULL | — |
| `instructions` | text | Yes | NULL | — |
| `evidence_request` | text | Yes | NULL | — |
| `response` | jsonb | Yes | NULL | — |
| `at` | timestamptz | No | now | — |

- **Integrity.** Append only. Nonempty fields/reason/instructions for request_info; validated response allowlist. Reviewer reason for rejection.
- **Access and ownership.** Read by applicant safe instructions; assigned reviewer. Mutations through review transition only.
- **Index candidate.** review_id,at,id chronology.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** accounts.review fields and auditLog.

### follows

Optional directional follows if selected. FR-017.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `follower` | uuid | No | Required input | FK → accounts.uid |
| `followed` | uuid | No | Required input | FK → accounts.uid |
| `at` | timestamptz | No | now | — |

- **Integrity.** Unique follower,followed; distinct endpoints.
- **Access and ownership.** Read by own follow list. Mutations through active owner follow/unfollow.
- **Index candidate.** followed,follower reverse lookup only if enabled.
- **Lifecycle.** Retain identity and decisions through deactivation. Release only by approved identity/retention procedure.
- **Source.** New optional FR.

## Catalog

### departments

Academic department. FR-118,120.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `name` | text | No | Required input | — |
| `description` | text | Yes | NULL | — |
| `active` | boolean | No | true | — |

- **Integrity.** Unique normalized name campus-wide.
- **Access and ownership.** Read by catalog projection. Mutations through academic Admin.
- **Index candidate.** unique normalized name for active options.
- **Lifecycle.** Deactivate; preserve referenced IDs and historical labels.
- **Source.** legacy department strings need steward match.

### programs

Degree program within department. FR-014,118,120.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `department_id` | uuid | No | Required input | FK → departments.id |
| `name` | text | No | Required input | — |
| `description` | text | Yes | NULL | — |
| `active` | boolean | No | true | — |

- **Integrity.** Unique department_id,normalized name.
- **Access and ownership.** Read by catalog projection. Mutations through academic Admin.
- **Index candidate.** department_id,active,name,id for picker.
- **Lifecycle.** Deactivate; preserve referenced IDs and historical labels.
- **Source.** legacy program or degree strings.

### semesters

Semester option for a program. FR-014,094,118.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `program_id` | uuid | No | Required input | FK → programs.id |
| `name` | text | No | Required input | — |
| `description` | text | Yes | NULL | — |
| `active` | boolean | No | true | — |

- **Integrity.** Unique program_id,normalized name.
- **Access and ownership.** Read by catalog projection. Mutations through academic Admin.
- **Index candidate.** program_id,active,name,id for picker.
- **Lifecycle.** Deactivate; preserve referenced IDs and historical labels.
- **Source.** academic semester strings/numbers.

### courses

Steward-managed subject/course identity. FR-042,118.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `name` | text | No | Required input | — |
| `description` | text | Yes | NULL | — |
| `active` | boolean | No | true | — |

- **Integrity.** Unique normalized course identity in steward-approved scope, proposed campus-wide; same-name distinct courses require approved stable code before import.
- **Access and ownership.** Read by catalog projection. Mutations through academic Admin.
- **Index candidate.** normalized name,id for lookup.
- **Lifecycle.** Deactivate; preserve referenced IDs and historical labels.
- **Source.** legacy subject/course free text.

### offerings

Valid course within a semester of a program. FR-042,118,120.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `course_id` | uuid | No | Required input | FK → courses.id |
| `semester_id` | uuid | No | Required input | FK → semesters.id |
| `active` | boolean | No | true | — |

- **Integrity.** Unique semester_id,course_id; parent chain determines program/department.
- **Access and ownership.** Read by catalog projection. Mutations through academic Admin.
- **Index candidate.** unique pair for selector and resource filter.
- **Lifecycle.** Deactivate; preserve referenced IDs and historical labels.
- **Source.** legacy subject + semester composite.

### categories

Domain-scoped managed vocabulary. FR-033,042,050,064,118,120.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `kind` | text | No | Required input | resource, project, mentorship, community, post, announcement |
| `name` | text | No | Required input | — |
| `description` | text | Yes | NULL | — |
| `active` | boolean | No | true | — |

- **Integrity.** Unique kind,normalized name. Foreign references require same kind via constraint trigger or typed composite reference.
- **Access and ownership.** Read by catalog projection. Mutations through academic or content Admin by kind.
- **Index candidate.** kind,active,name,id.
- **Lifecycle.** Deactivate; preserve referenced IDs and historical labels.
- **Source.** legacy label plus originating collection.

## Community

### communities

Audience and privacy independently enforced. FR-022–030,110,111.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `creator` | uuid | No | Required input | FK → accounts.uid |
| `name` | text | No | Required input | — |
| `description` | text | No | Required input | — |
| `category_id` | uuid | No | Required input | FK → categories.id |
| `audience` | text | No | Required input | campus, department |
| `department_id` | uuid | Yes | NULL | FK → departments.id |
| `privacy` | text | No | Required input | general, private |
| `rules` | text | No | Required input | — |
| `is_default` | boolean | No | false | — |
| `state` | text | No | Required input | active, archived, removed |
| `created_at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Unique normalized name. Department iff department audience. Unique true default; default is active campus/general; protected against removal.
- **Access and ownership.** Read by eligible discovery card; joined content separately; managing Admin. Mutations through Admin manage only.
- **Index candidate.** department_id,state,privacy for eligible discovery.
- **Lifecycle.** Archive or tombstone content. End grants immediately; preserve held snapshots.
- **Source.** communities and communityNames reservation.

### memberships

Join, invitation and current membership. FR-023,024,030,110,111.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `community_id` | uuid | No | Required input | FK → communities.id |
| `member` | uuid | No | Required input | FK → accounts.uid |
| `state` | text | No | Required input | requested, invited, joined, left, revoked, rejected |
| `changed_by` | uuid | No | Required input | FK → accounts.uid |
| `changed_at` | timestamptz | No | now | — |
| `joined_at` | timestamptz | Yes | NULL | Time of latest accepted join |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Unique community_id,member. Invitation/request provides no content access. Recheck department dynamically.
- **Access and ownership.** Read by own status; community managing Admin. Mutations through join/leave/invite/decide or activation.
- **Index candidate.** member,state,community_id for Home.
- **Lifecycle.** Archive or tombstone content. End grants immediately; preserve held snapshots.
- **Source.** accounts/{uid}/memberships/{community}.

### suggestions

Member proposal and Admin disposition. FR-095,120.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `proposer` | uuid | No | Required input | FK → accounts.uid |
| `name` | text | No | Required input | — |
| `category_id` | uuid | No | Required input | FK → categories.id |
| `purpose` | text | No | Required input | — |
| `justification` | text | No | Required input | — |
| `state` | text | No | Required input | pending, approved, rejected |
| `reviewer` | uuid | Yes | NULL | FK → accounts.uid |
| `reason` | text | Yes | NULL | — |
| `community_id` | uuid | Yes | NULL | FK → communities.id |
| `at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Linked community only on approval; no implicit creator privilege.
- **Access and ownership.** Read by proposer or managing Admin. Mutations through member submit; Admin decide.
- **Index candidate.** state,at,id queue.
- **Lifecycle.** Archive or tombstone content. End grants immediately; preserve held snapshots.
- **Source.** New structured suggestion.

### posts

Community content and stable feed order. FR-025,096,110–112.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `community_id` | uuid | No | Required input | FK → communities.id |
| `author` | uuid | No | Required input | FK → accounts.uid |
| `title` | text | Yes | NULL | — |
| `body` | text | Yes | NULL | — |
| `category_id` | uuid | Yes | NULL | FK → categories.id |
| `state` | text | No | Required input | published, removed |
| `created_at` | timestamptz | No | now | — |
| `edited_at` | timestamptz | Yes | NULL | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** At publish trimmed body or ≥1 validated ordered image. Community and author immutable.
- **Access and ownership.** Read by joined eligible reader. Mutations through joined author; Admin moderation command.
- **Index candidate.** community_id,state,created_at DESC,id DESC.
- **Lifecycle.** Archive or tombstone content. End grants immediately; preserve held snapshots.
- **Source.** communities/{c}/posts/{p}.

### comments

Post comments and one reply level. FR-026,028,096.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `post_id` | uuid | No | Required input | FK → posts.id |
| `parent_id` | uuid | Yes | NULL | FK → comments.id |
| `author` | uuid | No | Required input | FK → accounts.uid |
| `body` | text | No | Required input | — |
| `state` | text | No | Required input | published, removed |
| `created_at` | timestamptz | No | now | — |
| `edited_at` | timestamptz | Yes | NULL | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Nonempty; parent same post, root only, not self; immutable nesting. Tombstoned root preserves reply anchor.
- **Access and ownership.** Read by eligible visible post reader. Mutations through joined author; Admin moderation command.
- **Index candidate.** post_id,parent_id,created_at,id.
- **Lifecycle.** Archive or tombstone content. End grants immediately; preserve held snapshots.
- **Source.** posts/{p}/comments/{c} and parentId.

### reactions

One current reaction per actor and target. FR-027.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `actor` | uuid | No | Required input | FK → accounts.uid |
| `post_id` | uuid | Yes | NULL | FK → posts.id |
| `comment_id` | uuid | Yes | NULL | FK → comments.id |
| `kind` | text | No | Required input | — |
| `at` | timestamptz | No | now | — |

- **Integrity.** Exactly one target. Separate partial unique (actor,post_id) and (actor,comment_id); allowed kind list.
- **Access and ownership.** Read by eligible parent reader, safe totals. Mutations through joined actor add/change/remove.
- **Index candidate.** unique target/actor plus grouped target counts.
- **Lifecycle.** Archive or tombstone content. End grants immediately; preserve held snapshots.
- **Source.** post helpful/reaction child records; comment reactions new if absent.

## Academic resource domain

### resources

Academic metadata, validated current file and moderation. FR-039–048,099,114.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `owner` | uuid | No | Required input | FK → accounts.uid |
| `title` | text | No | Required input | — |
| `description` | text | No | Required input | — |
| `category_id` | uuid | No | Required input | FK → categories.id |
| `offering_id` | uuid | No | Required input | FK → offerings.id |
| `academic_year` | text | Yes | NULL | — |
| `tags` | text[] | No | {} | — |
| `sharing_confirmed_at` | timestamptz | No | Required input | — |
| `state` | text | No | Required input | published, under_review, restricted, removed |
| `created_at` | timestamptz | No | now | — |
| `updated_at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** One current validated academic file on publish; private intake may remain a command intent until atomic creation. Sharing consent before publish.
- **Access and ownership.** Read by active member if published/under_review; scoped moderation metadata. Mutations through owner publish/edit/remove; Admin decide.
- **Index candidate.** offering_id,category_id,created_at DESC,id plus title search.
- **Lifecycle.** Remove ordinary access immediately on removal. Retire file versions after holds and approved retention.
- **Source.** resources and legacy Drive metadata, not bytes.

## Mentorship

### mentorships

Request, relationship and permanent acceptance fact. FR-033–038,097,098,113.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `student` | uuid | No | Required input | FK → accounts.uid |
| `mentor` | uuid | No | Required input | FK → accounts.uid |
| `category_id` | uuid | No | Required input | FK → categories.id |
| `subject` | text | No | Required input | — |
| `purpose` | text | No | Required input | — |
| `guidance` | text | No | Required input | — |
| `state` | text | No | Required input | pending, accepted, rejected, cancelled, completed, ended |
| `accepted_at` | timestamptz | Yes | NULL | — |
| `created_at` | timestamptz | No | now | — |
| `changed_at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Distinct users. Unique pair where pending or accepted; accepted_at immutable once set. Serialize limits/cooldown against actor and pair.
- **Access and ownership.** Read by two participants. Mutations through student submit/cancel; Alumni decide; either end/complete.
- **Index candidate.** mentor,state,created_at,id and student,state.
- **Lifecycle.** Retain accepted provenance, terminal history and timestamps.
- **Source.** mentorshipRequests with requesterId,mentorId and history.

### mentorship_history

Immutable request and relationship changes. FR-035–037,113.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `mentorship_id` | uuid | No | Required input | FK → mentorships.id |
| `actor` | uuid | No | Required input | FK → accounts.uid |
| `state` | text | No | Required input | pending, accepted, rejected, cancelled, completed, ended |
| `reason` | text | Yes | NULL | — |
| `at` | timestamptz | No | now | — |

- **Integrity.** One transition per committed revision; preserve terminal states.
- **Access and ownership.** Read by participants. Mutations through transition command only.
- **Index candidate.** mentorship_id,at,id timeline.
- **Lifecycle.** Retain accepted provenance, terminal history and timestamps.
- **Source.** mentorshipRequests timestamps and audit when supported.

## Project

### projects

Opportunity and admission control. FR-049–056,101–103,115.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `creator` | uuid | No | Required input | FK → accounts.uid |
| `title` | text | No | Required input | — |
| `category_id` | uuid | No | Required input | FK → categories.id |
| `description` | text | No | Required input | — |
| `outcome` | text | No | Required input | — |
| `skills` | text[] | No | {} | — |
| `roles` | text[] | No | {} | — |
| `capacity` | integer | No | Required input | — |
| `difficulty` | text | No | Required input | beginner, intermediate, advanced |
| `deadline` | timestamptz | Yes | NULL | — |
| `duration` | text | Yes | NULL | — |
| `links` | text[] | No | {} | — |
| `state` | text | No | Required input | open, team_full, in_progress, completed, cancelled |
| `applications_open` | boolean | No | true | — |
| `visibility` | text | No | Required input | published, removed |
| `created_at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Capacity ≥1 includes creator; nonempty unique skills/roles; optional future deadline on create; absolute approved URLs. Role edits preserve application snapshots.
- **Access and ownership.** Read by active members listing; scoped Admin moderation. Mutations through creator edit/lifecycle or Admin remove.
- **Index candidate.** visibility,state,category_id,created_at DESC,id.
- **Lifecycle.** End access on membership loss. Preserve project/admission history and separately held evidence.
- **Source.** projects, approved mapping for old projectType.

### applications

Project admission and decision. FR-052–054,102,103,115.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `project_id` | uuid | No | Required input | FK → projects.id |
| `applicant` | uuid | No | Required input | FK → accounts.uid |
| `skills` | text[] | No | {} | — |
| `preferred_role` | text | No | Required input | — |
| `experience` | text | No | Required input | — |
| `reason` | text | No | Required input | — |
| `portfolio` | text[] | No | {} | — |
| `state` | text | No | Required input | pending, accepted, rejected, withdrawn |
| `created_at` | timestamptz | No | now | — |
| `changed_at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** One pending/accepted application per project+applicant. Selected role exists at submission, creator cannot apply.
- **Access and ownership.** Read by applicant or creator. Mutations through applicant submit/withdraw; creator decide.
- **Index candidate.** project_id,state,created_at,id and applicant,state.
- **Lifecycle.** End access on membership loss. Preserve project/admission history and separately held evidence.
- **Source.** projectApplications/{id}.

### team_members

Time-bounded project workspace rights. FR-054,055,101–103.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `project_id` | uuid | No | Required input | FK → projects.id |
| `member` | uuid | No | Required input | FK → accounts.uid |
| `application_id` | uuid | Yes | NULL | FK → applications.id |
| `joined_at` | timestamptz | No | now | — |
| `left_at` | timestamptz | Yes | NULL | — |
| `end_reason` | text | Yes | NULL | — |

- **Integrity.** Unique project_id,member while active. Creator participates without application; accepted admission linked to same project and actor.
- **Access and ownership.** Read by current team; own membership history. Mutations through project create/accept/leave/remove.
- **Index candidate.** member,left_at,project_id for workspace list.
- **Lifecycle.** End access on membership loss. Preserve project/admission history and separately held evidence.
- **Source.** project member arrays and accepted applications.

### project_messages

Private discussion isolated per project. FR-055,101.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `project_id` | uuid | No | Required input | FK → projects.id |
| `sender` | uuid | No | Required input | FK → accounts.uid |
| `body` | text | Yes | NULL | — |
| `created_at` | timestamptz | No | now | — |
| `removed_at` | timestamptz | Yes | NULL | — |

- **Integrity.** Text or validated attachment. Parent immutable; no generic Admin browse.
- **Access and ownership.** Read by active current team. Mutations through active current team post; bounded case action.
- **Index candidate.** project_id,created_at DESC,id.
- **Lifecycle.** End access on membership loss. Preserve project/admission history and separately held evidence.
- **Source.** project discussion records if present; do not infer chat from team.

## Messaging

### conversations

One canonical direct pair and durable grant. FR-057–063,113,116.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `low_uid` | uuid | No | Required input | FK → accounts.uid |
| `high_uid` | uuid | No | Required input | FK → accounts.uid |
| `accepted_request_id` | uuid | Yes | NULL | FK → message_requests.id |
| `mentorship_id` | uuid | Yes | NULL | FK → mentorships.id |
| `granted_at` | timestamptz | Yes | NULL | — |
| `last_seq` | bigint | No | 0 | — |
| `changed_at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Unique low_uid,high_uid sorted and distinct. Grant source references same pair and verified acceptance; preserve after mentorship ends. Row lock allocates sequence.
- **Access and ownership.** Read by participant history per grant/request. Mutations through request/mentorship acceptance or send.
- **Index candidate.** unique pair and changed_at,id for participant inbox join.
- **Lifecycle.** Preserve authorized history, hides and tombstones. Hold submitted evidence independently.
- **Source.** conversations pair, authorization and participants.

### participants

Two fixed actors, inbox and device-merged positions. FR-060,116.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `conversation_id` | uuid | No | Required input | FK → conversations.id |
| `member` | uuid | No | Required input | FK → accounts.uid |
| `delivered_seq` | bigint | No | 0 | — |
| `read_seq` | bigint | No | 0 | — |
| `activity_at` | timestamptz | No | now | — |

- **Integrity.** Unique conversation_id,member; exactly the pair, 0 ≤ read ≤ delivered ≤ last_seq. Position based on contiguous visible sequence.
- **Access and ownership.** Read by own position; allowed peer receipt projection. Mutations through participant monotone ack; server initializes.
- **Index candidate.** member,activity_at DESC,conversation_id.
- **Lifecycle.** Preserve authorized history, hides and tombstones. Hold submitted evidence independently.
- **Source.** conversations.participants,readTotals; uncertain counters preserved separately.

### message_requests

Single introductory text and request decision. FR-057,058,104.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `conversation_id` | uuid | No | Required input | FK → conversations.id |
| `sender` | uuid | No | Required input | FK → accounts.uid |
| `recipient` | uuid | No | Required input | FK → accounts.uid |
| `intro` | text | No | Required input | — |
| `state` | text | No | Required input | pending, accepted, rejected |
| `created_at` | timestamptz | No | now | — |
| `decided_at` | timestamptz | Yes | NULL | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Nonempty intro; endpoints match pair. One pending per pair. Rejected history retained for cooldown.
- **Access and ownership.** Read by named active participants, subject to history rules. Mutations through sender request; recipient accept/reject.
- **Index candidate.** recipient,state,created_at,id and sender,state.
- **Lifecycle.** Preserve authorized history, hides and tombstones. Hold submitted evidence independently.
- **Source.** conversations initial state, requester fields and intro.

### messages

Ordered private history with global tombstone. FR-059–063,116,117.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `conversation_id` | uuid | No | Required input | FK → conversations.id |
| `sender` | uuid | No | Required input | FK → accounts.uid |
| `seq` | bigint | No | Required input | — |
| `body` | text | Yes | NULL | — |
| `reply_to` | uuid | Yes | NULL | FK → messages.id |
| `sent_at` | timestamptz | No | now | — |
| `tombstoned_at` | timestamptz | Yes | NULL | — |

- **Integrity.** Unique conversation_id,seq; positive seq; reply in same chat; live text or validated file. Tombstone removes ordinary body and all file bindings from projections.
- **Access and ownership.** Read by authorized participant with visible history. Mutations through authorized sender create or sender-only deletion.
- **Index candidate.** conversation_id,seq DESC index serves timeline.
- **Lifecycle.** Preserve authorized history, hides and tombstones. Hold submitted evidence independently.
- **Source.** conversations/{id}/messages, content and order.

### message_hides

Delete for me on every device. FR-117.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `message_id` | uuid | No | Required input | FK → messages.id |
| `member` | uuid | No | Required input | FK → accounts.uid |
| `hidden_at` | timestamptz | No | now | — |

- **Integrity.** Unique member,message_id; participant only; no effect on peer.
- **Access and ownership.** Read by own only. Mutations through participant hide idempotently.
- **Index candidate.** unique pair filter at timeline read.
- **Lifecycle.** Preserve authorized history, hides and tombstones. Hold submitted evidence independently.
- **Source.** new unless supported by source.

### blocks

Independent directional communication veto. FR-062,116.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `blocker` | uuid | No | Required input | FK → accounts.uid |
| `blocked` | uuid | No | Required input | FK → accounts.uid |
| `at` | timestamptz | No | now | — |

- **Integrity.** Unique blocker,blocked; distinct. Unblock removes own edge only.
- **Access and ownership.** Read by own outgoing; server checks both. Mutations through active blocker set/clear.
- **Index candidate.** unique pair checked in both directions.
- **Lifecycle.** Preserve authorized history, hides and tombstones. Hold submitted evidence independently.
- **Source.** conversations.blockedBy per actor.

## Broadcast

### announcements

Admin material with bounded audience. FR-064–066,110.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `author` | uuid | No | Required input | FK → accounts.uid |
| `title` | text | No | Required input | — |
| `description` | text | No | Required input | — |
| `category_id` | uuid | No | Required input | FK → categories.id |
| `audience` | text | No | Required input | all_members, student, alumni, legacy_cohort |
| `state` | text | No | Required input | draft, scheduled, published, expired, removed |
| `publish_at` | timestamptz | Yes | NULL | — |
| `expires_at` | timestamptz | Yes | NULL | — |
| `interactions` | boolean | No | false | — |
| `updated_at` | timestamptz | No | now | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Expiry after publication; verify role and audience on each read. Historical narrow selector stays frozen.
- **Access and ownership.** Read by current active targeted member or managing Admin. Mutations through Admin author/publish or bounded scheduler.
- **Index candidate.** state,publish_at DESC,id and due expiry.
- **Lifecycle.** Expire ordinary access. Retain audience/read provenance subject to approved retention.
- **Source.** announcements.role/audiences and schedule.

### announcement_cohort

Frozen approved narrower legacy recipients. FR-065.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `announcement_id` | uuid | No | Required input | FK → announcements.id |
| `member` | uuid | No | Required input | FK → accounts.uid |

- **Integrity.** Unique announcement_id,member. Only for proven legacy cohort.
- **Access and ownership.** Read by no raw client list; own eligibility derived. Mutations through migration worker with verified manifest.
- **Index candidate.** member,announcement_id for feed.
- **Lifecycle.** Expire ordinary access. Retain audience/read provenance subject to approved retention.
- **Source.** old target categories and provable membership at publication.

### announcement_interactions

Optional announcement comment or reaction. FR-066.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `announcement_id` | uuid | No | Required input | FK → announcements.id |
| `actor` | uuid | No | Required input | FK → accounts.uid |
| `kind` | text | No | Required input | comment, reaction |
| `value` | text | No | Required input | — |
| `at` | timestamptz | No | now | — |

- **Integrity.** When enabled, active visible parent; one reaction per actor/announcement; text nonempty.
- **Access and ownership.** Read by eligible parent reader. Mutations through active targeted member if enabled.
- **Index candidate.** announcement_id,at,id.
- **Lifecycle.** Expire ordinary access. Retain audience/read provenance subject to approved retention.
- **Source.** optional FR; preserve source if present.

### events

Transactional notification outbox. FR-037,048,067,085.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `event_key` | text | No | Required input | — |
| `kind` | text | No | Required input | — |
| `source_ref` | text | No | Required input | — |
| `audience_version` | bigint | No | Required input | — |
| `created_at` | timestamptz | No | now | — |
| `delivered_at` | timestamptz | Yes | NULL | — |
| `attempts` | integer | No | 0 | — |

- **Integrity.** Unique event_key. Allowlisted kind and opaque aggregate reference; payload holds no private text. Recompute recipients before delivery.
- **Access and ownership.** Read by no client access. Mutations through transition insert; worker retry and mark.
- **Index candidate.** undelivered by created_at,id for leased worker.
- **Lifecycle.** Expire ordinary access. Retain audience/read provenance subject to approved retention.
- **Source.** existing inline notification events; new outbox.

### notifications

Recipient-specific notification and read state. FR-067,068,085,105.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `event_id` | uuid | No | Required input | FK → events.id |
| `recipient` | uuid | No | Required input | FK → accounts.uid |
| `safe_summary` | text | No | Required input | — |
| `read_at` | timestamptz | Yes | NULL | — |
| `created_at` | timestamptz | No | now | — |
| `is_read` | boolean | No | false | Historical read without a known instant can be retained; a non-null read_at implies true. |

- **Integrity.** Unique event_id,recipient. Redact if source becomes inaccessible; pending identity updates only on own case.
- **Access and ownership.** Read by own eligible recipient. Mutations through worker insert; owner mark read.
- **Index candidate.** recipient,created_at DESC,id; unread partial if measured.
- **Lifecycle.** Expire ordinary access. Retain audience/read provenance subject to approved retention.
- **Source.** accounts/{uid}/notifications incl read flag.

## Moderation

### reports

Scoped moderation case and typed source reference. FR-028,045,063,073,107,119.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `reporter` | uuid | No | Required input | FK → accounts.uid |
| `post_id` | uuid | Yes | NULL | FK → posts.id |
| `comment_id` | uuid | Yes | NULL | FK → comments.id |
| `resource_id` | uuid | Yes | NULL | FK → resources.id |
| `project_id` | uuid | Yes | NULL | FK → projects.id |
| `message_id` | uuid | Yes | NULL | FK → messages.id |
| `project_message_id` | uuid | Yes | NULL | FK → project_messages.id |
| `reason` | text | No | Required input | — |
| `description` | text | Yes | NULL | — |
| `state` | text | No | Required input | open, in_review, actioned, dismissed |
| `assigned_to` | uuid | Yes | NULL | FK → accounts.uid |
| `opened_at` | timestamptz | No | now | — |
| `decided_at` | timestamptz | Yes | NULL | — |
| `resolution` | text | Yes | NULL | — |
| `revision` | bigint | No | 1 | Positive aggregate version, increment on each accepted mutation |

- **Integrity.** Exactly one typed target. Submission requires current access. Raw table internal; never expose neighboring content or reporter UID to target.
- **Access and ownership.** Read by assigned moderation reviewer; intake Admin limited routing; reporter own safe acknowledgement. Mutations through eligible reporter submit; Admin assign/decide.
- **Index candidate.** state,opened_at,id and assigned_to,state,opened_at.
- **Lifecycle.** Immutable case history under hold. Controlled disposition only after approved retention.
- **Source.** reports source refs, reporterId, reason/status and decision fields.

### case_evidence

Frozen expressly submitted excerpt or evidence description. FR-063,107,117,119.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `report_id` | uuid | No | Required input | FK → reports.id |
| `submitted_by` | uuid | No | Required input | FK → accounts.uid |
| `excerpt` | text | Yes | NULL | — |
| `source_digest` | text | Yes | NULL | — |
| `captured_at` | timestamptz | No | now | — |

- **Integrity.** Append only; exact selected item or submitted attachment. Hold independent of source visibility. Never auto-copy conversation.
- **Access and ownership.** Read by authorized assigned reviewer only; safe submission receipt to reporter. Mutations through intake command on deliberate submission.
- **Index candidate.** report_id,captured_at,id.
- **Lifecycle.** Immutable case history under hold. Controlled disposition only after approved retention.
- **Source.** reports submitted snapshot fields only.

### audit_entries

Immutable administrative decision trail. FR-075,107,109,119.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `actor` | uuid | Yes | NULL | FK → accounts.uid |
| `action` | text | No | Required input | — |
| `target_kind` | text | No | Required input | — |
| `target_key` | text | No | Required input | — |
| `reason` | text | Yes | NULL | — |
| `occurred_at` | timestamptz | No | now | — |
| `op_key` | text | No | Required input | — |
| `before_state` | text | Yes | NULL | — |
| `after_state` | text | Yes | NULL | — |

- **Integrity.** Allowlisted actions/targets. Required attribution for Admin; machine events have recorded service identity in action; no bodies, tokens or object URLs. Unique op_key,action,target_kind,target_key.
- **Access and ownership.** Read by authorized audit reviewer sanitized fields. Mutations through trusted transitions append only.
- **Index candidate.** target_kind,target_key,occurred_at,id; actor/time for review.
- **Lifecycle.** Immutable case history under hold. Controlled disposition only after approved retention.
- **Source.** auditLog and substantiated decision evidence.

## Managed file domain

### files

Quarantined and validated object versions with typed parent. FR-012,040,055,061,106,112,114,117,119.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `owner` | uuid | No | Required input | FK → accounts.uid |
| `class` | text | No | Required input | avatar, community_image, community_cover, post_image, academic, verification, direct, workspace, report, announcement |
| `object_key` | text | No | Required input | — |
| `parent_profile` | uuid | Yes | NULL | FK → profiles.uid |
| `community_id` | uuid | Yes | NULL | FK → communities.id |
| `post_id` | uuid | Yes | NULL | FK → posts.id |
| `resource_id` | uuid | Yes | NULL | FK → resources.id |
| `review_id` | uuid | Yes | NULL | FK → reviews.id |
| `message_id` | uuid | Yes | NULL | FK → messages.id |
| `project_message_id` | uuid | Yes | NULL | FK → project_messages.id |
| `evidence_id` | uuid | Yes | NULL | FK → case_evidence.id |
| `announcement_id` | uuid | Yes | NULL | FK → announcements.id |
| `slot` | integer | No | 0 | — |
| `version` | integer | No | 1 | — |
| `is_current` | boolean | No | false | — |
| `state` | text | No | Required input | staged, validating, verified, retired, rejected |
| `declared_name` | text | No | Required input | — |
| `verified_mime` | text | Yes | NULL | — |
| `bytes` | bigint | Yes | NULL | — |
| `digest` | text | Yes | NULL | — |
| `intent_id` | uuid | Yes | NULL | FK → operations.id |
| `lease_until` | timestamptz | Yes | NULL | — |
| `created_at` | timestamptz | No | now | — |
| `validated_at` | timestamptz | Yes | NULL | Trusted validator receipt timestamp |

- **Integrity.** Unique object_key; one current file per typed parent/class/slot. Verified requires positive bytes,digest,MIME. For academic bytes ≤10000000. Binding/class agreement required. Unattached staging requires owned intent; bound evidence never reused as source object.
- **Access and ownership.** Read by parent-specific authorized stream; no direct raw rows. Mutations through broker stage; validator finalize; trusted replace/retire.
- **Index candidate.** partial state,lease_until for sweeper; indexed typed parent/slot for ordered display.
- **Lifecycle.** Quarantine until validated. Retire old bytes under version, lease and hold checks.
- **Source.** post.photoPaths + storage.objects descriptors; legacy URLs are never file evidence.

## Operational records

### operations

Server command replay receipt. FR-083,120.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `actor` | uuid | No | Required input | FK → accounts.uid |
| `action` | text | No | Required input | — |
| `op_key` | text | No | Required input | — |
| `input_digest` | text | No | Required input | — |
| `result_ref` | text | Yes | NULL | — |
| `created_at` | timestamptz | No | now | — |
| `intent_descriptor` | jsonb | Yes | NULL | Allowlisted typed target, UUID, class, expected version and slots for a file intent; immutable. No sensitive body. |

- **Integrity.** Unique actor,action,op_key; mismatch rejects. Result reference opaque and reauthorized. Identity bootstrap uses Auth UUID keyed registration transaction.
- **Access and ownership.** Read by own sanitized command status via function. Mutations through same transaction as mutation.
- **Index candidate.** unique replay lookup.
- **Lifecycle.** Keep receipts across the approved replay horizon; retain lineage through rollback and reconciliation.
- **Source.** legacy request IDs if proven; new commands.

### migration_items

Private lineage, quarantine and replay journal. NFR-011,015.

| Column | PostgreSQL type | Nullable | Default | Key or allowed values |
|---|---|---|---|---|
| `id` | uuid | No | server UUID | PK |
| `run_key` | text | No | Required input | — |
| `source_path` | text | No | Required input | — |
| `source_revision` | text | No | Required input | — |
| `source_digest` | text | No | Required input | — |
| `raw_ref` | text | No | Required input | — |
| `target_refs` | jsonb | No | Required input | — |
| `state` | text | No | Required input | captured, mapped, quarantined, applied, reconciled |
| `sequence` | bigint | No | Required input | — |
| `reason` | text | Yes | NULL | — |
| `at` | timestamptz | No | now | — |

- **Integrity.** Unique run_key,source_path,source_revision. Ordered acknowledged deltas include deletes/tombstones; raw_ref points to restricted immutable snapshot. No production client route.
- **Access and ownership.** Read by migration custodian only. Mutations through bounded migration and reconciliation workers.
- **Index candidate.** run_key,state,sequence for backfill/replay.
- **Lifecycle.** Keep receipts across the approved replay horizon; retain lineage through rollback and reconciliation.
- **Source.** all campus_records plus file and Auth manifests.
