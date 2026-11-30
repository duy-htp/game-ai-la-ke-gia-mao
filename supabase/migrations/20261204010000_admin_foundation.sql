-- M17. Source-only: do not apply until the coordinated validation/rollout window.
create table public.admin_role_permissions(role text not null,permission text not null,primary key(role,permission),
 check(role in('owner','administrator','content_manager','moderator','viewer')));
insert into public.admin_role_permissions
select 'owner',unnest(array['dashboard.read','players.read','content.read','content.write','catalog.read','catalog.write','catalog.price.write','economy.read','economy.adjust','achievements.read','achievements.write','moderation.read','moderation.write','announcements.read','announcements.write','configuration.read','configuration.write','audit.read','administrators.manage']);
insert into public.admin_role_permissions select 'administrator',permission from public.admin_role_permissions where role='owner' and permission not in('economy.adjust','administrators.manage');
insert into public.admin_role_permissions select 'content_manager',unnest(array['dashboard.read','content.read','content.write','catalog.read','catalog.write','achievements.read','achievements.write','announcements.read','announcements.write']);
insert into public.admin_role_permissions select 'moderator',unnest(array['dashboard.read','players.read','moderation.read','moderation.write']);
insert into public.admin_role_permissions values('viewer','dashboard.read');
create table public.administrators(
 user_id uuid primary key references auth.users(id) on delete restrict,
 role text not null check(role in('owner','administrator','content_manager','moderator','viewer')),
 active boolean not null default true,revision bigint not null default 1,
 created_at timestamptz not null default clock_timestamp());
create table public.admin_requests(actor uuid not null,request_id uuid not null,action text not null,fingerprint text not null,result jsonb not null,primary key(actor,request_id));
create table public.admin_audit(
 id bigint generated always as identity primary key,actor uuid not null,action text not null,target_type text not null,target_id text,
 reason text not null,request_id uuid not null,before_values jsonb,after_values jsonb,outcome text not null default 'success',
 created_at timestamptz not null default clock_timestamp(),unique(actor,request_id));
create index admin_audit_page on public.admin_audit(created_at desc,id desc);
create index admin_audit_actor on public.admin_audit(actor,id desc);
create index admin_audit_target on public.admin_audit(target_type,target_id,id desc);
create table public.operational_config(
 singleton boolean primary key default true check(singleton),revision bigint not null default 1,
 announcements_visible boolean not null default true,catalog_featured_count integer not null default 6 check(catalog_featured_count between 0 and 24),
 adjustment_max integer not null default 500 check(adjustment_max between 1 and 1000));
insert into public.operational_config(singleton) values(true);
create table public.system_announcements(
 id bigint generated always as identity primary key,revision bigint not null default 1,
 title_vi text not null check(length(btrim(title_vi)) between 1 and 120),title_en text not null check(length(btrim(title_en)) between 1 and 120),
 body_vi text not null check(length(body_vi) between 1 and 2000),body_en text not null check(length(body_en) between 1 and 2000),
 status text not null default 'draft' check(status in('draft','published','archived')),
 severity text not null default 'info' check(severity in('info','notice')),
 starts_at timestamptz not null,expires_at timestamptz not null,author uuid not null,
 created_at timestamptz not null default clock_timestamp(),check(expires_at>starts_at));
create index announcements_eligible on public.system_announcements(starts_at,expires_at) where status='published';
create table public.player_reports(
 id bigint generated always as identity primary key,revision bigint not null default 1,
 reporter uuid not null references public.profiles(id) on delete restrict,target uuid not null references public.profiles(id) on delete restrict,
 category text not null check(category in('name','harassment','cheating','spam','other')),
 description text not null default '' check(length(description)<=500),
 status text not null default 'pending' check(status in('pending','under_review','resolved','dismissed')),
 internal_note text not null default '' check(length(internal_note)<=1000),
 created_at timestamptz not null default clock_timestamp(),check(reporter<>target));
create index reports_queue on public.player_reports(status,id desc);
create index reports_dedup on public.player_reports(reporter,target,category,created_at desc);
create table public.report_attempts(player_id uuid not null references public.profiles(id) on delete cascade,utc_day date not null,attempts integer not null,primary key(player_id,utc_day));

