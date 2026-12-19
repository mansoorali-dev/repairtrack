# Viva 2 cheat sheet

## Proposal item -> where it is in code
| Requirement | Where |
|---|---|
| FR1 role-based sign-in | `auth_repository_impl.dart`, `home_page.dart` (owner sees Reports/New job; technician sees only own jobs) |
| FR2 create/view/update/archive | `usecases.dart` (CreateJob, UpdateJobDetails, ArchiveJob), `job_repository_impl.dart` |
| FR3 photos | `new_job_page.dart` (image_picker), uploaded in `sync_repository_impl._pushJob` |
| FR4 technician + status history | `changeStatus` writes a `StatusHistory` row every time |
| FR5 estimate, approval, advance, balance | `JobDetail.balance`, `AddPayment`, approval switch |
| FR6 search/filter | `JobsState.visible` in `jobs_cubit.dart` |
| FR7 customer tracking | `tracking_page.dart` + SQL functions `track_job`, `approve_estimate` |
| FR8 SMS/WhatsApp | `_notify` in `job_detail_page.dart` (url_launcher) |
| FR9 reports | `GetReport` use case, `reports_page.dart` |
| FR10 offline + sync | Drift + Outbox + `sync_repository_impl.dart` + `sync_cubit.dart` |

## Design patterns to name
- Clean Architecture (3 layers, dependencies point inward)
- Repository pattern (domain interface, data implementation)
- BLoC/Cubit (state management)
- Dependency Injection (get_it, `injection.dart`)
- Outbox pattern (queue of unsent changes)
- Use-case / Command pattern (one class per business action)

## Sync in one minute
1. Every write goes to SQLite first and adds `(entity, id)` to the **Outbox** table.
2. `SyncCubit` triggers sync: app start, internet returns, new queued change, every 20 s, Sync button.
3. **Push**: customers -> jobs -> history -> payments. UUID ids = retries never duplicate.
4. **Conflicts**: each job has `version`. If the server's version is >= mine and was written by a
   different device (`edited_by`), the job is flagged; the owner chooses Keep mine / Use server.
5. History and payments are insert-only, so they can never conflict.
6. **Pull**: download rows; skip anything still in the outbox or in conflict.
7. "Archive" is a flag (soft delete) so the delete syncs too.

## Likely questions
- *Why Drift?* Typed SQL, transactions, reactive streams (`watch`) that refresh the UI automatically.
- *Why Supabase?* Postgres + auth + storage + row-level security, free tier.
- *What if the app closes mid-sync?* Outbox rows are deleted only after a successful upload; retry is safe.
- *Where are business rules?* `usecases.dart` (e.g. cannot deliver with balance due) - unit tested.
- *How is tracking secure?* Anonymous users can only call two SQL functions with a random 8-char code;
  tables are protected by RLS.
