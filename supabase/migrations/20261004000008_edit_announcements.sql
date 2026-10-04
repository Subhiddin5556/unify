-- Unify — let an admin correct or withdraw an announcement.
--
-- Announcements could only be created. A typo stayed a typo, and something sent
-- to the wrong course, or about a class that then moved again, stayed in every
-- student's feed for good. The only remedy was another announcement correcting
-- the first, which leaves both.
--
-- Same shape as every other write here: security definer, admins only, and no
-- direct table grant anywhere near it.

create or replace function public.update_announcement(
  p_id uuid,
  p_title text,
  p_body text,
  p_course_ids uuid[] default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();

  update public.announcements
  set title = trim(p_title),
      body = trim(p_body),
      course_ids = p_course_ids
  where id = p_id;

  if not found then
    raise exception 'no such announcement' using errcode = 'P0002';
  end if;
end;
$$;

-- Withdrawing it removes it from every feed. There is no soft delete: an
-- announcement a student can still see is not withdrawn, and keeping a hidden
-- copy of something the admin asked to remove would be its own surprise.
create or replace function public.delete_announcement(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();
  delete from public.announcements where id = p_id;
end;
$$;

grant execute on function public.update_announcement(uuid, text, text, uuid[])
  to authenticated;
grant execute on function public.delete_announcement(uuid) to authenticated;

select private.lock_public_functions();
