-- M16: after M15. All product limits are provisional server-side defaults.
create table public.social_config (
 singleton boolean primary key default true check(singleton),
 max_friends integer not null check(max_friends between 1 and 1000),
 outgoing_pending integer not null check(outgoing_pending between 1 and 100),
 request_attempts integer not null check(request_attempts between 1 and 1000),
 discovery_attempts integer not null check(discovery_attempts between 1 and 1000),
 invite_attempts integer not null check(invite_attempts between 1 and 1000),
 management_attempts integer not null check(management_attempts between 1 and 5000),
 invite_seconds integer not null check(invite_seconds between 60 and 3600),
 invite_cooldown integer not null check(invite_cooldown between 10 and 3600),
 win_rate_min_games integer not null check(win_rate_min_games>0)
);
insert into public.social_config values(true,200,20,20,60,30,200,300,60,20);
create table public.social_profiles (
 player_id uuid primary key references public.profiles(id) on delete cascade,
 player_code text not null unique check(player_code ~ '^[A-Z0-9]{8}$'),
 allow_requests boolean not null default false,
 allow_invites boolean not null default false,
 global_board boolean not null default false,
 friends_board boolean not null default false
);
create table public.social_relationships (
 id bigint generated always as identity primary key,
 a uuid not null references public.profiles(id) on delete cascade,
 b uuid not null references public.profiles(id) on delete cascade,
 requester uuid not null references public.profiles(id) on delete cascade,
 status text not null check(status in ('pending','accepted','closed')),
 generation integer not null default 1 check(generation>0),
 created_at timestamptz not null default clock_timestamp(),
 check(a<b),check(requester in (a,b)),unique(a,b)
);
create index social_rel_a on public.social_relationships(a,status,id desc);
create index social_rel_b on public.social_relationships(b,status,id desc);
create index social_rel_outgoing on public.social_relationships(requester,status);
create table public.social_blocks (
 id bigint generated always as identity primary key,
 owner_id uuid not null references public.profiles(id) on delete cascade,
 target_id uuid not null references public.profiles(id) on delete cascade,
 check(owner_id<>target_id),unique(owner_id,target_id)
);
create index social_blocks_reverse on public.social_blocks(target_id,owner_id);
create table public.social_attempts (
 player_id uuid not null references public.profiles(id) on delete cascade,
 kind text not null check(kind in ('discover','request','invite','manage')),
 utc_day date not null,
 attempts integer not null check(attempts>0),
 primary key(player_id,kind,utc_day)
);
create table public.social_invites (
 id bigint generated always as identity primary key,
 sender uuid not null references public.profiles(id) on delete cascade,
 recipient uuid not null references public.profiles(id) on delete cascade,
 room_id uuid not null references public.rooms(id) on delete cascade,
 status text not null default 'pending' check(status in ('pending','accepted','declined','cancelled','expired')),
 created_at timestamptz not null default clock_timestamp(),
 expires_at timestamptz not null,
 check(sender<>recipient),check(expires_at>created_at)
);
create index social_invites_in on public.social_invites(recipient,id desc);
create index social_invites_out on public.social_invites(sender,id desc);
create index social_invites_cooldown on public.social_invites(sender,recipient,room_id,created_at desc);
create table public.achievement_catalog (
 id text primary key,
 name_vi text not null,name_en text not null,description_vi text not null,description_en text not null,
 icon_ref text not null,metric text not null check(metric in ('games','wins','normal','impostor','votes','level','collector','friends')),
 threshold integer not null check(threshold>0),is_active boolean not null default true,display_order integer not null
);
create table public.player_achievements (
 player_id uuid not null references public.profiles(id) on delete cascade,
 achievement_id text not null references public.achievement_catalog(id),
 unlocked_at timestamptz not null default clock_timestamp(),
 primary key(player_id,achievement_id)
);
create table public.social_notifications (
 id bigint generated always as identity primary key,
 recipient uuid not null references public.profiles(id) on delete cascade,
 actor uuid references public.profiles(id) on delete set null,
 kind text not null check(kind in ('friend_request','friend_accepted','room_invite','achievement')),
 event_key text not null,
 resource text not null,
 created_at timestamptz not null default clock_timestamp(),read_at timestamptz,
 unique(recipient,event_key)
);
create index social_notifications_page on public.social_notifications(recipient,id desc);
create index social_notifications_unread on public.social_notifications(recipient) where read_at is null;
create index social_board_xp on public.profiles(xp desc,id);
create index social_board_wins on public.profiles(games_won desc,id);
create index social_board_rate on public.profiles((games_won::numeric/nullif(games_played,0)) desc,id);
create index social_global_optin on public.social_profiles(player_id) where global_board;

