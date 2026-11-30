-- M17 bounded projections. Never return auth secrets, game words/roles or friend graphs.
create index admin_profiles_created on public.profiles(created_at);
create index admin_profiles_name on public.profiles(lower(username) text_pattern_ops);
create index admin_games_finished on public.games(finished_at) where status='result';
create index admin_coins_date on public.coin_transactions(created_at,reason);
create function public.admin_dashboard(p_from date,p_to date) returns jsonb language plpgsql security definer set search_path='' as $$
declare a timestamptz;b timestamptz;begin
 perform private.require_admin('dashboard.read');
 if p_from is null or p_to is null or p_to<p_from or p_to-p_from>30 then raise exception 'invalid_date_range';end if;
 a:=p_from::timestamp at time zone 'UTC';b:=(p_to+1)::timestamp at time zone 'UTC';
 return jsonb_build_object('from_utc',p_from,'through_utc',p_to,
  'total_profiles',(select count(*) from public.profiles),
  'new_players',(select count(*) from public.profiles where created_at>=a and created_at<b),
  'completed_matches',(select count(*) from public.games where status='result' and finished_at>=a and finished_at<b),
  'rooms_by_phase',(select coalesce(jsonb_object_agg(status,n),'{}') from(select status,count(*) n from public.rooms where status<>'closed' group by status)t),
  'daily_activity',(select coalesce(jsonb_agg(v order by day),'[]') from(
   select d::date day,(select count(*) from public.profiles p where p.created_at>=(d at time zone 'UTC') and p.created_at<((d+interval '1 day') at time zone 'UTC')) new_players,
    (select count(*) from public.games g where g.status='result' andg.finished_at>=(d at time zone 'UTC') and g.finished_at<((d+interval '1 day') at time zone 'UTC')) completed_matches
   from generate_series(p_from::timestamp,p_to::timestamp,interval '1 day')d)v),
  'coin_flows',(select coalesce(jsonb_agg(v),'[]') from(select reason,sum(greatest(amount,0)) credits,-sum(least(amount,0)) debits from public.coin_transactions where created_at>=a and created_at<b group by reason)v),
  'rewarded_grants',(select count(*) from public.ad_rewards where status='granted' and granted_at>=a and granted_at<b),
  'remove_ads_entitlements',(select count(*) from public.player_entitlements where active and entitlement_type='remove_ads'),
  'active_words',(select count(*) from public.words w join public.categories c on c.id=w.category_id where w.is_active and c.is_active),
  'catalog_items',(select count(*) from public.cosmetic_catalog),
  'achievement_unlocks',(select count(*) from public.player_achievements where unlocked_at>=a and unlocked_at<b),
  'pending_reports',(select count(*) from public.player_reports where status in('pending','under_review')),
  'unavailable',jsonb_build_array('online_users','revenue','retention','provider_revenue'));
