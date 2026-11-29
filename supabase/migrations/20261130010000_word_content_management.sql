-- M13: reuse bilingual categories/words and keep all content server-only.
alter table public.rooms add column word_difficulty smallint check(word_difficulty between 1 and 3);
alter table public.words add column updated_at timestamptz not null default statement_timestamp();
alter table public.categories add column created_at timestamptz not null default statement_timestamp(),
 add column updated_at timestamptz not null default statement_timestamp();
create index words_active_selection_idx on public.words(category_id,difficulty) where is_active;
create index games_room_recent_words_idx on public.games(room_id,created_at desc);

create function private.touch_content() returns trigger language plpgsql set search_path='' as $$
begin new.updated_at:=clock_timestamp(); return new; end; $$;
create trigger words_touch_updated before update on public.words for each row execute function private.touch_content();
create trigger categories_touch_updated before update on public.categories for each row execute function private.touch_content();
revoke all on function private.touch_content() from public,anon,authenticated;

-- Keep room filters strict. Only the recent-word exclusion may be relaxed.
create function private.pick_room_word(p_room_id uuid) returns bigint
language plpgsql security definer set search_path='' as $$
declare v_room public.rooms; v_word bigint;
begin
 select * into strict v_room from public.rooms where id=p_room_id;
 select w.id into v_word from public.words w join public.categories c on c.id=w.category_id
 where w.is_active and c.is_active
 and (v_room.category_id is null or w.category_id=v_room.category_id)
 and (v_room.word_difficulty is null or w.difficulty=v_room.word_difficulty)
 order by exists(select 1 from (
   select g.keyword_id from public.games g where g.room_id=p_room_id order by g.created_at desc,g.id desc limit 10
 ) recent where recent.keyword_id=w.id), encode(extensions.gen_random_bytes(16),'hex') limit 1 for share of w,c;
 if v_word is null then raise exception 'no_eligible_words'; end if;
 return v_word;
end; $$;
revoke all on function private.pick_room_word(uuid) from public,anon,authenticated;

-- Reserve four distinct bilingual choices at start, before content can be retired.
create function private.reserve_guess_options(p_game_id uuid) returns void
language plpgsql security definer set search_path='' as $$
declare v_word public.words; v_candidate public.words; v_ids bigint[]; v_vi text[]; v_en text[]; v_count integer;
begin
 select count(*) into v_count from public.final_guess_options where game_id=p_game_id;
 if v_count=4 then return; end if;
 if v_count<>0 then raise exception 'insufficient_guess_options'; end if;
 select w.* into strict v_word from public.words w join public.games g on g.keyword_id=w.id where g.id=p_game_id;
 v_ids:=array[v_word.id]; v_vi:=array[lower(btrim(v_word.word_vi))]; v_en:=array[lower(btrim(v_word.word_en))];
 for v_candidate in select w.* from public.words w join public.categories c on c.id=w.category_id
  where w.is_active and c.is_active and w.id<>v_word.id
  order by (w.category_id=v_word.category_id) desc,(w.difficulty=v_word.difficulty) desc,encode(extensions.gen_random_bytes(16),'hex') for share of w,c
 loop
  if not(lower(btrim(v_candidate.word_vi))=any(v_vi)) and not(lower(btrim(v_candidate.word_en))=any(v_en)) then
   v_ids:=array_append(v_ids,v_candidate.id);
   v_vi:=array_append(v_vi,lower(btrim(v_candidate.word_vi)));
   v_en:=array_append(v_en,lower(btrim(v_candidate.word_en)));
  end if;
  exit when cardinality(v_ids)=4;
 end loop;
 if cardinality(v_ids)<>4 then raise exception 'insufficient_guess_options'; end if;
 insert into public.final_guess_options(game_id,word_id,display_order)
 select p_game_id,id,row_number() over(order by encode(extensions.gen_random_bytes(16),'hex'))::integer from unnest(v_ids) id;
end; $$;
revoke all on function private.reserve_guess_options(uuid) from public,anon,authenticated;

