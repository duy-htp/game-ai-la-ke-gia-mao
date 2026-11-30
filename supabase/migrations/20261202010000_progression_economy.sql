-- M15. Requires M12 SSV, M13 content, M14 revision migration.
-- No reward replay, balance rebalance, or provider changes.
create table public.cosmetic_catalog (
 id text primary key check (id ~ '^[a-z0-9_]{1,64}$'),
 kind text not null check (kind in ('avatar','frame','title')),
 name_vi text not null check (char_length(name_vi) between 1 and 80),
 name_en text not null check (char_length(name_en) between 1 and 80),
 description_vi text not null default '',
 description_en text not null default '',
 asset_ref text not null check (char_length(asset_ref) between 1 and 100),
 rarity text not null check (rarity in ('standard','rare','epic')),
 price integer not null check (price >= 0),
 is_free boolean not null default false,
 is_active boolean not null default true,
 display_order integer not null default 0,
 created_at timestamptz not null default clock_timestamp(),
 updated_at timestamptz not null default clock_timestamp(),
 check (not is_free or (kind='avatar' and price=0 and id ~ '^avatar_(0[1-9]|1[0-2])$'))
);
create table public.cosmetic_inventory (
 player_id uuid not null references public.profiles(id) on delete cascade,
 item_id text not null references public.cosmetic_catalog(id),
 acquired_at timestamptz not null default clock_timestamp(),
 source text not null check (source='coin_purchase'),
 primary key(player_id,item_id)
);
create table public.cosmetic_equipment (
 player_id uuid not null references public.profiles(id) on delete cascade,
 slot text not null check(slot in ('avatar','frame','title')),
 item_id text not null references public.cosmetic_catalog(id),
 equipped_at timestamptz not null default clock_timestamp(),
 primary key(player_id,slot),
 foreign key(player_id,item_id) references public.cosmetic_inventory(player_id,item_id)
);
create table public.cosmetic_purchases (
 player_id uuid not null references public.profiles(id) on delete cascade,
 request_id uuid not null,
 item_id text not null references public.cosmetic_catalog(id),
 charged integer not null check(charged>=0),
 balance_after integer not null check(balance_after>=0),
 created_at timestamptz not null default clock_timestamp(),
 primary key(player_id,request_id)
);
create table public.coin_transactions (
 id bigint generated always as identity primary key,
 player_id uuid not null references public.profiles(id) on delete cascade,
 amount integer not null,
 balance_after integer not null check(balance_after>=0),
 reason text not null check(reason in ('opening','match','rewarded_ad','purchase','adjustment')),
 source_ref text not null,
 created_at timestamptz not null default clock_timestamp(),
 unique(player_id,source_ref)
);
create index coin_transactions_owner_page on public.coin_transactions(player_id,id desc);
do $$declare t text;begin
 foreach t in array array['cosmetic_catalog','cosmetic_inventory','cosmetic_equipment','cosmetic_purchases','coin_transactions'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('alter table public.%I force row level security',t);
  execute format('revoke all on public.%I from public,anon,authenticated',t);
 end loop;
end;$$;
revoke all on sequence public.coin_transactions_id_seq from public,anon,authenticated;
-- RPC-only projections; policies provide defense in depth if SELECT is granted later.
create policy catalog_read on public.cosmetic_catalog for select to authenticated using(is_active);
create policy inventory_owner on public.cosmetic_inventory for select to authenticated using(player_id=auth.uid());
create policy equipment_owner on public.cosmetic_equipment for select to authenticated using(player_id=auth.uid());
create policy purchase_owner on public.cosmetic_purchases for select to authenticated using(player_id=auth.uid());
create policy coin_owner on public.coin_transactions for select to authenticated using(player_id=auth.uid());

insert into public.cosmetic_catalog(id,kind,name_vi,name_en,asset_ref,rarity,price,is_free,display_order)
select 'avatar_'||lpad(n::text,2,'0'),'avatar','Avatar miễn phí '||n,'Free avatar '||n,
 (array['🦊','🐼','🐯','🐸','🐙','🦄','🐲','🦉','🐧','🦁','🐨','🐝'])[n],
 'standard',0,true,n from generate_series(1,12)n;
-- Provisional prices; Unicode/system glyphs and code-drawn frames, no external art.
insert into public.cosmetic_catalog(id,kind,name_vi,name_en,description_vi,description_en,asset_ref,rarity,price,display_order) values
 ('avatar_robot','avatar','Robot','Robot','Bạn đồng hành máy móc','A mechanical companion','🤖','rare',300,20),
 ('avatar_astronaut','avatar','Phi hành gia','Astronaut','Khám phá không gian','Explore space','🧑‍🚀','epic',1200,21),
 ('frame_gold','frame','Khung vàng','Gold frame','Viền vàng trang trí','Decorative gold border','frame_gold','rare',500,30),
 ('frame_violet','frame','Khung tím','Violet frame','Viền tím trang trí','Decorative violet border','frame_violet','epic',2000,31),
 ('title_detective','title','Thám tử','Detective','Danh hiệu trang trí','Cosmetic title','title_detective','rare',500,40),
 ('title_master','title','Bậc thầy suy luận','Master of deduction','Danh hiệu trang trí','Cosmetic title','title_master','epic',3000,41);

-- Preserve existing balances exactly. Serialize baseline with ongoing grants.
lock table public.profiles in access exclusive mode;
insert into public.coin_transactions(player_id,amount,balance_after,reason,source_ref)
 select id,coins,coins,'opening','opening' from public.profiles;

create function private.audit_coin_balance() returns trigger
language plpgsql security definer set search_path='' as $$
declare v_source text; v_reason text;
begin
 if TG_OP='INSERT' then
  insert into public.coin_transactions(player_id,amount,balance_after,reason,source_ref)
   values(new.id,new.coins,new.coins,'opening','opening');
 elsif new.coins<>old.coins then
  v_source:=nullif(current_setting('app.coin_source',true),'');
  perform set_config('app.coin_source','',true);
  v_reason:=case split_part(v_source,':',1) when 'match' then 'match'
   when 'rewarded_ad' then 'rewarded_ad' when 'purchase' then 'purchase' else 'adjustment' end;
  v_source:=coalesce(v_source,'adjustment:'||gen_random_uuid()::text);
  insert into public.coin_transactions(player_id,amount,balance_after,reason,source_ref)
   values(new.id,new.coins-old.coins,new.coins,v_reason,v_source);
 end if;
 return new;
end;$$;
revoke all on function private.audit_coin_balance() from public,anon,authenticated;
create trigger audit_coin_balance after insert or update of coins on public.profiles
 for each row execute function private.audit_coin_balance();

create function private.cosmetic_projection(p_user uuid) returns jsonb
language sql stable set search_path='' as $$
 select coalesce(jsonb_object_agg(e.slot,jsonb_build_object('id',c.id,'asset_ref',c.asset_ref,
 'name_vi',c.name_vi,'name_en',c.name_en)),'{}'::jsonb)
 from public.cosmetic_equipment e join public.cosmetic_catalog c on c.id=e.item_id where e.player_id=p_user;
$$;
revoke all on function private.cosmetic_projection(uuid) from public,anon,authenticated;

create function public.get_my_economy() returns jsonb
language plpgsql security definer stable set search_path='' as $$
declare u uuid:=auth.uid();begin
 if u is null then raise exception 'authentication_required';end if;
 perform private.assert_profile(u);
 return jsonb_build_object('profile',private.profile_snapshot(u),
 'items',(select coalesce(jsonb_agg(to_jsonb(c)||jsonb_build_object(
 'owned',c.is_free or i.item_id is not null,'equipped',
 case when c.is_free then p.avatar_id=c.id and not exists(select 1 from public.cosmetic_equipment where player_id=u and slot='avatar')
 else exists(select 1 from public.cosmetic_equipment where player_id=u and item_id=c.id) end,
 'acquired_at',i.acquired_at,'acquisition_source',i.source) order by c.display_order,c.id),'[]'::jsonb)
 from public.cosmetic_catalog c cross join public.profiles p
 left join public.cosmetic_inventory i on i.player_id=u and i.item_id=c.id
 where p.id=u and (c.is_active or c.is_free or i.item_id is not null)));
end;$$;

create function public.purchase_cosmetic(p_item_id text,p_request_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();p public.profiles;c public.cosmetic_catalog;r public.cosmetic_purchases;v_charge integer;
begin
 if u is null then raise exception 'authentication_required';end if;
 if p_request_id is null then raise exception 'invalid_purchase_request';end if;
 -- Profile first: same row lock used by match and verified-ad balance mutations.
 select * into p from public.profiles where id=u for update;
 if not found then raise exception 'profile_required';end if;
 select * into r from public.cosmetic_purchases where player_id=u and request_id=p_request_id;
 if found then
  if r.item_id is distinct from p_item_id then raise exception 'purchase_request_conflict';end if;
  return jsonb_build_object('receipt',to_jsonb(r),'economy',public.get_my_economy());
 end if;
 select * into c from public.cosmetic_catalog where id=p_item_id for share;
 if not found then raise exception 'cosmetic_not_found';end if;
 if not c.is_active then raise exception 'cosmetic_unavailable';end if;
 v_charge:=case when c.is_free or exists(select 1 from public.cosmetic_inventory where player_id=u and item_id=c.id) then 0 else c.price end;
 if p.coins<v_charge then raise exception 'insufficient_coins';end if;
 insert into public.cosmetic_purchases(player_id,request_id,item_id,charged,balance_after)
 values(u,p_request_id,c.id,v_charge,p.coins-v_charge) returning * into r;
 if not c.is_free then
  insert into public.cosmetic_inventory(player_id,item_id,source) values(u,c.id,'coin_purchase')
   on conflict(player_id,item_id) do nothing;
 end if;
 if v_charge>0 then
  perform set_config('app.coin_source','purchase:'||p_request_id::text,true);
  update public.profiles set coins=coins-v_charge where id=u;
 end if;
 return jsonb_build_object('receipt',to_jsonb(r),'economy',public.get_my_economy());
end;$$;

create function public.equip_cosmetic(p_slot text,p_item_id text default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();c public.cosmetic_catalog;
begin
 if u is null then raise exception 'authentication_required';end if;
 if p_slot is null or p_slot not in ('avatar','frame','title') then raise exception 'invalid_cosmetic_slot';end if;
 perform 1 from public.profiles where id=u for update;
 if not found then raise exception 'profile_required';end if;
 if p_item_id is null then
  delete from public.cosmetic_equipment where player_id=u and slot=p_slot;
 else
  select * into c from public.cosmetic_catalog where id=p_item_id for share;
  if not found then raise exception 'cosmetic_not_found';end if;
  if c.kind<>p_slot then raise exception 'invalid_cosmetic_slot';end if;
  if not c.is_free and not exists(select 1 from public.cosmetic_inventory where player_id=u and item_id=c.id) then raise exception 'cosmetic_not_owned';end if;
  if c.is_free then
   update public.profiles set avatar_id=c.id where id=u;
   delete from public.cosmetic_equipment where player_id=u and slot='avatar';
  else
   insert into public.cosmetic_equipment(player_id,slot,item_id) values(u,p_slot,c.id)
   on conflict(player_id,slot) do update set item_id=excluded.item_id,equipped_at=clock_timestamp();
  end if;
 end if;
 update public.profiles set updated_at=clock_timestamp() where id=u;
 return public.get_my_economy();
end;$$;

create function public.get_my_coin_history(p_limit integer default 20,p_before_id bigint default null)
returns jsonb language plpgsql security definer stable set search_path='' as $$
declare u uuid:=auth.uid();v_items jsonb;v_next bigint;
begin
 if u is null then raise exception 'authentication_required';end if;
 if p_limit is null or p_limit<1 or p_limit>50 then raise exception 'invalid_history_limit';end if;
 select coalesce(jsonb_agg(to_jsonb(t) order by t.id desc),'[]'::jsonb),min(t.id) into v_items,v_next
 from (select id,amount,balance_after,reason,source_ref,created_at from public.coin_transactions
 where player_id=u and (p_before_id is null or id<p_before_id) order by id desc limit p_limit)t;
 return jsonb_build_object('items',v_items,'next_id',case when exists(select 1 from public.coin_transactions where player_id=u and id<v_next) then v_next end);
end;$$;

revoke all on function public.get_my_economy(),public.purchase_cosmetic(text,uuid),
 public.equip_cosmetic(text,text),public.get_my_coin_history(integer,bigint) from public,anon,authenticated;
grant execute on function public.get_my_economy(),public.purchase_cosmetic(text,uuid),
 public.equip_cosmetic(text,text),public.get_my_coin_history(integer,bigint) to authenticated;

-- Existing match reward implementation, unchanged amounts/idempotency.
create or replace function private.resolve_game_result(p_game_id uuid,p_winner text,p_reason text,p_now timestamptz)
returns void language plpgsql security definer set search_path='' as $$
declare r record;v_xp integer;v_coins integer;v_correct boolean;v_new_xp integer;v_new_coins integer;v_new_level integer;v_inserted bigint;v_decisive bigint;
begin
  if p_winner not in('normal','impostor') then raise exception 'invalid_winner' using errcode='P0001';end if;
  update public.games set status='result',winner_team=p_winner,result_reason=p_reason,finished_at=p_now,
    phase_started_at=p_now,phase_ends_at=null,revision=revision+1 where id=p_game_id and status<>'result';
  if not found then return;end if;
  select id into v_decisive from public.voting_rounds where game_id=p_game_id and status='completed' order by round_number desc limit 1;
  for r in select gp.player_id,gp.role,g.eliminated_player_id from public.game_players gp join public.games g on g.id=gp.game_id where gp.game_id=p_game_id loop
    v_correct:=exists(select 1 from public.votes v join public.game_players target on target.game_id=p_game_id and target.player_id=v.target_id
      where v.voting_round_id=v_decisive and v.voter_id=r.player_id and target.role='impostor');
    v_xp:=0;
    if r.role='normal' then
      if (select role from public.game_players where game_id=p_game_id and player_id=r.eliminated_player_id)='impostor' then v_xp:=v_xp+100;end if;
      if v_correct then v_xp:=v_xp+30;end if;
      if p_winner='normal' then v_xp:=v_xp+50;end if;
    elsif p_reason='normal_eliminated' then v_xp:=150;
    elsif p_reason='impostor_final_guess_correct' and r.player_id=r.eliminated_player_id then v_xp:=120;end if;
    v_coins:=10+case when r.role=p_winner then 10 else 0 end;
    insert into public.game_rewards(game_id,player_id,xp_delta,coins_delta) values(p_game_id,r.player_id,v_xp,v_coins)
      on conflict(game_id,player_id) do nothing returning id into v_inserted;
    if v_inserted is not null then
      perform set_config('app.coin_source','match:'||v_inserted::text,true);
      update public.profiles set xp=xp+v_xp,coins=coins+v_coins,level=((xp+v_xp)/500)+1,
        games_played=games_played+1,games_won=games_won+case when r.role=p_winner then 1 else 0 end,
        normal_wins=normal_wins+case when r.role='normal' and p_winner='normal' then 1 else 0 end,
        impostor_wins=impostor_wins+case when r.role='impostor' and p_winner='impostor' then 1 else 0 end,
        correct_votes=correct_votes+case when v_correct then 1 else 0 end
        where id=r.player_id returning xp,coins,level into v_new_xp,v_new_coins,v_new_level;
      update public.game_rewards set resulting_xp=v_new_xp,resulting_coins=v_new_coins,resulting_level=v_new_level where id=v_inserted;
    end if;
    v_inserted:=null;
  end loop;
end;$$;

-- Existing M12 verified SSV path, audit source only.
create or replace function public.process_verified_ad_reward(
 p_challenge text,p_provider text,p_provider_event_id text,p_ad_unit text,
 p_occurred_at timestamptz,p_payload_hash text
) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_hash text; v_ch public.ad_reward_challenges; v_existing public.ad_rewards;
 v_now timestamptz; v_day timestamptz; v_used integer; v_status text;
begin
 if auth.role() is distinct from 'service_role' then raise exception 'verification_required'; end if;
 if p_provider is distinct from 'admob' or p_challenge is null or p_challenge !~ '^[0-9a-f]{64}$'
  or p_provider_event_id is null or p_provider_event_id !~ '^[0-9a-fA-F]{8,200}$'
  or p_ad_unit is null or char_length(p_ad_unit) not between 1 and 200
  or p_occurred_at is null or not isfinite(p_occurred_at)
  or p_payload_hash is null or p_payload_hash !~ '^[0-9a-f]{64}$'
 then raise exception 'invalid_reward_event'; end if;
 v_hash:=encode(extensions.digest(p_challenge,'sha256'),'hex');
 -- Serialize identical transactions, including attempts using different challenges.
 perform pg_advisory_xact_lock(hashtextextended('admob:'||p_provider_event_id,0));
 select * into v_existing from public.ad_rewards where provider='admob' and provider_event_id=p_provider_event_id;
 if found then
  if v_existing.challenge_hash is distinct from v_hash or v_existing.ad_unit is distinct from p_ad_unit
   or v_existing.payload_hash is distinct from p_payload_hash or v_existing.provider_occurred_at is distinct from p_occurred_at
  then raise exception 'reward_event_conflict'; end if;
  return jsonb_build_object('status',v_existing.status,'duplicate',true,'credited_now',0);
 end if;
 select * into v_ch from public.ad_reward_challenges where token_hash=v_hash for update;
 if not found then raise exception 'challenge_not_found'; end if;
 if v_ch.consumed_at is not null then raise exception 'challenge_consumed'; end if;
 perform 1 from public.profiles where id=v_ch.player_id for update;
 if not found then raise exception 'profile_not_found'; end if;
 v_now:=clock_timestamp();
 if v_ch.expires_at<=v_now then raise exception 'challenge_expired'; end if;
 if p_occurred_at<v_ch.created_at-interval '5 minutes' or p_occurred_at>v_now+interval '5 minutes'
 then raise exception 'invalid_reward_timestamp'; end if;
 v_day:=date_trunc('day',v_now at time zone 'UTC') at time zone 'UTC';
 select count(*) into v_used from public.ad_rewards where player_id=v_ch.player_id and status='granted'
  and granted_at>=v_day and granted_at<v_day+interval '24 hours';
 v_status:=case when v_used<private.rewarded_daily_maximum() then 'granted' else 'daily_limit_reached' end;
 insert into public.ad_rewards(player_id,provider,provider_event_id,status,granted_at,challenge_hash,ad_unit,provider_occurred_at,payload_hash)
 values(v_ch.player_id,'admob',p_provider_event_id,v_status,case when v_status='granted' then v_now end,
  v_hash,p_ad_unit,p_occurred_at,p_payload_hash);
 update public.ad_reward_challenges set consumed_at=v_now where token_hash=v_hash;
 if v_status='granted' then
  perform set_config('app.coin_source','rewarded_ad:'||p_provider_event_id,true);
  update public.profiles set coins=coins+50 where id=v_ch.player_id; end if;
 return jsonb_build_object('status',v_status,'duplicate',false,'credited_now',case when v_status='granted' then 50 else 0 end);
end; $$;

alter function private.profile_snapshot(uuid) rename to profile_snapshot_before_cosmetics;
create function private.profile_snapshot(p_user uuid) returns jsonb language sql stable set search_path='' as $$
select private.profile_snapshot_before_cosmetics(p_user)||jsonb_build_object('cosmetics',private.cosmetic_projection(p_user));$$;
revoke all on function private.profile_snapshot(uuid),private.profile_snapshot_before_cosmetics(uuid) from public,anon,authenticated;

alter function private.room_snapshot(uuid) rename to room_snapshot_before_cosmetics;
create function private.room_snapshot(p_room_id uuid) returns jsonb language sql stable set search_path='' as $$
select jsonb_set(v,'{members}',coalesce((select jsonb_agg(e||jsonb_build_object('cosmetics',private.cosmetic_projection((e->>'player_id')::uuid)) order by ord)
   from jsonb_array_elements(v->'members') with ordinality as x(e,ord)),'[]'::jsonb)) from (select private.room_snapshot_before_cosmetics(p_room_id) v)b;$$;
revoke all on function private.room_snapshot(uuid),private.room_snapshot_before_cosmetics(uuid) from public,anon,authenticated;

alter function private.game_snapshot(uuid) rename to game_snapshot_before_cosmetics;
create function private.game_snapshot(p_game_id uuid) returns jsonb language sql stable set search_path='' as $$
select jsonb_set(v,'{participants}',coalesce((select jsonb_agg(e||jsonb_build_object('cosmetics',private.cosmetic_projection((e->>'player_id')::uuid)) order by ord)
   from jsonb_array_elements(v->'participants') with ordinality as x(e,ord)),'[]'::jsonb)) from (select private.game_snapshot_before_cosmetics(p_game_id) v)b;$$;
revoke all on function private.game_snapshot(uuid),private.game_snapshot_before_cosmetics(uuid) from public,anon,authenticated;

-- Selecting a different free avatar through the existing profile editor clears
-- the paid avatar overlay; frame/title remain untouched.
create function private.clear_avatar_overlay() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.avatar_id is distinct from old.avatar_id then
  delete from public.cosmetic_equipment where player_id=new.id and slot='avatar';
 end if;
 return new;
end;$$;
revoke all on function private.clear_avatar_overlay() from public,anon,authenticated;
create trigger clear_avatar_overlay after update of avatar_id on public.profiles
 for each row execute function private.clear_avatar_overlay();

-- Protect catalog identity so existing ownership/slots cannot change meaning.
create function private.validate_cosmetic_catalog() returns trigger
language plpgsql set search_path='' as $$
begin
 if new.id<>old.id or new.kind<>old.kind or new.is_free<>old.is_free then
  raise exception 'cosmetic_identity_immutable';
 end if;
 new.updated_at:=clock_timestamp();
 return new;
end;$$;
revoke all on function private.validate_cosmetic_catalog() from public,anon,authenticated;
create trigger validate_cosmetic_catalog before update on public.cosmetic_catalog
 for each row execute function private.validate_cosmetic_catalog();

-- A response from a statement waiting on the profile lock must sort AFTER the
-- transaction it waited for, not by the earlier statement start time.
create function private.monotonic_profile_timestamp() returns trigger
language plpgsql set search_path='' as $$
begin
 new.updated_at:=greatest(clock_timestamp(),old.updated_at+interval '1 microsecond');
 return new;
end;$$;
revoke all on function private.monotonic_profile_timestamp() from public,anon,authenticated;
create trigger z_monotonic_profile_timestamp before update on public.profiles
 for each row execute function private.monotonic_profile_timestamp();