end;$$;
create function public.admin_list(p_resource text,p_offset integer default 0,p_filter jsonb default '{}') returns jsonb
language plpgsql security definer set search_path='' as $$
declare perm text;items jsonb;s text:=btrim(coalesce(p_filter->>'search',''));st text:=nullif(p_filter->>'status','');begin
 perm:=case p_resource when 'players' then 'players.read' when 'words' then 'content.read' when 'categories' then 'content.read'
 when 'catalog' then 'catalog.read' when 'economy' then 'economy.read' when 'achievements' then 'achievements.read'
 when 'moderation' then 'moderation.read' when 'announcements' then 'announcements.read' when 'configuration' then 'configuration.read'
 when 'audit' then 'audit.read' when 'administrators' then 'administrators.manage' end;
 if perm is null then raise exception 'invalid_resource';end if;
 perform private.require_admin(perm);
 if p_offset is null or p_offset not between 0 and 10000 or length(s)>80 or jsonb_typeof(p_filter) is distinct from 'object'
 or exists(select 1 from jsonb_object_keys(p_filter) k where k not in('search','status','category','difficulty','kind','source','from','to','actor','target','action')) then raise exception 'invalid_page';end if;
 if p_filter->>'from' is not null and p_filter->>'to' is not null and (p_filter->>'to')::date<(p_filter->>'from')::date then raise exception 'invalid_date_range';end if;
 case p_resource
 when 'players' then
  select coalesce(jsonb_agg(v),'[]') into items from(select sp.player_code code,p.username,p.avatar_id,p.level,p.xp,p.coins,p.created_at,private.cosmetic_projection(p.id) cosmetics
   from public.profiles p join public.social_profiles sp on sp.player_id=p.id
   where s='' or sp.player_code=upper(s) or (length(s)>=2 and lower(p.username) like replace(replace(replace(lower(s),'\','\\'),'%','\%'),'_','\_')||'%')
   order by p.created_at desc,p.id limit 50 offset p_offset)v;
 when 'words' then
  select coalesce(jsonb_agg(v),'[]') into items from(select w.* from public.words w
   where(s='' or strpos(lower(w.word_vi),lower(s))>0 or strpos(lower(w.word_en),lower(s))>0)
    and(st is null or w.is_active=(st='active')) and(p_filter->>'category' is null or w.category_id=(p_filter->>'category')::bigint)
    and(p_filter->>'difficulty' is null or w.difficulty=(p_filter->>'difficulty')::integer)
   order by w.id desc limit 50 offset p_offset)v;
 when 'categories' then
  select coalesce(jsonb_agg(v),'[]') into items from(select * from public.categories where(s='' or strpos(lower(name_vi||' '||name_en||' '||key),lower(s))>0) order by id limit 50 offset p_offset)v;
 when 'catalog' then
  select coalesce(jsonb_agg(v),'[]') into items from(select * from public.cosmetic_catalog where(s='' or strpos(lower(id||' '||name_vi||' '||name_en),lower(s))>0)
   and(p_filter->>'kind' is null or kind=p_filter->>'kind') and(st is null or is_active=(st='active')) order by display_order,id limit 50 offset p_offset)v;
 when 'economy' then
  select coalesce(jsonb_agg(v),'[]') into items from(select t.id,sp.player_code code,t.amount,t.balance_after,t.reason,t.source_ref,t.created_at
   from public.coin_transactions t join public.social_profiles sp on sp.player_id=t.player_id
   where(s='' or sp.player_code=upper(s)) and(p_filter->>'source' is null or t.reason=p_filter->>'source')
    and(p_filter->>'from' is null or t.created_at>=((p_filter->>'from')::date::timestamp at time zone 'UTC'))
    and(p_filter->>'to' is null or t.created_at<(((p_filter->>'to')::date+1)::timestamp at time zone 'UTC'))
   order by t.id desc limit 50 offset p_offset)v;
 when 'achievements' then
  select coalesce(jsonb_agg(v),'[]') into items from(select * from public.achievement_catalog order by display_order,id limit 50 offset p_offset)v;
 when 'moderation' then
  select coalesce(jsonb_agg(v),'[]') into items from(select r.id,r.revision,private.public_player(r.reporter) reporter,private.public_player(r.target) target,
   r.category,r.description,r.status,r.internal_note,r.created_at from public.player_reports r
   where(st is null or r.status=st) and(s='' or exists(select 1 from public.social_profiles where player_id=r.target and player_code=upper(s))) order by r.id desc limit 50 offset p_offset)v;
 when 'announcements' then
  select coalesce(jsonb_agg(v),'[]') into items from(select id,revision,title_vi,title_en,body_vi,body_en,status,severity,starts_at,expires_at,author,created_at from public.system_announcements where(st is null or status=st) order by id desc limit 50 offset p_offset)v;
 when 'configuration' then
  select jsonb_build_array(to_jsonb(v)||jsonb_build_object('social_limits_read_only',(select to_jsonb(s)-'singleton' from public.social_config s))) into items from public.operational_config v;
 when 'audit' then
  select coalesce(jsonb_agg(v),'[]') into items from(select * from public.admin_audit
   where(p_filter->>'actor' is null or actor=(p_filter->>'actor')::uuid) and(p_filter->>'target' is null or target_id=p_filter->>'target')
    and(p_filter->>'action' is null or action=p_filter->>'action') and(s='' or target_type=s)
    and(p_filter->>'from' is null or created_at>=((p_filter->>'from')::date::timestamp at time zone 'UTC'))
    and(p_filter->>'to' is null or created_at<(((p_filter->>'to')::date+1)::timestamp at time zone 'UTC'))
   order by id desc limit 50 offset p_offset)v;
 when 'administrators' then
  select coalesce(jsonb_agg(v),'[]') into items from(select user_id,role,active,revision,created_at from public.administrators order by created_at,user_id limit 50 offset p_offset)v;
 end case;
 return jsonb_build_object('items',items,'next_offset',case when jsonb_array_length(items)=50 and p_offset<10000 then p_offset+50 end);
end;$$;
create function public.admin_player(p_code text) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid;result jsonb;r text;begin
 perform private.require_admin('players.read');
 select player_id into u from public.social_profiles where player_code=upper(btrim(p_code));
 if u is null then raise exception 'player_unavailable';end if;
 select role into r from public.administrators where user_id=auth.uid();
 select private.public_player(u)||jsonb_build_object('created_at',p.created_at,'xp',p.xp,'coins',p.coins,'games_played',p.games_played,'games_won',p.games_won,'normal_wins',p.normal_wins,'impostor_wins',p.impostor_wins,'correct_votes',p.correct_votes,
  'inventory',(select coalesce(jsonb_agg(jsonb_build_object('item_id',item_id,'acquired_at',acquired_at,'source',source)),'[]') from (select item_id,acquired_at,source from public.cosmetic_inventory where player_id=u order by acquired_at desc,item_id limit 200) inventory_page),'inventory_truncated',(select count(*)>200 from public.cosmetic_inventory where player_id=u),
  'moderation',(case when exists(select 1 from public.admin_role_permissions where role=r and permission='moderation.read') then
   (select coalesce(jsonb_agg(v),'[]') from(select id,category,status,created_at from public.player_reports where target=u order by id desc limit 20)v) else '[]'::jsonb end)) into result from public.profiles p where id=u;
 return result;
end;$$;
revoke all on function public.admin_dashboard(date,date),public.admin_list(text,integer,jsonb),public.admin_player(text) from public,anon,authenticated;
grant execute on function public.admin_dashboard(date,date),public.admin_list(text,integer,jsonb),public.admin_player(text) to authenticated;

create function public.get_report_targets() returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();begin
 if u is null then raise exception 'authentication_required';end if;
 return jsonb_build_object('items',(select coalesce(jsonb_agg(private.public_player(v.player_id) order by v.player_id),'[]') from(
  select distinct player_id from(
   select b.player_id from public.room_players a join public.room_players b on b.room_id=a.room_id
    where a.player_id=u and a.left_at is null and b.left_at is null and b.player_id<>u
   union
   select gp.player_id from public.game_players gp where gp.player_id<>u and gp.game_id in(
    select g.id from public.games g join public.game_players me on me.game_id=g.id where me.player_id=u and g.status='result' order by g.finished_at desc,g.id limit 20)
  )context order by player_id limit 50)v));
end;$$;
revoke all on function public.get_report_targets() from public,anon,authenticated;
grant execute on function public.get_report_targets() to authenticated;

-- Non-security catalog presentation consumes the same configuration, not a new rule source.
alter function public.get_my_economy() rename to get_my_economy_m15;
revoke all on function public.get_my_economy_m15() from public,anon,authenticated;
create function public.get_my_economy() returns jsonb language sql security definer set search_path='' as $$
 select public.get_my_economy_m15()||jsonb_build_object('featured_count',(select catalog_featured_count from public.operational_config));
$$;
revoke all on function public.get_my_economy() from public,anon,authenticated;
grant execute on function public.get_my_economy() to authenticated;
