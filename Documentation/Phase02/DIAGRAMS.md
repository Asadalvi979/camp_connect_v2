# Architecture diagrams

The current view is traced to the checked-in migrations and client/Edge paths in [Architecture](../ARCHITECTURE.md). All other views describe proposals. The historical v1.2 drawing is preserved. Mermaid text is the editable source. Open the full ERD for the FK inventory, then use the domain diagrams for key columns and cross-domain neighbors. Read labels as **child column names**. The external node `auth_users` represents Supabase `auth.users`. The full graph shows structural cardinality; conditional uniqueness, pair checks and current-only relationships are in the [dictionary](DICTIONARY.md).

| View | Source |
|---|---|
| Interactive academic catalog ERD | [Open Archify diagram](diagrams/academic.html) · [Editable Archify source](diagrams/academic.erd.json) |
| Existing database and authorization paths | [Mermaid source](diagrams/current.mmd) |
| Complete target ERD | [Mermaid source](diagrams/target.mmd) |
| Target system architecture | [Mermaid source](diagrams/system.mmd) |
| Identity and trust boundaries | [Mermaid source](diagrams/authorization.mmd) |
| Preservation and cutover | [Mermaid source](diagrams/migration.mmd) |
| Private file authorization | [Mermaid source](diagrams/file-access.mmd) |
| Device and server responsibilities | [Mermaid source](diagrams/local-cloud.mmd) |
| identity domain ERD | [Mermaid source](diagrams/identity.mmd) |
| catalog domain ERD | [Mermaid source](diagrams/catalog.mmd) |
| community domain ERD | [Mermaid source](diagrams/community.mmd) |
| resources domain ERD | [Mermaid source](diagrams/resources.mmd) |
| mentorship domain ERD | [Mermaid source](diagrams/mentorship.mmd) |
| project domain ERD | [Mermaid source](diagrams/project.mmd) |
| messaging domain ERD | [Mermaid source](diagrams/messaging.mmd) |
| broadcast domain ERD | [Mermaid source](diagrams/broadcast.mmd) |
| moderation domain ERD | [Mermaid source](diagrams/moderation.mmd) |
| files domain ERD | [Mermaid source](diagrams/files.mmd) |
| operations domain ERD | [Mermaid source](diagrams/operations.mmd) |

### System overview

```mermaid
flowchart LR
  U["Mobile, desktop, web"] --> UI["Flutter shell and typed session"]
  UI --> RP["Domain repositories and typed errors"]
  RP --> L["UID-scoped SQLite and local files"]
  RP --> A["Supabase Auth"]
  A --> SMTP["Brevo SMTP"]
  RP --> E["Authenticated reads and commands"]
  E --> P["PostgreSQL predicates, relations and transactions"]
  E --> F["Private file broker and trusted validator"]
  F --> S["Private staging and validated objects"]
  F --> P
  P --> O["Outbox worker"]
  O --> R["Scoped Realtime invalidations"]
  R --> RP
```

### Private file access

```mermaid
sequenceDiagram
  participant U as Actor
  participant B as Trusted broker
  participant P as PostgreSQL
  participant S as Private Storage
  participant V as Validator
  U->>B: Initiate class and parent
  B->>P: Check actor, intent and current parent
  B-->>U: Single-use scoped stage permission
  U->>S: Write quarantined object
  V->>S: Stream and measure immutable version
  V->>P: Finalize only if digest, rules and rights still match
  U->>B: Read parent file or PDF range
  B->>P: Reauthorize current version and actor
  B->>S: Stream verified object
  B-->>U: Authorized bytes
```