create or replace function private.create_final_guess(p_game_id uuid,p_now timestamptz)
returns void language plpgsql security definer set search_path='' as $$
begin
 -- Legacy in-progress games obtain options lazily; M13 games already reserved them.
 perform private.reserve_guess_options(p_game_id);
 update public.games set status='final_guess',phase_started_at=p_now,phase_ends_at=p_now+interval '20 seconds',revision=revision+1 where id=p_game_id;
end; $$;

-- Trusted SQL maintenance only; no ordinary player content-write grants/API.
create function private.guard_live_word_edit() returns trigger language plpgsql set search_path='' as $$
begin
 if (new.word_vi,new.word_en,new.category_id,new.difficulty) is distinct from
    (old.word_vi,old.word_en,old.category_id,old.difficulty) and exists(
   select 1 from public.games g where g.status<>'result' and (g.keyword_id=old.id or exists(
    select 1 from public.final_guess_options o where o.game_id=g.id and o.word_id=old.id)))
 then raise exception 'word_in_active_game'; end if;
 return new;
end; $$;
create trigger words_guard_live_edit before update on public.words for each row execute function private.guard_live_word_edit();
revoke all on function private.guard_live_word_edit() from public,anon,authenticated;

create or replace function private.room_snapshot(p_room_id uuid)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'room_id', r.id,
    'code', r.code,
    'game_type', r.game_type,
    'status', r.status,
    'max_players', r.max_players,
    'host_id', r.host_id,
    'revision', r.revision,
    'settings', jsonb_build_object(
      'impostor_count', r.impostor_count,
      'category_key', c.key,
      'word_difficulty', r.word_difficulty,
      'clue_seconds', r.clue_seconds,
      'discussion_seconds', r.discussion_seconds
    ),
    'can_start', r.status = 'waiting'
      and r.host_id is not null
      and exists (
        select 1 from public.room_players host
        where host.room_id = r.id and host.player_id = r.host_id and host.left_at is null
      )
      and (select count(*) from public.room_players rp where rp.room_id = r.id and rp.left_at is null) >= 3
      and not exists (
        select 1 from public.room_players rp
        where rp.room_id = r.id and rp.left_at is null
          and rp.player_id <> r.host_id and not rp.is_ready
      )
      and (r.impostor_count = 1 or (
        r.impostor_count = 2
        and (select count(*) from public.room_players rp where rp.room_id = r.id and rp.left_at is null) >= 7
      ))
      and (r.category_id is null or c.is_active)
      and exists(select 1 from public.words eligible join public.categories ec on ec.id=eligible.category_id
        where eligible.is_active and ec.is_active
        and (r.category_id is null or eligible.category_id=r.category_id)
        and (r.word_difficulty is null or eligible.difficulty=r.word_difficulty)),
    'members', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'player_id', rp.player_id,
          'username', p.username,
          'avatar_id', p.avatar_id,
          'seat', rp.seat,
          'is_host', rp.player_id = r.host_id,
          'is_ready', case when rp.player_id = r.host_id then false else rp.is_ready end,
          'joined_at', rp.joined_at
        ) order by rp.seat
      )
      from public.room_players rp
      join public.profiles p on p.id = rp.player_id
      where rp.room_id = r.id and rp.left_at is null
    ), '[]'::jsonb)
  )
  from public.rooms r
  left join public.categories c on c.id = r.category_id
  where r.id = p_room_id;
$$;

create function public.update_room_content_settings(
 p_impostor_count integer,p_category_key text,p_clue_seconds integer,p_discussion_seconds integer,p_word_difficulty integer
) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_room public.rooms;
begin
 if auth.uid() is null then raise exception 'authentication_required'; end if;
 if p_word_difficulty is not null and p_word_difficulty not between 1 and 3 then raise exception 'invalid_word_difficulty'; end if;
 select * into v_room from public.rooms where host_id=auth.uid() and status='waiting' for update;
 if not found then raise exception 'host_required'; end if;
 perform public.update_room_settings(p_impostor_count,p_category_key,p_clue_seconds,p_discussion_seconds);
 if v_room.word_difficulty is distinct from p_word_difficulty then
  update public.rooms set word_difficulty=p_word_difficulty,revision=revision+1 where id=v_room.id;
  update public.room_players set is_ready=false where room_id=v_room.id and left_at is null and player_id<>auth.uid() and is_ready;
 end if;
 return private.room_snapshot(v_room.id);
