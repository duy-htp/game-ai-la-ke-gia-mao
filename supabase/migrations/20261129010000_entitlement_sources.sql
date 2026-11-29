-- M12: independent purchase sources; refunding one purchase must not revoke
-- another valid store purchase. Existing M11 migrations remain immutable.
create table public.entitlement_sources (
  provider text not null,
  source_transaction_id text not null,
  player_id uuid not null references public.profiles(id) on delete cascade,
  active boolean not null,
  provider_occurred_at timestamptz not null,
  primary key(provider, source_transaction_id)
);
alter table public.entitlement_sources enable row level security;
alter table public.entitlement_sources force row level security;
revoke all on public.entitlement_sources from public,anon,authenticated;
create index entitlement_sources_player_idx on public.entitlement_sources(player_id);
insert into public.entitlement_sources
select source, source_transaction_id, player_id, active, provider_occurred_at
from public.player_entitlements where entitlement_type='remove_ads';

create or replace function public.process_verified_entitlement_event(
 p_player_id uuid,p_provider text,p_provider_event_id text,p_source_transaction_id text,
 p_active boolean,p_provider_occurred_at timestamptz
) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_existing public.monetization_events; v_source public.entitlement_sources;
 v_active boolean; v_type text:=case when p_active then 'remove_ads_active' else 'remove_ads_inactive' end;
begin
 if auth.role() is distinct from 'service_role' then raise exception 'verification_required'; end if;
 if p_player_id is null or p_provider is distinct from 'revenuecat' or p_active is null
  or p_provider_event_id is null or char_length(p_provider_event_id) not between 3 and 200
  or p_source_transaction_id is null or char_length(p_source_transaction_id) not between 3 and 200
  or p_provider_occurred_at is null or not isfinite(p_provider_occurred_at)
 then raise exception 'invalid_entitlement_event'; end if;
 perform pg_advisory_xact_lock(hashtextextended('entitlement:event:'||p_provider_event_id,0));
 select * into v_existing from public.monetization_events
  where provider=p_provider and provider_event_id=p_provider_event_id;
 if found then
  if v_existing.player_id is distinct from p_player_id or v_existing.event_type is distinct from v_type
   or v_existing.source_transaction_id is distinct from p_source_transaction_id
   or v_existing.provider_occurred_at is distinct from p_provider_occurred_at
  then raise exception 'entitlement_event_conflict'; end if;
  select coalesce(bool_or(active),false) into v_active from public.player_entitlements
   where player_id=p_player_id and entitlement_type='remove_ads';
  return jsonb_build_object('active',v_active,'duplicate',true);
 end if;
 perform pg_advisory_xact_lock(hashtextextended('entitlement:source:'||p_source_transaction_id,0));
 perform 1 from public.profiles where id=p_player_id for update;
 if not found then raise exception 'profile_not_found'; end if;
 select * into v_source from public.entitlement_sources
  where provider=p_provider and source_transaction_id=p_source_transaction_id;
 if found and v_source.player_id<>p_player_id then raise exception 'purchase_owner_conflict'; end if;
 insert into public.monetization_events(provider,provider_event_id,player_id,event_type,source_transaction_id,provider_occurred_at)
 values(p_provider,p_provider_event_id,p_player_id,v_type,p_source_transaction_id,p_provider_occurred_at);
 insert into public.entitlement_sources values(p_provider,p_source_transaction_id,p_player_id,p_active,p_provider_occurred_at)
 on conflict(provider,source_transaction_id) do update
 set active=excluded.active,provider_occurred_at=excluded.provider_occurred_at
 where excluded.provider_occurred_at>public.entitlement_sources.provider_occurred_at
  or (excluded.provider_occurred_at=public.entitlement_sources.provider_occurred_at and not excluded.active);
 select coalesce(bool_or(active),false) into v_active from public.entitlement_sources where player_id=p_player_id;
 insert into public.player_entitlements(player_id,entitlement_type,source,source_transaction_id,active,provider_occurred_at,granted_at)
 values(p_player_id,'remove_ads',p_provider,p_source_transaction_id,v_active,p_provider_occurred_at,case when v_active then clock_timestamp() end)
 on conflict(player_id,entitlement_type) do update
 set active=v_active,provider_occurred_at=greatest(public.player_entitlements.provider_occurred_at,excluded.provider_occurred_at),
 granted_at=case when v_active then coalesce(public.player_entitlements.granted_at,clock_timestamp()) end,
 updated_at=clock_timestamp();
 return jsonb_build_object('active',v_active,'duplicate',false);
end; $$;
revoke all on function public.process_verified_entitlement_event(uuid,text,text,text,boolean,timestamptz) from public,anon,authenticated;
grant execute on function public.process_verified_entitlement_event(uuid,text,text,text,boolean,timestamptz) to service_role;
