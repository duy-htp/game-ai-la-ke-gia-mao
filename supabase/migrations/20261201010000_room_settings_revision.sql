-- M14: compare-and-swap settings. Upgrade clients alongside this migration.
-- Keep one public mutation path; reuse the M4 implementation privately.
alter function public.update_room_settings(integer, text, integer, integer)
  set schema private;
revoke all on function private.update_room_settings(integer, text, integer, integer)
  from public, anon, authenticated;
drop function public.update_room_content_settings(integer, text, integer, integer, integer);

create function public.update_room_content_settings(
  p_impostor_count integer,
  p_category_key text,
  p_clue_seconds integer,
  p_discussion_seconds integer,
  p_word_difficulty integer,
  p_expected_revision bigint,
  p_expected_room_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_room public.rooms;
begin
  if auth.uid() is null then raise exception 'authentication_required'; end if;
  if p_word_difficulty is not null and p_word_difficulty not between 1 and 3 then
    raise exception 'invalid_word_difficulty';
  end if;

  -- Lock before comparing: a concurrent writer must observe the new revision.
  select * into v_room from public.rooms
  where host_id = auth.uid() and status = 'waiting' for update;
  if not found then raise exception 'host_required'; end if;
  if p_expected_room_id is null or p_expected_room_id <> v_room.id
    or p_expected_revision is null or p_expected_revision <> v_room.revision then
    raise exception 'stale_room_settings';
  end if;

  perform private.update_room_settings(
    p_impostor_count, p_category_key, p_clue_seconds, p_discussion_seconds
  );
  if v_room.word_difficulty is distinct from p_word_difficulty then
    update public.rooms set word_difficulty = p_word_difficulty,
      revision = revision + 1 where id = v_room.id;
    update public.room_players set is_ready = false
    where room_id = v_room.id and left_at is null
      and player_id <> auth.uid() and is_ready;
  end if;
  return private.room_snapshot(v_room.id);
end;
$$;

revoke all on function public.update_room_content_settings(integer, text, integer, integer, integer, bigint, uuid)
  from public, anon, authenticated;
grant execute on function public.update_room_content_settings(integer, text, integer, integer, integer, bigint, uuid)
  to authenticated;
