-- M12: one-time SSV challenges and 10 successful grants per UTC processing day.
-- M11 migration remains immutable. No client can choose a reward recipient.
create table public.ad_reward_challenges (
  token_hash text primary key check (token_hash ~ '^[0-9a-f]{64}$'),
  player_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default clock_timestamp(),
  expires_at timestamptz not null,
  consumed_at timestamptz,
  check (expires_at > created_at)
);
create index ad_reward_challenges_player_idx on public.ad_reward_challenges(player_id, created_at);
alter table public.ad_reward_challenges enable row level security;
alter table public.ad_reward_challenges force row level security;
revoke all on public.ad_reward_challenges from public, anon, authenticated;

alter table public.ad_rewards
  add column challenge_hash text unique references public.ad_reward_challenges(token_hash),
  add column ad_unit text,
  add column provider_occurred_at timestamptz,
  add column payload_hash text;

create function private.rewarded_daily_maximum() returns integer
language sql immutable set search_path='' as $$ select 10; $$;
revoke all on function private.rewarded_daily_maximum() from public,anon,authenticated;

create or replace function public.get_my_monetization_state() returns jsonb
language plpgsql security definer stable set search_path='' as $$
declare v_user uuid:=auth.uid(); v_used integer; v_remove_ads boolean;
 v_now timestamptz:=statement_timestamp(); v_day timestamptz;
 v_max integer:=private.rewarded_daily_maximum();
begin
 if v_user is null then raise exception 'authentication_required'; end if;
 v_day:=date_trunc('day',v_now at time zone 'UTC') at time zone 'UTC';
 select count(*)::integer into v_used from public.ad_rewards where player_id=v_user
  and status='granted' and granted_at>=v_day and granted_at<v_day+interval '24 hours';
 select coalesce(bool_or(active),false) into v_remove_ads from public.player_entitlements
  where player_id=v_user and entitlement_type='remove_ads';
 return jsonb_build_object('remove_ads',v_remove_ads,'rewarded_daily_maximum',v_max,
  'rewarded_used_today',v_used,'rewarded_remaining_today',greatest(0,v_max-v_used),
  'can_watch_rewarded_ad',v_used<v_max,'day_resets_at',v_day+interval '24 hours');
end; $$;

create function public.create_ad_reward_challenge() returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_token text; v_now timestamptz:=clock_timestamp(); v_count integer;
begin
 if v_user is null then raise exception 'authentication_required'; end if;
 perform 1 from public.profiles where id=v_user for update;
 if not found then raise exception 'profile_not_found'; end if;
 -- Bound issuance/storage abuse; challenges are not daily reward slots.
 select count(*) into v_count from public.ad_reward_challenges
  where player_id=v_user and created_at>v_now-interval '1 hour';
 if v_count>=30 then raise exception 'challenge_rate_limited'; end if;
 v_token:=encode(extensions.gen_random_bytes(32),'hex');
 insert into public.ad_reward_challenges(token_hash,player_id,created_at,expires_at)
 values(encode(extensions.digest(v_token,'sha256'),'hex'),v_user,v_now,v_now+interval '60 minutes');
 return jsonb_build_object('challenge',v_token,'expires_at',v_now+interval '60 minutes');
end; $$;

-- Remove the old service endpoint too: it must not bypass challenge binding.
drop function public.process_verified_ad_reward(uuid,text,text);
create function public.process_verified_ad_reward(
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
 if v_status='granted' then update public.profiles set coins=coins+50 where id=v_ch.player_id; end if;
 return jsonb_build_object('status',v_status,'duplicate',false,'credited_now',case when v_status='granted' then 50 else 0 end);
end; $$;
revoke all on function public.create_ad_reward_challenge() from public,anon,authenticated;
grant execute on function public.create_ad_reward_challenge() to authenticated;
revoke all on function public.process_verified_ad_reward(text,text,text,text,timestamptz,text) from public,anon,authenticated;
grant execute on function public.process_verified_ad_reward(text,text,text,text,timestamptz,text) to service_role;