-- No accounts are provisioned by migration. Role definitions are not client editable.
do $$declare t text;begin
 foreach t in array array['admin_role_permissions','administrators','admin_requests','admin_audit','operational_config','system_announcements','player_reports','report_attempts'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('alter table public.%I force row level security',t);
  execute format('revoke all on public.%I from public,anon,authenticated',t);
 end loop;
end;$$;
revoke all on sequence public.admin_audit_id_seq,public.system_announcements_id_seq,public.player_reports_id_seq from public,anon,authenticated;
create function private.require_admin(p_permission text) returns uuid language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();begin
 -- Shared permission lock: revocation waits for in-flight operations, then all new calls fail.
 perform pg_advisory_xact_lock_shared(170017,1);
 if u is null or not exists(select 1 from public.administrators a join auth.users au on au.id=a.user_id
  where a.user_id=u and a.active and not coalesce(au.is_anonymous,false)) then raise exception 'admin_denied';end if;
 if coalesce(auth.jwt()->>'aal','')<>'aal2' then raise exception 'admin_mfa_required';end if;
 if not exists(select 1 from public.administrators a join public.admin_role_permissions p on p.role=a.role
  where a.user_id=u and a.active and p.permission=p_permission) then raise exception 'admin_denied';end if;
 return u;
end;$$;
create function public.admin_session() returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();r text;begin
 perform pg_advisory_xact_lock_shared(170017,1);
 select a.role into r from public.administrators a join auth.users au on au.id=a.user_id
 where a.user_id=u and a.active and not coalesce(au.is_anonymous,false);
 if r is null then raise exception 'admin_denied';end if;
 if coalesce(auth.jwt()->>'aal','')<>'aal2' then return jsonb_build_object('requires_mfa',true,'permissions','[]'::jsonb);end if;
 return jsonb_build_object('requires_mfa',false,'role',r,'permissions',(select jsonb_agg(permission order by permission) from public.admin_role_permissions where role=r));
end;$$;
create function private.guard_owner() returns trigger language plpgsql security definer set search_path='' as $$
begin
 perform pg_advisory_xact_lock(170017,1);
 if TG_OP<>'INSERT' and old.role='owner' and old.active and
  (TG_OP='DELETE' or not new.active or new.role<>'owner') and
  not exists(select 1 from public.administrators where role='owner' and active and user_id<>old.user_id)
 then raise exception 'final_owner_required';end if;
 if TG_OP='DELETE' then return old;end if;
 if TG_OP='UPDATE' then new.revision:=old.revision+1;end if;
 return new;
end;$$;
create trigger guard_final_owner before insert or update or delete on public.administrators for each row execute function private.guard_owner();
create function private.immutable_admin_audit() returns trigger language plpgsql set search_path='' as $$
begin raise exception 'immutable_admin_audit';end;$$;
create trigger immutable_admin_audit before update or delete on public.admin_audit for each row execute function private.immutable_admin_audit();
create function private.admin_begin(p_action text,p_request uuid,p_payload jsonb) returns jsonb language plpgsql set search_path='' as $$
declare r public.admin_requests;begin
 if p_request is null then raise exception 'request_id_required';end if;
 perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text||p_request::text,17));
 select * into r from public.admin_requests where actor=auth.uid() and request_id=p_request;
 if found then
  if r.action<>p_action or r.fingerprint<>encode(extensions.digest(p_payload::text,'sha256'),'hex') then raise exception 'request_conflict';end if;
  return r.result;
 end if;
 return null;
end;$$;
create function private.admin_finish(p_action text,p_request uuid,p_payload jsonb,p_target text,p_id text,p_reason text,p_before jsonb,p_after jsonb,p_result jsonb)
returns jsonb language plpgsql set search_path='' as $$
begin
 if length(btrim(coalesce(p_reason,''))) not between 5 and 500 then raise exception 'reason_required';end if;
 insert into public.admin_audit(actor,action,target_type,target_id,reason,request_id,before_values,after_values)
 values(auth.uid(),p_action,p_target,p_id,p_reason,p_request,p_before,p_after);
 insert into public.admin_requests values(auth.uid(),p_request,p_action,encode(extensions.digest(p_payload::text,'sha256'),'hex'),p_result);
 return p_result;
end;$$;
create function private.admin_revision() returns trigger language plpgsql set search_path='' as $$
begin new.admin_revision:=old.admin_revision+1;return new;end;$$;
do $$declare t text;begin
 foreach t in array array['words','categories','cosmetic_catalog','achievement_catalog'] loop
  execute format('alter table public.%I add column admin_revision bigint not null default 1',t);
  execute format('create trigger admin_revision before update on public.%I for each row execute function private.admin_revision()',t);
 end loop;
end;$$;

create function public.get_live_announcements() returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'authentication_required';end if;
 return jsonb_build_object('items',(select coalesce(jsonb_agg(v order by id desc),'[]'::jsonb) from(
  select id,title_vi,title_en,body_vi,body_en,severity,expires_at from public.system_announcements
  where status='published' and starts_at<=clock_timestamp() and expires_at>clock_timestamp()
   and (select announcements_visible from public.operational_config) order by id desc limit 20)v));