do $$declare t text;begin
 foreach t in array array['social_config','social_profiles','social_relationships','social_blocks','social_attempts','social_invites','achievement_catalog','player_achievements','social_notifications'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('alter table public.%I force row level security',t);
  execute format('revoke all on public.%I from public,anon,authenticated',t);
 end loop;
end;$$;
revoke all on sequence public.social_relationships_id_seq,public.social_blocks_id_seq,
 public.social_invites_id_seq,public.social_notifications_id_seq from public,anon,authenticated;
-- RPC-only access; no direct SELECT or mutation grants.
create policy social_self on public.social_profiles for select to authenticated using(player_id=auth.uid());
create policy social_pair on public.social_relationships for select to authenticated using(auth.uid() in(a,b));
create policy social_block_owner on public.social_blocks for select to authenticated using(owner_id=auth.uid());
create policy social_invite_participant on public.social_invites for select to authenticated using(auth.uid() in(sender,recipient));
create policy social_unlock_owner on public.player_achievements for select to authenticated using(player_id=auth.uid());
create policy social_notice_owner on public.social_notifications for select to authenticated using(recipient=auth.uid());

create function private.ensure_social(p_user uuid) returns void language plpgsql security definer set search_path='' as $$
declare code text; alphabet text:='ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'; bytes bytea;
begin
 if exists(select 1 from public.social_profiles where player_id=p_user) then return;end if;
 loop
  code:='';
  while length(code)<8 loop
   bytes:=extensions.gen_random_bytes(1);
   if get_byte(bytes,0)<252 then code:=code||substr(alphabet,1+get_byte(bytes,0)%36,1);end if;
  end loop;
  insert into public.social_profiles(player_id,player_code) values(p_user,code) on conflict do nothing;
  exit when exists(select 1 from public.social_profiles where player_id=p_user);
 end loop;
end;$$;
create function private.new_social_profile() returns trigger language plpgsql security definer set search_path='' as $$
begin perform private.ensure_social(new.id);return new;end;$$;
create trigger new_social_profile after insert on public.profiles for each row execute function private.new_social_profile();
do $$declare r record;begin for r in select id from public.profiles loop perform private.ensure_social(r.id);end loop;end;$$;

-- Player identity is stable even if a future privileged profile update is added.
create function private.preserve_player_code() returns trigger language plpgsql set search_path='' as $$
begin
 if new.player_id<>old.player_id or new.player_code<>old.player_code then raise exception 'immutable_player_code';end if;
 return new;
end;$$;
create trigger preserve_player_code before update on public.social_profiles for each row execute function private.preserve_player_code();
revoke all on function private.preserve_player_code() from public,anon,authenticated;

create function private.social_blocked(x uuid,y uuid) returns boolean language sql stable set search_path='' as $$
 select exists(select 1 from public.social_blocks where (owner_id=x and target_id=y) or (owner_id=y and target_id=x));
$$;
create function private.social_friends(x uuid,y uuid) returns boolean language sql stable set search_path='' as $$
 select exists(select 1 from public.social_relationships where a=least(x,y) and b=greatest(x,y) and status='accepted');
$$;
create function private.social_friend_count(x uuid) returns integer language sql stable set search_path='' as $$
 select count(*)::integer from public.social_relationships where (a=x or b=x) and status='accepted';
$$;
create function private.public_player(x uuid) returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object('code',s.player_code,'username',p.username,'avatar_id',p.avatar_id,
 'level',p.level,'cosmetics',private.cosmetic_projection(p.id))
 from public.profiles p join public.social_profiles s on s.player_id=p.id where p.id=x;
$$;
create function private.social_lock_pair(x uuid,y uuid) returns void language plpgsql set search_path='' as $$
begin perform 1 from public.social_profiles where player_id in(x,y) order by player_id for update;end;$$;
create function private.social_attempt(x uuid,k text) returns boolean language plpgsql set search_path='' as $$
declare n integer;lim integer;
begin
 select case k when 'discover' then discovery_attempts when 'request' then request_attempts when 'invite' then invite_attempts when 'manage' then management_attempts end
 into lim from public.social_config;
 insert into public.social_attempts(player_id,kind,utc_day,attempts)
 values(x,k,(clock_timestamp() at time zone 'UTC')::date,1)
 on conflict(player_id,kind,utc_day) do update set attempts=least(public.social_attempts.attempts+1,1000000) returning attempts into n;
 return n<=lim;
end;$$;
create policy social_realtime_receive on realtime.messages for select to authenticated
 using(extension='broadcast' and (select realtime.topic())='social:'||(select auth.uid())::text);
create function private.social_invalidate(x uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 perform realtime.send('{}'::jsonb,'social_changed','social:'||x::text,true);
 exception when others then null; -- Persistent state survives transport outage.
end;$$;
create function private.social_notify(x uuid,y uuid,k text,event text,res text) returns void language plpgsql set search_path='' as $$
begin
 insert into public.social_notifications(recipient,actor,kind,event_key,resource) values(x,y,k,event,res) on conflict do nothing;
 if found then perform private.social_invalidate(x);end if;
end;$$;

insert into public.achievement_catalog values
 ('first_game','Trận đầu tiên','First Game','Hoàn thành 1 trận','Complete 1 match','sports_esports','games',1,true,1),
 ('first_victory','Chiến thắng đầu tiên','First Victory','Thắng 1 trận','Win 1 match','emoji_events','wins',1,true,2),
 ('junior_detective','Thám tử tập sự','Junior Detective','Thắng 10 trận vai người thường','Win 10 matches as normal','search','normal',10,true,3),
 ('master_impostor','Bậc thầy giả mạo','Master Impostor','Thắng 10 trận vai giả mạo','Win 10 matches as impostor','masks','impostor',10,true,4),
 ('sharp_eyes','Tinh mắt','Sharp Eyes','Bỏ phiếu đúng 50 trận','Record 50 correct votes','visibility','votes',50,true,5),
 ('veteran','Người chơi kỳ cựu','Veteran Player','Hoàn thành 100 trận','Complete 100 matches','military_tech','games',100,true,6),
 ('rising_star','Ngôi sao đang lên','Rising Star','Đạt cấp 10','Reach level 10','star','level',10,true,7),
 ('legend','Huyền thoại','Legend','Đạt cấp 50','Reach level 50','workspace_premium','level',50,true,8),
 ('collector','Nhà sưu tập','Collector','Sở hữu 5 cosmetic đã mua','Own 5 purchased cosmetics','collections','collector',5,true,9),
 ('social_player','Người chơi thân thiện','Social Player','Có 10 người bạn','Have 10 accepted friends','group','friends',10,true,10);
create function private.achievement_progress(x uuid) returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object('games',games_played,'wins',games_won,'normal',normal_wins,'impostor',impostor_wins,
 'votes',correct_votes,'level',level,'collector',(select count(*) from public.cosmetic_inventory where player_id=x),
 'friends',private.social_friend_count(x)) from public.profiles where id=x;
$$;
create function private.reconcile_achievements(x uuid,notify boolean default true) returns void language plpgsql set search_path='' as $$
declare r record;progress jsonb;
begin
 progress:=private.achievement_progress(x);
 for r in select * from public.achievement_catalog where is_active and (progress->>metric)::integer>=threshold order by id loop
  insert into public.player_achievements(player_id,achievement_id) values(x,r.id) on conflict do nothing;
  if found and notify then perform private.social_notify(x,null,'achievement','achievement:'||r.id,r.id);end if;
 end loop;
end;$$;
-- Historical eligibility: no unlock spam, no progression/economy writes.
do $$declare r record;begin for r in select id from public.profiles loop perform private.reconcile_achievements(r.id,false);end loop;end;$$;

create function public.get_social_state() returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();
begin
 if u is null then raise exception 'authentication_required';end if;
 perform private.assert_profile(u);
 perform private.reconcile_achievements(u);
 return jsonb_build_object('self',private.public_player(u),
 'privacy',(select to_jsonb(s)-'player_id'-'player_code' from public.social_profiles s where player_id=u),
 'limits',(select to_jsonb(c)-'singleton' from public.social_config c),
 'unread',(select count(*) from public.social_notifications where recipient=u and read_at is null),
 'friend_count',private.social_friend_count(u));
end;$$;
create function public.update_social_privacy(p_requests boolean,p_invites boolean,p_global boolean,p_friends boolean)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'authentication_required';end if;
 update public.social_profiles set allow_requests=p_requests,allow_invites=p_invites,global_board=p_global,friends_board=p_friends where player_id=auth.uid();
 perform private.social_invalidate(auth.uid());
 return public.get_social_state();
end;$$;
create function public.find_player(p_code text) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();v uuid;
begin
 if u is null then raise exception 'authentication_required';end if;
 perform private.assert_profile(u);
 if not private.social_attempt(u,'discover') then return jsonb_build_object('error','social_rate_limit');end if;
 select player_id into v from public.social_profiles where player_code=upper(btrim(p_code));
 if v is null or v=u or private.social_blocked(u,v)
  or (not private.social_friends(u,v) and not (select allow_requests from public.social_profiles where player_id=v))
 then return jsonb_build_object('error','player_unavailable');end if;
 return jsonb_build_object('player',private.public_player(v));
end;$$;

create function public.social_relationship_action(p_action text,p_code text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();v uuid;r public.social_relationships;c public.social_config;
begin
 if u is null then raise exception 'authentication_required';end if;
 perform private.assert_profile(u);
 if p_action is null or p_action not in('request','accept','decline','cancel','remove','block','unblock') then raise exception 'invalid_social_action';end if;
 if not private.social_attempt(u,case when p_action='request' then 'request' else 'manage' end)
 then return jsonb_build_object('error','social_rate_limit');end if;
 select player_id into v from public.social_profiles where player_code=upper(btrim(p_code));
 if v is null or u=v then return jsonb_build_object('error','player_unavailable');end if;
 perform private.social_lock_pair(u,v);
 select * into c from public.social_config;
 select * into r from public.social_relationships where a=least(u,v) and b=greatest(u,v);
 if p_action='block' then
  insert into public.social_blocks(owner_id,target_id) values(u,v) on conflict do nothing;
  update public.social_relationships set status='closed' where a=least(u,v) and b=greatest(u,v);
  update public.social_invites set status='cancelled' where status='pending' and ((sender=u and recipient=v) or (sender=v and recipient=u));
  update public.social_notifications set read_at=coalesce(read_at,clock_timestamp()) where (recipient=u and actor=v) or (recipient=v and actor=u);
 elsif p_action='unblock' then
  delete from public.social_blocks where owner_id=u and target_id=v;
 elsif private.social_blocked(u,v) then return jsonb_build_object('error','player_unavailable');
 elsif p_action='request' then
  if r.status='accepted' then return jsonb_build_object('status','accepted');end if;
  if r.status='pending' then return jsonb_build_object('status',case when r.requester=u then 'pending' else 'incoming_pending' end);end if;
  if not (select allow_requests from public.social_profiles where player_id=v) then return jsonb_build_object('error','player_unavailable');end if;
  if private.social_friend_count(u)>=c.max_friends or private.social_friend_count(v)>=c.max_friends
   or (select count(*) from public.social_relationships where requester=u and status='pending')>=c.outgoing_pending
  then return jsonb_build_object('error','social_limit');end if;
  insert into public.social_relationships(a,b,requester,status) values(least(u,v),greatest(u,v),u,'pending')
   on conflict(a,b) do update set requester=u,status='pending',generation=public.social_relationships.generation+1,created_at=clock_timestamp() returning * into r;
  perform private.social_notify(v,u,'friend_request','request:'||r.id||':'||r.generation,r.id::text);
 elsif p_action='accept' then
  if r.status='accepted' then return jsonb_build_object('status','accepted');end if;
  if r.status is distinct from 'pending' or r.requester=u then return jsonb_build_object('error','social_not_allowed');end if;
  if private.social_friend_count(u)>=c.max_friends or private.social_friend_count(v)>=c.max_friends then return jsonb_build_object('error','social_limit');end if;
  update public.social_relationships set status='accepted' where id=r.id;
  perform private.social_notify(v,u,'friend_accepted','accepted:'||r.id||':'||r.generation,r.id::text);
  perform private.reconcile_achievements(least(u,v));perform private.reconcile_achievements(greatest(u,v));
 elsif p_action in('decline','cancel') then
  if r.status is distinct from 'pending' or (p_action='cancel')<>(r.requester=u) then return jsonb_build_object('error','social_not_allowed');end if;
  update public.social_relationships set status='closed' where id=r.id;
 elsif p_action='remove' then
  if r.status='accepted' then update public.social_relationships set status='closed' where id=r.id;end if;
 end if;
 perform private.social_invalidate(u);perform private.social_invalidate(v);
 return jsonb_build_object('status','ok');
end;$$;

create function public.send_room_invitation(p_room_id uuid,p_code text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();v uuid;c public.social_config;r public.rooms;i public.social_invites;
begin
 if u is null then raise exception 'authentication_required';end if;
 perform private.assert_profile(u);
 if not private.social_attempt(u,'invite') then return jsonb_build_object('error','social_rate_limit');end if;
 select * into r from public.rooms where id=p_room_id and host_id=u and status='waiting' for update;
 if not found then return jsonb_build_object('error','invitation_unavailable');end if;
 select player_id into v from public.social_profiles where player_code=upper(btrim(p_code));
 if v is null or v=u then return jsonb_build_object('error','player_unavailable');end if;
 perform private.social_lock_pair(u,v);
 if private.social_blocked(u,v) or not private.social_friends(u,v)
  or not (select allow_invites from public.social_profiles where player_id=v)
 then return jsonb_build_object('error','player_unavailable');end if;
 select * into c from public.social_config;
 if exists(select 1 from public.social_invites where sender=u and recipient=v and room_id=r.id
  and created_at>clock_timestamp()-make_interval(secs=>c.invite_cooldown))
 then return jsonb_build_object('error','invitation_cooldown');end if;
 update public.social_invites set status='cancelled' where sender=u and recipient=v and room_id=r.id and status='pending';
 insert into public.social_invites(sender,recipient,room_id,expires_at)
 values(u,v,r.id,clock_timestamp()+make_interval(secs=>c.invite_seconds)) returning * into i;
 perform private.social_notify(v,u,'room_invite','invite:'||i.id,i.id::text);
 perform private.social_invalidate(u);
 return jsonb_build_object('status','ok','id',i.id);
end;$$;

create function public.room_invitation_action(p_id bigint,p_action text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();i public.social_invites;r public.rooms;snapshot jsonb;message text;
begin
 if u is null then raise exception 'authentication_required';end if;
 if p_action is null or p_action not in('accept','decline','cancel') then raise exception 'invalid_social_action';end if;
 select * into i from public.social_invites where id=p_id and u in(sender,recipient);
 if not found or (p_action='cancel' and u<>i.sender) or (p_action<>'cancel' and u<>i.recipient)
 then return jsonb_build_object('error','invitation_unavailable');end if;
 -- Same lock order as join_room: member advisory -> room -> social pair -> invite.
 if p_action='accept' then
  perform pg_advisory_xact_lock(hashtextextended(u::text,0));
  select * into r from public.rooms where id=i.room_id for update;
 end if;
 perform private.social_lock_pair(i.sender,i.recipient);
 select * into i from public.social_invites where id=p_id for update;
 if i.status='accepted' and p_action='accept' then
  snapshot:=public.get_current_room();
  if snapshot->>'room_id'=i.room_id::text then return jsonb_build_object('room',snapshot);end if;
  return jsonb_build_object('error','invitation_unavailable');
 end if;
 if i.status<>'pending' then return jsonb_build_object('error','invitation_unavailable');end if;
 if i.expires_at<=clock_timestamp() then
  update public.social_invites set status='expired' where id=i.id;
  return jsonb_build_object('error','invitation_expired');
 end if;
 if p_action='accept' then
  if r.id is null or r.status<>'waiting' or r.host_id<>i.sender
   or private.social_blocked(i.sender,i.recipient) or not private.social_friends(i.sender,i.recipient)
   or not (select allow_invites from public.social_profiles where player_id=u)
  then return jsonb_build_object('error','invitation_unavailable');end if;
  begin
   snapshot:=public.join_room(r.code);
  exception when sqlstate 'P0001' then
   get stacked diagnostics message=MESSAGE_TEXT;
   return jsonb_build_object('error',case when message in('already_in_another_room','room_full','room_closed') then message else 'invitation_unavailable' end);
  end;
  update public.social_invites set status='accepted' where id=i.id;
 else
  update public.social_invites set status=case when p_action='decline' then 'declined' else 'cancelled' end where id=i.id;
 end if;
 perform private.social_invalidate(i.sender);perform private.social_invalidate(i.recipient);
 return jsonb_build_object('status','ok','room',snapshot);
end;$$;

create function public.get_social_list(p_kind text,p_before bigint default null,p_limit integer default 20) returns jsonb
language plpgsql security definer stable set search_path='' as $$
declare u uuid:=auth.uid();items jsonb;next_id bigint;
begin
 if u is null then raise exception 'authentication_required';end if;
 if p_limit is null or p_limit not between 1 and 50 then raise exception 'invalid_social_page';end if;
 if p_kind in('friends','invite_friends','incoming','outgoing') then
  select coalesce(jsonb_agg(payload order by id desc),'[]'::jsonb),case when count(*)=p_limit then min(id) end into items,next_id
  from(select r.id,jsonb_build_object('id',r.id,'player',private.public_player(case when r.a=u then r.b else r.a end)) as payload
   from public.social_relationships r where u in(r.a,r.b)
   and not private.social_blocked(r.a,r.b)
   and ((p_kind in('friends','invite_friends') and status='accepted') or (p_kind='incoming' and status='pending' and requester<>u) or(p_kind='outgoing' and status='pending' and requester=u))
   and(p_kind<>'invite_friends' or (select allow_invites from public.social_profiles where player_id=case when r.a=u then r.b else r.a end))
   and(p_before is null or r.id<p_before) order by r.id desc limit p_limit)t;
 elsif p_kind='blocked' then
  select coalesce(jsonb_agg(payload order by id desc),'[]'::jsonb),case when count(*)=p_limit then min(id) end into items,next_id
  from(select id,jsonb_build_object('id',id,'player',private.public_player(target_id)) as payload
   from public.social_blocks where owner_id=u and(p_before is null or id<p_before) order by id desc limit p_limit)t;
 elsif p_kind='invitations' then
  select coalesce(jsonb_agg(payload order by id desc),'[]'::jsonb),case when count(*)=p_limit then min(id) end into items,next_id
  from(select id,jsonb_build_object('id',id,'incoming',recipient=u,'player',private.public_player(case when sender=u then recipient else sender end),
   'status',case when status='pending' and expires_at<=clock_timestamp() then 'expired' else status end,'expires_at',expires_at) as payload
   from public.social_invites where u in(sender,recipient) and not private.social_blocked(sender,recipient)
   and(p_before is null or id<p_before) order by id desc limit p_limit)t;
 elsif p_kind='notifications' then
  select coalesce(jsonb_agg(payload order by id desc),'[]'::jsonb),case when count(*)=p_limit then min(id) end into items,next_id
  from(select id,jsonb_build_object('id',id,'kind',kind,'resource',resource,
   'player',private.public_player(actor),'created_at',created_at,'read',read_at is not null) as payload
   from public.social_notifications where recipient=u and(actor is null or not private.social_blocked(u,actor))
   and(p_before is null or id<p_before) order by id desc limit p_limit)t;
 else raise exception 'invalid_social_list';end if;
 return jsonb_build_object('items',items,'next_id',next_id);
end;$$;
create function public.read_social_notifications(p_id bigint default null) returns void
language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'authentication_required';end if;
 update public.social_notifications set read_at=clock_timestamp() where recipient=auth.uid() and read_at is null and(p_id is null or id=p_id);
 perform private.social_invalidate(auth.uid());
end;$$;

create function public.get_my_achievements() returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();progress jsonb;
begin
 if u is null then raise exception 'authentication_required';end if;
 perform private.assert_profile(u);perform private.reconcile_achievements(u);
 progress:=private.achievement_progress(u);
 return (select coalesce(jsonb_agg(to_jsonb(c)||jsonb_build_object('progress',(progress->>c.metric)::integer,
 'unlocked_at',a.unlocked_at) order by c.display_order,c.id),'[]'::jsonb)
 from public.achievement_catalog c left join public.player_achievements a on a.player_id=u and a.achievement_id=c.id
 where c.is_active or a.achievement_id is not null);
end;$$;

create function public.get_social_leaderboard(p_scope text,p_metric text,p_offset integer default 0,p_limit integer default 20)
returns jsonb language plpgsql security definer stable set search_path='' as $$
declare u uuid:=auth.uid();result jsonb;min_games integer;
begin
 if u is null then raise exception 'authentication_required';end if;
 if p_scope is null or p_scope not in('global','friends') or p_metric is null or p_metric not in('xp','wins','rate')
  or p_limit is null or p_limit not between 1 and 50 or p_offset is null or p_offset not between 0 and 10000
 then raise exception 'invalid_social_page';end if;
 select win_rate_min_games into min_games from public.social_config;
 with eligible as(
  select p.id,s.player_code,case p_metric when 'xp' then p.xp::numeric when 'wins' then p.games_won::numeric
   else p.games_won::numeric/nullif(p.games_played,0) end value
  from public.profiles p join public.social_profiles s on s.player_id=p.id
  where not private.social_blocked(u,p.id) and
   ((p_scope='global' and s.global_board) or(p_scope='friends' and s.friends_board and(p.id=u or private.social_friends(u,p.id))))
   and(p_metric<>'rate' or p.games_played>=min_games)
 ), ranked as(
  select *,rank() over(order by value desc) position from eligible
 ), page as(select * from ranked order by value desc,player_code limit p_limit offset p_offset)
 select jsonb_build_object('items',(select coalesce(jsonb_agg(private.public_player(id)||jsonb_build_object('value',value,'rank',position)
 order by value desc,player_code),'[]'::jsonb) from page),
 'own_rank',(select position from ranked where id=u),
 'next_offset',case when p_offset+p_limit<=10000 and(select count(*) from ranked)>p_offset+p_limit then p_offset+p_limit end,
 'min_games',min_games) into result;
 return result;
end;$$;

-- Keep all internal entrypoints private, including newly created future defaults.
revoke all on function private.ensure_social(uuid),private.new_social_profile(),
 private.social_blocked(uuid,uuid),private.social_friends(uuid,uuid),private.social_friend_count(uuid),
 private.public_player(uuid),private.social_lock_pair(uuid,uuid),private.social_attempt(uuid,text),
 private.social_invalidate(uuid),private.social_notify(uuid,uuid,text,text,text),
 private.achievement_progress(uuid),private.reconcile_achievements(uuid,boolean)
 from public,anon,authenticated;
revoke all on function public.get_social_state(),public.update_social_privacy(boolean,boolean,boolean,boolean),
 public.find_player(text),public.social_relationship_action(text,text),public.send_room_invitation(uuid,text),
 public.room_invitation_action(bigint,text),public.get_social_list(text,bigint,integer),
 public.read_social_notifications(bigint),public.get_my_achievements(),
 public.get_social_leaderboard(text,text,integer,integer) from public,anon,authenticated;
grant execute on function public.get_social_state(),public.update_social_privacy(boolean,boolean,boolean,boolean),
 public.find_player(text),public.social_relationship_action(text,text),public.send_room_invitation(uuid,text),
 public.room_invitation_action(bigint,text),public.get_social_list(text,bigint,integer),
 public.read_social_notifications(bigint),public.get_my_achievements(),
 public.get_social_leaderboard(text,text,integer,integer) to authenticated;