end; $$;
revoke all on function public.update_room_content_settings(integer,text,integer,integer,integer) from public,anon,authenticated;
grant execute on function public.update_room_content_settings(integer,text,integer,integer,integer) to authenticated;

create or replace function public.start_game(p_request_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := auth.uid(); v_room public.rooms; v_game_id uuid;
  v_category_id bigint; v_keyword_id bigint; v_count integer; v_round integer;
  v_index integer := 0; v_player_id uuid;
begin
  if v_user_id is null then raise exception 'authentication_required' using errcode='P0001'; end if;
  if p_request_id is null then raise exception 'invalid_start_request' using errcode='P0001'; end if;
  perform private.assert_profile(v_user_id);
  perform pg_advisory_xact_lock(hashtextextended(v_user_id::text,1));
  select g.id into v_game_id from public.games g where g.started_by=v_user_id and g.start_request_id=p_request_id;
  if v_game_id is not null then return private.game_snapshot(v_game_id); end if;
  select r.* into v_room from public.room_players rp join public.rooms r on r.id=rp.room_id
    where rp.player_id=v_user_id and rp.left_at is null for update of r;
  if not found then raise exception 'not_room_member' using errcode='P0001'; end if;
  if v_room.host_id<>v_user_id then raise exception 'not_host' using errcode='P0001'; end if;
  if v_room.status='in_game' or exists(select 1 from public.games g where g.room_id=v_room.id and g.status<>'result') then raise exception 'game_already_started' using errcode='P0001'; end if;
  if v_room.status<>'waiting' then raise exception 'room_closed' using errcode='P0001'; end if;
  select count(*)::integer into v_count from public.room_players rp where rp.room_id=v_room.id and rp.left_at is null;
  if v_count<3 then raise exception 'not_enough_players' using errcode='P0001'; end if;
  if v_count>v_room.max_players or exists(select 1 from public.room_players rp where rp.room_id=v_room.id and rp.left_at is null and rp.player_id<>v_user_id and not rp.is_ready) then raise exception 'players_not_ready' using errcode='P0001'; end if;
  if (v_count between 3 and 6 and v_room.impostor_count<>1) or (v_count between 7 and 10 and v_room.impostor_count not in (1,2)) then raise exception 'invalid_game_settings' using errcode='P0001'; end if;
  v_keyword_id:=private.pick_room_word(v_room.id);
  select category_id into strict v_category_id from public.words where id=v_keyword_id;
  select coalesce(max(g.round_number),0)+1 into v_round from public.games g where g.room_id=v_room.id;
  insert into public.games(room_id,round_number,status,category_id,keyword_id,phase_started_at,phase_ends_at,
    started_by,start_request_id,impostor_count,clue_seconds,discussion_seconds)
  values(v_room.id,v_round,'role_reveal',v_category_id,v_keyword_id,clock_timestamp(),clock_timestamp()+interval '15 seconds',
    v_user_id,p_request_id,v_room.impostor_count,v_room.clue_seconds,v_room.discussion_seconds) returning id into v_game_id;
  perform private.reserve_guess_options(v_game_id);
  for v_player_id in select rp.player_id from public.room_players rp where rp.room_id=v_room.id and rp.left_at is null order by encode(extensions.gen_random_bytes(16),'hex') loop
    v_index:=v_index+1; insert into public.game_players(game_id,player_id,role,turn_order) values(v_game_id,v_player_id,'normal',v_index);
  end loop;
  update public.game_players set role='impostor' where id in (select gp.id from public.game_players gp where gp.game_id=v_game_id order by encode(extensions.gen_random_bytes(16),'hex') limit v_room.impostor_count);
  update public.rooms set status='in_game',revision=revision+1 where id=v_room.id;
  return private.game_snapshot(v_game_id);
end;
$$;