end;$$;
create function public.report_player(p_code text,p_category text,p_description text default '') returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();v uuid;n integer;r bigint;begin
 if u is null then raise exception 'authentication_required';end if;
 perform private.assert_profile(u);
 perform pg_advisory_xact_lock(hashtextextended(u::text,17003));
 insert into public.report_attempts values(u,(clock_timestamp() at time zone 'UTC')::date,1)
 on conflict(player_id,utc_day) do update set attempts=least(public.report_attempts.attempts+1,1000000) returning attempts into n;
 if n>10 then return jsonb_build_object('error','report_rate_limit');end if;
 if p_category is null or p_category not in('name','harassment','cheating','spam','other') or p_description is null or length(p_description)>500
 then return jsonb_build_object('error','invalid_report');end if;
 select player_id into v from public.social_profiles where player_code=upper(btrim(p_code));
 if v is null or v=u or not (
  exists(select 1 from public.social_relationships where a=least(u,v) and b=greatest(u,v) and(status='accepted' or(status='pending' and requester=v)))
  or exists(select 1 from public.social_notifications where recipient=u and actor=v and kind in('friend_request','friend_accepted','room_invite'))
  or exists(select 1 from public.room_players a join public.room_players b on b.room_id=a.room_id where a.player_id=u and b.player_id=v
   and a.joined_at<=coalesce(b.left_at,'infinity'::timestamptz) and b.joined_at<=coalesce(a.left_at,'infinity'::timestamptz))
  or exists(select 1 from public.game_players a join public.game_players b on b.game_id=a.game_id join public.games g on g.id=a.game_id
   where a.player_id=u and b.player_id=v and g.status='result')) then return jsonb_build_object('error','report_unavailable');end if;
 select id into r from public.player_reports where reporter=u and target=v and category=p_category and created_at>clock_timestamp()-interval '24 hours' order by id desc limit 1;
 if r is not null then return jsonb_build_object('id',r,'duplicate',true);end if;
 insert into public.player_reports(reporter,target,category,description) values(u,v,p_category,btrim(p_description)) returning id into r;
 return jsonb_build_object('id',r,'duplicate',false);
end;$$;
create function public.get_my_reports(p_before bigint default null) returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'authentication_required';end if;
 return jsonb_build_object('next_id',(select min(id) from(select id from public.player_reports where reporter=auth.uid() and(p_before is null or id<p_before) order by id desc limit 20)x),
 'items',(select coalesce(jsonb_agg(v order by id desc),'[]'::jsonb) from(
  select id,category,status,created_at from public.player_reports where reporter=auth.uid() and(p_before is null or id<p_before) order by id desc limit 20)v));
end;$$;

-- Checked purchase protocol; old signature deliberately removed from public API.
alter function public.purchase_cosmetic(text,uuid) rename to purchase_cosmetic_unchecked_m15;
revoke all on function public.purchase_cosmetic_unchecked_m15(text,uuid) from public,anon,authenticated;
create function public.purchase_cosmetic(p_item_id text,p_request_id uuid,p_expected_price integer) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();c public.cosmetic_catalog;r public.cosmetic_purchases;begin
 if u is null then raise exception 'authentication_required';end if;
 if p_request_id is null then raise exception 'invalid_purchase_request';end if;
 perform 1 from public.profiles where id=u for update;
 if not found then raise exception 'profile_required';end if;
 select * into r from public.cosmetic_purchases where player_id=u and request_id=p_request_id;
 if found then return public.purchase_cosmetic_unchecked_m15(p_item_id,p_request_id);end if;
 select * into c from public.cosmetic_catalog where id=p_item_id for share;
 if not found then raise exception 'cosmetic_not_found';end if;
 if p_expected_price is null or p_expected_price<>c.price then return jsonb_build_object('error','price_changed','current_price',c.price);end if;
 -- The locks span validation + existing trusted debit/receipt operation.
 return public.purchase_cosmetic_unchecked_m15(p_item_id,p_request_id);
end;$$;

revoke all on function private.require_admin(text),private.guard_owner(),private.immutable_admin_audit(),private.admin_begin(text,uuid,jsonb),
 private.admin_finish(text,uuid,jsonb,text,text,text,jsonb,jsonb,jsonb),private.admin_revision() from public,anon,authenticated;
revoke all on function public.admin_session(),public.get_live_announcements(),public.report_player(text,text,text),public.get_my_reports(bigint),public.purchase_cosmetic(text,uuid,integer) from public,anon,authenticated;
grant execute on function public.admin_session(),public.get_live_announcements(),public.report_player(text,text,text),public.get_my_reports(bigint),public.purchase_cosmetic(text,uuid,integer) to authenticated;
