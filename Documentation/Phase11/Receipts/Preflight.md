# Local preflight and source identity

14 December 2026, native Linux, named synthetic workspace `campconnect-p03-3bc388814164176a`. The initial Git view was `main` one commit ahead of origin at `0d6581bf202c48b133408c46c778139a3187617f`, with unstaged changes and existing untracked capture directories. The index was empty.

| Observation | Result |
|---|---|
| `sha256sum --check --quiet Documentation/Phase11/Source.sha256` before the checks | Exit 0 for all 360 historical inputs. |
| Source versus named stack | All 21 campus function files, all 23 migrations and three mail templates matched. No staging or migration was necessary. |
| `uptime`, `nproc`, `free -m` | 8 logical CPUs. Load averages 1.33, 1.21, 1.48. RAM 7,334 MiB total and 3,730 MiB available. Swap 4,095 MiB total and 3,288 MiB used. |
| `df -h .` | 29 GiB available. |
| Host process inventory | No matching Phase 03 suite, Node/Flutter verification runner or Phase 11 capture browser identified in the preflight process scan. User applications were preserved. |
| `python3 tools/phase03.py health campconnect-p03-3bc388814164176a` | Exit 0. PostgreSQL 17.12, Auth 200, REST 200, Mailpit 200, Storage 200, Studio 307, Edge method gate 405 and Realtime connected. |

Each regression receipt uses UTC timestamps and sampled host resources immediately before and after its command. These samples do not measure peak process memory. The targeted graduation and community commands share the existing suite scenarios. The new academic checks use the existing guarded local runner, real Auth and ordinary scoped file operations.
