-- M19 source only. Rehearse the complete chain in M20 before any rollout.
-- A tombstone is pseudonymous, NOT anonymous; retention approval is required.
alter table public.profiles drop constraint profiles_id_fkey;
create table public.account_deletions (
 player_id uuid primary key, request_id uuid not null unique,
 state text not null check(state in('access_revoked','auth_removed')),
 requested_at timestamptz not null default clock_timestamp(), gameplay_cleaned_at timestamptz, auth_removed_at timestamptz
);
create table public.deletion_verifications (
 player_id uuid primary key references auth.users(id) on delete cascade,
 session_id uuid not null, token_hash text not null, expires_at timestamptz not null
);
do $$declare t text;begin
 foreach t in array array['account_deletions','deletion_verifications'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('alter table public.%I force row level security',t);
 execute format('revoke all on public.%I from public,anon,authenticated',t);
 end loop;
end;$$;
create function private.account_available() returns boolean language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and exists(select 1 from auth.users where id=auth.uid())
 and not exists(select 1 from public.account_deletions where player_id=auth.uid());
$$;
create function private.assert_account_access() returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.role()='service_role' then return;end if;
 if auth.uid() is null then raise exception 'authentication_required';end if;
 perform pg_advisory_xact_lock_shared(190019,1);
 perform pg_advisory_xact_lock_shared(hashtextextended('account:'||auth.uid()::text,19));
 if not private.account_available() then raise exception 'account_unavailable';end if;
end;$$;
revoke all on function private.account_available(),private.assert_account_access() from public,anon,authenticated;
grant execute on function private.account_available() to authenticated;
-- Gate ALL existing authenticated RPCs, including reads. Private implementations
-- retain their OIDs/dependencies; public signatures/defaults remain compatible.
-- New RPCs must explicitly apply the same guard. No PostgREST hook dependency.
do $$declare p record; args text; ident text; result text; callargs text; internal text; body text;begin
 for p in select p.* from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='public' and p.prokind='f' and p.prorettype not in('trigger'::regtype,'event_trigger'::regtype)
 and has_function_privilege('authenticated',p.oid,'EXECUTE') loop
 args:=pg_get_function_arguments(p.oid); ident:=pg_get_function_identity_arguments(p.oid); result:=pg_get_function_result(p.oid);
 select coalesce(string_agg('$'||i::text,',' order by i),'') into callargs from generate_series(1,p.pronargs)i;
 internal:='lifecycle_'||p.oid::text;
 execute format('alter function public.%I(%s) rename to %I',p.proname,ident,internal);
 execute format('alter function public.%I(%s) set schema private',internal,ident);
 execute format('revoke all on function private.%I(%s) from public,anon,authenticated',internal,ident);
 body:='begin perform private.assert_account_access(); ';
 if p.proretset then body:=body||format('return query select * from private.%I(%s);',internal,callargs);
 elsif p.prorettype='void'::regtype then body:=body||format('perform private.%I(%s); return;',internal,callargs);
 else body:=body||format('return private.%I(%s);',internal,callargs);end if;
 body:=body||' end;';
 execute format('create function public.%I(%s) returns %s language plpgsql security definer set search_path='''' as %L',p.proname,args,result,body);
 execute format('revoke all on function public.%I(%s) from public,anon',p.proname,ident);
 execute format('grant execute on function public.%I(%s) to authenticated',p.proname,ident);
 end loop;
end;$$;
-- Direct table/realtime access must also reject already-issued access tokens.
do $$declare t record;begin
 for t in select n.nspname,c.relname from pg_class c join pg_namespace n on n.oid=c.relnamespace
 where c.relkind='r' and c.relrowsecurity and n.nspname in('public','realtime') loop
 execute format('create policy lifecycle_access on %I.%I as restrictive for all to authenticated using(private.account_available()) with check(private.account_available())',t.nspname,t.relname);
 end loop;
end;$$;
-- Profile creation may only refer to a live Auth identity after FK detachment.
create function private.profile_identity_guard() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from auth.users where id=new.id) or exists(select 1 from public.account_deletions where player_id=new.id)
 then raise exception 'account_unavailable';end if;return new;
end;$$;
create trigger profile_identity_guard before insert on public.profiles for each row execute function private.profile_identity_guard();
revoke all on function private.profile_identity_guard() from public,anon,authenticated;
-- A short-lived confirmation is bound to the verified session, not a public code.
-- Possession of the current live session is the equivalent verification for guests.
create function public.prepare_account_deletion() returns jsonb language plpgsql security definer set search_path='' as $$
declare t text;s uuid:=(auth.jwt()->>'session_id')::uuid;begin
 perform private.assert_account_access();
 if coalesce((auth.jwt()->>'iat')::bigint,0) < extract(epoch from clock_timestamp()-interval '5 minutes') or coalesce((auth.jwt()->>'iat')::bigint,0) > extract(epoch from clock_timestamp()+interval '1 minute') then raise exception 'identity_verification_required';end if;
 if s is null or not exists(select 1 from auth.sessions where id=s and user_id=auth.uid()) then raise exception 'identity_verification_required';end if;
 if exists(select 1 from public.administrators where user_id=auth.uid()) then raise exception 'administrator_deprovision_required';end if;
 t:=encode(extensions.gen_random_bytes(32),'hex');
 insert into public.deletion_verifications values(auth.uid(),s,encode(extensions.digest(t,'sha256'),'hex'),clock_timestamp()+interval '5 minutes')
 on conflict(player_id) do update set session_id=excluded.session_id,token_hash=excluded.token_hash,expires_at=excluded.expires_at;
 return jsonb_build_object('confirmation',t,'expires_in',300);
end;$$;
create function public.request_account_deletion(p_request_id uuid,p_confirmation text) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();v public.account_deletions;r public.rooms;begin
 if u is null or p_request_id is null then raise exception 'authentication_required';end if;
 perform pg_advisory_xact_lock(190019,1);
 perform pg_advisory_xact_lock_shared(170017,1);
 perform pg_advisory_xact_lock(hashtextextended('account:'||u::text,19));
 select * into v from public.account_deletions where player_id=u;
 if found then return jsonb_build_object('state',v.state,'request_id',v.request_id);end if;
 if exists(select 1 from public.administrators where user_id=u) then raise exception 'administrator_deprovision_required';end if;
 if not exists(select 1 from auth.sessions where id=(auth.jwt()->>'session_id')::uuid and user_id=u)
 or not exists(select 1 from public.deletion_verifications where player_id=u and session_id=(auth.jwt()->>'session_id')::uuid
 and expires_at>clock_timestamp() and token_hash=encode(extensions.digest(p_confirmation,'sha256'),'hex'))
 then raise exception 'identity_verification_required';end if;
 -- Normal leave semantics only outside active games; no gameplay rule changes.
 select rr.* into r from public.rooms rr join public.room_players rp on rp.room_id=rr.id where rp.player_id=u and rp.left_at is null for update of rr;
 if found and r.status<>'in_game' then perform public.leave_room();end if;
 insert into public.account_deletions(player_id,request_id,state) values(u,p_request_id,'access_revoked');
 delete from public.deletion_verifications where player_id=u;
 update public.profiles set username='Deleted player',avatar_id='avatar_01' where id=u;
 -- Retain reserved player_code permanently; disable all discovery/boards.
 update public.social_profiles set allow_requests=false,allow_invites=false,global_board=false,friends_board=false where player_id=u;
 delete from public.social_relationships where u in(a,b);
 delete from public.social_blocks where u in(owner_id,target_id);
 delete from public.social_invites where u in(sender,recipient);
 delete from public.social_notifications where recipient=u or actor=u;
 delete from public.social_attempts where player_id=u;
 delete from public.report_attempts where player_id=u;
 delete from public.cosmetic_equipment where player_id=u;
 delete from public.cosmetic_inventory where player_id=u;
 delete from public.player_achievements where player_id=u;
 -- Transaction references, match rows, reports/audit remain restricted evidence.
 perform private.cleanup_deleted_personal_data(u);
 return jsonb_build_object('state','access_revoked','request_id',p_request_id);
end;$$;
create function public.account_deletion_status() returns jsonb language sql security definer set search_path='' as $$
 select jsonb_build_object('state',state,'request_id',request_id) from public.account_deletions where player_id=auth.uid();
$$;
create function public.finish_account_deletion(p_player uuid) returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.role() is distinct from 'service_role' then raise exception 'verification_required';end if;
 perform pg_advisory_xact_lock(190019,1);
 perform pg_advisory_xact_lock(hashtextextended('account:'||p_player::text,19));
 if exists(select 1 from auth.users where id=p_player) then raise exception 'auth_removal_pending';end if;
 update public.account_deletions set state='auth_removed',auth_removed_at=coalesce(auth_removed_at,clock_timestamp()) where player_id=p_player;
 if not found then raise exception 'deletion_request_required';end if;
 return jsonb_build_object('state','auth_removed');
end;$$;
revoke all on function public.prepare_account_deletion(),public.request_account_deletion(uuid,text),public.account_deletion_status(),public.finish_account_deletion(uuid) from public,anon,authenticated;
grant execute on function public.prepare_account_deletion(),public.request_account_deletion(uuid,text),public.account_deletion_status() to authenticated;
grant execute on function public.finish_account_deletion(uuid) to service_role;
-- Serialize provider processing against deletion, without changing verification.
alter function public.process_verified_ad_reward(text,text,text,text,timestamptz,text) rename to process_verified_ad_reward_m12;
revoke all on function public.process_verified_ad_reward_m12(text,text,text,text,timestamptz,text) from public,anon,authenticated,service_role;
alter table public.ad_rewards drop constraint ad_rewards_status_check;
alter table public.ad_rewards add constraint ad_rewards_status_check check(status in('granted','daily_limit_reached','account_deleted'));
create function public.process_verified_ad_reward(p_challenge text,p_provider text,p_provider_event_id text,p_ad_unit text,p_occurred_at timestamptz,p_payload_hash text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid;h text;r public.ad_rewards;begin
 if auth.role() is distinct from 'service_role' then raise exception 'verification_required';end if;
 perform pg_advisory_xact_lock_shared(190019,1);
 h:=encode(extensions.digest(p_challenge,'sha256'),'hex');
 select player_id into u from public.ad_reward_challenges where token_hash=h;
 if u is not null then perform pg_advisory_xact_lock_shared(hashtextextended('account:'||u::text,19));end if;
 if exists(select 1 from public.account_deletions where player_id=u) then
  if p_provider is distinct from 'admob' or p_provider_event_id !~ '^[0-9a-fA-F]{8,200}$' or p_provider_event_id is null
   or p_ad_unit is null or length(p_ad_unit) not between 1 and 200 or p_occurred_at is null or not isfinite(p_occurred_at)
   or p_payload_hash is null or p_payload_hash !~ '^[0-9a-f]{64}$' then raise exception 'invalid_reward_event';end if;
  perform pg_advisory_xact_lock(hashtextextended('admob:'||p_provider_event_id,0));
  select * into r from public.ad_rewards where provider='admob' and provider_event_id=p_provider_event_id;
  if found then
   if r.challenge_hash is distinct from h or r.ad_unit is distinct from p_ad_unit or r.payload_hash is distinct from p_payload_hash or r.provider_occurred_at is distinct from p_occurred_at then raise exception 'reward_event_conflict';end if;
   return jsonb_build_object('status',r.status,'duplicate',true,'credited_now',0);
  end if;
  perform 1 from public.ad_reward_challenges where token_hash=h and consumed_at is null for update;
  if not found then raise exception 'challenge_consumed';end if;
  insert into public.ad_rewards(player_id,provider,provider_event_id,status,challenge_hash,ad_unit,provider_occurred_at,payload_hash)
   values(u,'admob',p_provider_event_id,'account_deleted',h,p_ad_unit,p_occurred_at,p_payload_hash);
  update public.ad_reward_challenges set consumed_at=clock_timestamp() where token_hash=h;
  return jsonb_build_object('status','account_deleted','duplicate',false,'credited_now',0);
 end if;
 return public.process_verified_ad_reward_m12(p_challenge,p_provider,p_provider_event_id,p_ad_unit,p_occurred_at,p_payload_hash);
end;$$;
revoke all on function public.process_verified_ad_reward(text,text,text,text,timestamptz,text) from public,anon,authenticated;
grant execute on function public.process_verified_ad_reward(text,text,text,text,timestamptz,text) to service_role;
-- Purchase sources remain bound to the original tombstone; refunds still apply.
-- Access is permanently denied, so recording provider truth grants no usable access.
-- Block any later profile update from restoring personal data ; historical reward accounting remains consistent.
create function private.keep_deleted_profile() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if exists(select 1 from public.account_deletions where player_id=new.id) then
 if new.coins<>old.coins and coalesce(split_part(current_setting('app.coin_source',true),':',1),'') not in('match','account_deletion') then raise exception 'account_unavailable';end if;
 new.username:='Deleted player';new.avatar_id:='avatar_01';
 end if;return new;
end;$$;
create trigger keep_deleted_profile before update on public.profiles for each row execute function private.keep_deleted_profile();
revoke all on function private.keep_deleted_profile() from public,anon,authenticated;
-- Trusted reconciliation advances only EXISTING due timers; no forced outcome.
-- It never returns a game snapshot, role, clue or secret.
create function public.reconcile_deleted_game(p_player uuid) returns void language plpgsql security definer set search_path='' as $$
declare claims text:=current_setting('request.jwt.claims',true);begin
 if auth.role() is distinct from 'service_role' or not exists(select 1 from public.account_deletions where player_id=p_player)
 then raise exception 'verification_required';end if;
 perform pg_advisory_xact_lock(190019,1);
 perform pg_advisory_xact_lock(hashtextextended('account:'||p_player::text,19));
 perform set_config('request.jwt.claims',jsonb_build_object('sub',p_player,'role','service_role')::text,true);
 if exists(select 1 from public.game_players where player_id=p_player) then perform public.advance_game_if_due();end if;
 if not exists(select 1 from public.games g join public.game_players gp on gp.game_id=g.id where gp.player_id=p_player and g.status<>'result')
 then perform public.leave_room();end if;
 perform private.cleanup_deleted_personal_data(p_player);
 perform set_config('request.jwt.claims',coalesce(claims,''),true);
end;$$;
revoke all on function public.reconcile_deleted_game(uuid) from public,anon,authenticated;
grant execute on function public.reconcile_deleted_game(uuid) to service_role;
create function private.prevent_deleted_social_insert() returns trigger language plpgsql security definer set search_path='' as $$
declare k text;v jsonb:=to_jsonb(new);begin
 foreach k in array array['player_id','a','b','owner_id','target_id','sender','recipient','actor','user_id'] loop
 if v->>k is not null then
 perform pg_advisory_xact_lock_shared(hashtextextended('account:'||(v->>k),19));
 end if;
 if v->>k is not null and exists(select 1 from public.account_deletions where player_id=(v->>k)::uuid) then
  if TG_TABLE_NAME in('social_notifications','player_achievements') then return null;end if;
  raise exception 'account_unavailable';
 end if;end loop;return new;
end;$$;
do $$declare t text;begin
 foreach t in array array['social_relationships','social_blocks','social_invites','social_notifications','player_achievements','administrators'] loop
 execute format('create trigger prevent_deleted_social_insert before insert or update on public.%I for each row execute function private.prevent_deleted_social_insert()',t);
 end loop;
end;$$;
revoke all on function private.prevent_deleted_social_insert() from public,anon,authenticated;
create function private.cleanup_deleted_personal_data(p_player uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.account_deletions where player_id=p_player) then return;end if;
 -- Preserve clues until the active match is over; erase text, retain turn integrity.
 update public.clues c set clue_text='[deleted]' from public.games g where c.game_id=g.id and g.status='result' and c.player_id=p_player and c.clue_text<>'[deleted]';
 if not exists(select 1 from public.game_players gp join public.games g on g.id=gp.game_id where gp.player_id=p_player and g.status<>'result') then
  perform set_config('app.coin_source','account_deletion:'||p_player::text,true);
  update public.profiles set coins=0,xp=0,level=1,games_played=0,games_won=0,normal_wins=0,impostor_wins=0,correct_votes=0 where id=p_player;
  update public.account_deletions set gameplay_cleaned_at=coalesce(gameplay_cleaned_at,clock_timestamp()) where player_id=p_player;
 end if;
end;$$;
revoke all on function private.cleanup_deleted_personal_data(uuid) from public,anon,authenticated;

grant select on public.account_deletions to service_role;
-- Lease spans the external Auth API boundary; retries become eligible after expiry.
alter table public.account_deletions add column processing_until timestamptz,
 add column last_attempt_at timestamptz;
create function public.claim_account_deletion(p_player uuid) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if auth.role() is distinct from 'service_role' then raise exception 'verification_required';end if;
 update public.account_deletions set processing_until=clock_timestamp()+interval '2 minutes',last_attempt_at=clock_timestamp()
 where player_id=p_player and(processing_until is null or processing_until<=clock_timestamp());
 return found;
end;$$;
revoke all on function public.claim_account_deletion(uuid) from public,anon,authenticated;
grant execute on function public.claim_account_deletion(uuid) to service_role;
create index deletion_reconciliation_queue on public.account_deletions(last_attempt_at nulls first,requested_at)
 where state<>'auth_removed' or gameplay_cleaned_at is null;

-- Preserve RC provider truth/order/ownership while sharing lifecycle lock order.
alter function public.process_verified_entitlement_event(uuid,text,text,text,boolean,timestamptz) rename to process_verified_entitlement_event_m12;
revoke all on function public.process_verified_entitlement_event_m12(uuid,text,text,text,boolean,timestamptz) from public,anon,authenticated,service_role;
create function public.process_verified_entitlement_event(p_player_id uuid,p_provider text,p_provider_event_id text,p_source_transaction_id text,p_active boolean,p_provider_occurred_at timestamptz)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.role() is distinct from 'service_role' then raise exception 'verification_required';end if;
 perform pg_advisory_xact_lock_shared(190019,1);
 perform pg_advisory_xact_lock_shared(hashtextextended('account:'||p_player_id::text,19));
 return public.process_verified_entitlement_event_m12(p_player_id,p_provider,p_provider_event_id,p_source_transaction_id,p_active,p_provider_occurred_at);
end;$$;
revoke all on function public.process_verified_entitlement_event(uuid,text,text,text,boolean,timestamptz) from public,anon,authenticated;
grant execute on function public.process_verified_entitlement_event(uuid,text,text,text,boolean,timestamptz) to service_role;
