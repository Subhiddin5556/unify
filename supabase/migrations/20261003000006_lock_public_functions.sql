-- Unify — the one line every future migration that adds a function must end with.
--
-- 20261003000005 cleared Supabase's default privileges so that new objects in
-- `public` are no longer handed to `anon` and `authenticated`. That worked, but
-- it does not finish the job, for two reasons found by testing it rather than
-- assuming:
--
--   * Postgres grants EXECUTE on every newly created function to PUBLIC, and
--     that grant is built in. `alter default privileges ... revoke execute on
--     functions from public` is accepted without error and has no effect: a
--     fresh function still comes back with `=X` in its ACL. The grant has to be
--     taken back after the fact, every time.
--
--   * The same default privileges exist a second time, granted by
--     `supabase_admin`, for objects that role creates — which is what the
--     dashboard's table editor uses. `postgres` is not a member of
--     `supabase_admin` on this project (pg_has_role says false), so they cannot
--     be cleared from a migration. A table made by hand in the dashboard will
--     therefore start out granted to `anon` and `authenticated`, and needs its
--     grants set explicitly. Every table Unify uses comes from a migration, so
--     nothing today depends on this.
--
-- Rather than leave the first point to memory, here it is as one callable line.
-- Any migration that adds a function to `public` ends with:
--
--     select private.lock_public_functions();
--
-- and `supabase/tests/security_test.sql` fails if one is ever forgotten.

create or replace function private.lock_public_functions()
returns void
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  -- PUBLIC's built-in grant, and Supabase's `anon` grant on anything created
  -- before 20261003000005 cleared the defaults.
  revoke execute on all functions in schema public from public;
  revoke execute on all functions in schema public from anon;
end;
$$;

-- A migration tool, not part of the API. `private` is not in PostgREST's
-- exposed schemas and neither API role has USAGE on it, so this is belt and
-- braces rather than the only lock.
revoke all on function private.lock_public_functions() from public;

select private.lock_public_functions();
