# Stage 1: Security Baseline

**Status:** Hosted migration applied and verified; repository synchronization is recorded in this commit.

## Hosted migration

- Migration: `20261230182606_stage_1_security_baseline`
- Supabase project: `artwerk`
- Project reference: `rxwpxlcfmkciobirbuec`
- Applied: 2026-12-31
- The migration is already present in the hosted Supabase migration history. Do not apply it again manually.

## Controls established

1. Revoked default table privileges from `anon`, `authenticated`, and `service_role` for objects created by `postgres` in `public`.
2. Revoked default sequence privileges from those roles in `public`.
3. Revoked default function privileges from those roles in `public`.
4. Revoked default function execution from `PUBLIC` for functions created by `postgres`.
5. Replaced `public.rls_auto_enable()` with a narrowly scoped event-trigger function:
   - `SECURITY DEFINER` retained because an event trigger needs elevated DDL authority to enable RLS.
   - Fixed `search_path` to `pg_catalog, pg_temp`.
   - Restricts processing to table creation events in the `public` schema.
   - Uses the catalog object identifier converted to `regclass` for the target table.
   - Revokes execution from `PUBLIC`, `anon`, `authenticated`, and `service_role`.
   - Grants execution only to `postgres`.
6. Retained the `ensure_rls` event trigger. It enables RLS; it does not create RLS policies.

## Hosted verification recorded

After applying the migration, read-only checks confirmed:

- `ensure_rls` exists and is enabled.
- `public.rls_auto_enable()` remains `SECURITY DEFINER`.
- Its function ACL grants execution only to `postgres`.
- The `postgres` default ACL for `public` tables contains only the owner.
- The `postgres` default ACL for `public` functions contains only the owner.
- Supabase security issue check returned no issues.

## Scope and limitations

- PostgreSQL default privileges apply to objects created by the specified owner (`postgres`). Objects created by another role require a separate review of that role's defaults.
- These defaults do not retroactively change grants on existing objects.
- Enabling RLS does not create policies. Each application table still requires explicit policies and privilege review in the identity/authorization stage.
- Supabase-managed default ACLs owned by platform roles were observed during inspection and were not modified.
- `supabase/config.jsonc` retains a local CLI project identifier that is not necessarily the hosted project reference. Local service ports were changed to avoid conflicts; these settings do not change the hosted project. The empty `db.migrations.schema_paths` setting is not changed as part of this baseline; the repository retains its declarative schema export separately from migration history.
- No application tables, Storage buckets, Edge Functions, user accounts, or Realtime publication settings were created or changed.

## Stage 1 completion criteria

- [x] Review existing application SQL defaults and privileged function.
- [x] Restrict default application privileges.
- [x] Restrict `SECURITY DEFINER` helper execution.
- [x] Retain and verify the scoped RLS event trigger.
- [x] Apply hosted security migration.
- [x] Verify hosted migration history and resulting ACLs.
- [x] Record the applied migration and align declarative SQL source files.
- [ ] Confirm GitHub branch push and commit are visible remotely.

Stage 1 is complete once the repository commit is pushed and visible on GitHub. Stage 2 is a separate migration-foundation task.
