-- M17 admin writes: all dispatch branches are closed allowlists, never arbitrary SQL/RPC.
alter function private.pick_room_word(uuid) rename to pick_room_word_m13;
create function private.pick_room_word(p_room_id uuid) returns bigint language plpgsql security definer set search_path='' as $$
begin perform pg_advisory_xact_lock_shared(170017,2);return private.pick_room_word_m13(p_room_id);end;$$;
alter function private.reserve_guess_options(uuid) rename to reserve_guess_options_m13;
create function private.reserve_guess_options(p_game_id uuid) returns void language plpgsql security definer set search_path='' as $$
begin perform pg_advisory_xact_lock_shared(170017,2);perform private.reserve_guess_options_m13(p_game_id);end;$$;
create function private.admin_content_health() returns void language plpgsql set search_path='' as $$
begin
 if (select count(distinct lower(btrim(word_vi))) from public.words w join public.categories c on c.id=w.category_id where w.is_active and c.is_active)<4
 or (select count(distinct lower(btrim(word_en))) from public.words w join public.categories c on c.id=w.category_id where w.is_active and c.is_active)<4
 then raise exception 'content_pool_unsafe';end if;
 -- The M13 greedy reservation must work for every random ordering. Four fully
 -- unique labels suffice; with legacy duplicates, seven globally unique pairs
 -- guarantee a remaining candidate after any three selections (at most six blocked).
 if not (with pool as (
  select lower(btrim(word_vi)) vi,lower(btrim(word_en)) en from public.words w join public.categories c on c.id=w.category_id where w.is_active and c.is_active
 ), counts as(select count(*) over(partition by vi) nv,count(*) over(partition by en) ne from pool)
 select count(*) filter(where nv=1 and ne=1)>=7 or (count(*)>=4 and bool_and(nv=1 and ne=1)) from counts)
 then raise exception 'content_pool_unsafe';end if;
 if exists(select 1 from public.categories c where c.is_active and not exists(select 1 from public.words w where w.category_id=c.id and w.is_active))
 then raise exception 'content_pool_unsafe';end if;
 if exists(select 1 from public.rooms r where r.status='waiting' and r.category_id is not null and not exists(
  select 1 from public.words w join public.categories c on c.id=w.category_id where c.id=r.category_id and c.is_active and w.is_active and(r.word_difficulty is null or w.difficulty=r.word_difficulty)))
 then raise exception 'content_pool_unsafe';end if;
end;$$;
create function private.admin_word(p_id bigint,p_revision bigint,d jsonb) returns jsonb language plpgsql set search_path='' as $$
declare w public.words;old_category bigint;old_difficulty integer;was_active boolean;
begin
 if exists(select 1 from jsonb_object_keys(d) k where k not in('word_vi','word_en','category_id','difficulty','is_active')) then raise exception 'invalid_fields';end if;
 if length(btrim(d->>'word_vi')) not between 1 and 80 or length(btrim(d->>'word_en')) not between 1 and 80 then raise exception 'invalid_content';end if;
 if exists(select 1 from public.words where id is distinct from p_id and(lower(btrim(word_vi))=lower(btrim(d->>'word_vi')) or lower(btrim(word_en))=lower(btrim(d->>'word_en')))) then raise exception 'duplicate_content';end if;
 if p_id is not null then
  select * into w from public.words where id=p_id for update;
  if not found or w.admin_revision is distinct from p_revision then raise exception 'revision_conflict';end if;
  old_category:=w.category_id;old_difficulty:=w.difficulty;was_active:=w.is_active;
  -- Existing M13 live-word trigger remains authoritative.
  update public.words set word_vi=btrim(d->>'word_vi'),word_en=btrim(d->>'word_en'),category_id=(d->>'category_id')::bigint,
   difficulty=(d->>'difficulty')::smallint,is_active=(d->>'is_active')::boolean where id=p_id returning * into w;
 else
  insert into public.words(word_vi,word_en,category_id,difficulty,is_active) values(btrim(d->>'word_vi'),btrim(d->>'word_en'),(d->>'category_id')::bigint,(d->>'difficulty')::smallint,(d->>'is_active')::boolean) returning * into w;
 end if;
 if was_active and exists(select 1 from public.categories where id=old_category and is_active) and not exists(
  select 1 from public.words where category_id=old_category and difficulty=old_difficulty and is_active) then raise exception 'content_pool_unsafe';end if;
 return jsonb_build_object('id',w.id,'admin_revision',w.admin_revision,'category_id',w.category_id,'difficulty',w.difficulty,'is_active',w.is_active);
end;$$;

create function public.admin_save(p_resource text,p_id text,p_revision bigint,p_data jsonb,p_reason text,p_request uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare actor uuid;perm text;payload jsonb;cached jsonb;before_row jsonb;after_row jsonb;result jsonb;cid bigint;
 c public.cosmetic_catalog;a public.achievement_catalog;cfg public.operational_config;r public.player_reports;ad public.administrators;
begin
 if p_resource='administrators' then perform pg_advisory_xact_lock(170017,1);end if;
 perm:=case p_resource when 'words' then 'content.write' when 'categories' then 'content.write' when 'catalog' then 'catalog.write'
 when 'achievements' then 'achievements.write' when 'moderation' then 'moderation.write' when 'announcements' then 'announcements.write'
 when 'configuration' then 'configuration.write' when 'administrators' then 'administrators.manage' end;
 if perm is null then raise exception 'invalid_resource';end if;
 actor:=private.require_admin(perm);
 if jsonb_typeof(p_data) is distinct from 'object' then raise exception 'invalid_fields';end if;
 payload:=jsonb_build_object('id',p_id,'revision',p_revision,'data',p_data,'reason',p_reason);
 cached:=private.admin_begin('save.'||p_resource,p_request,payload);if cached is not null then return cached;end if;
 if p_resource in('words','categories') then perform pg_advisory_xact_lock(170017,2);end if;
 case p_resource
 when 'words' then
  select to_jsonb(w)-'word_vi'-'word_en' into before_row from public.words w where id=p_id::bigint;
  after_row:=private.admin_word(p_id::bigint,p_revision,p_data);p_id:=after_row->>'id';
  perform private.admin_content_health();
 when 'categories' then
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in('key','name_vi','name_en','is_active','sort_order')) then raise exception 'invalid_fields';end if;
  if length(btrim(p_data->>'name_vi')) not between 1 and 80 or length(btrim(p_data->>'name_en')) not between 1 and 80 then raise exception 'invalid_content';end if;
  if p_id is null then
   -- New categories start inactive so a draft word pool can be prepared safely.
   if (p_data->>'is_active')::boolean then raise exception 'category_start_inactive';end if;
   insert into public.categories(key,name_vi,name_en,is_active,sort_order) values(p_data->>'key',p_data->>'name_vi',p_data->>'name_en',false,(p_data->>'sort_order')::integer) returning id into cid;
  else
   select to_jsonb(v) into before_row from public.categories v where id=p_id::bigint for update;
   if before_row is null or (before_row->>'admin_revision')::bigint is distinct from p_revision then raise exception 'revision_conflict';end if;
   if p_data->>'key' is distinct from before_row->>'key' then raise exception 'immutable_identifier';end if;
   update public.categories set name_vi=p_data->>'name_vi',name_en=p_data->>'name_en',is_active=(p_data->>'is_active')::boolean,sort_order=(p_data->>'sort_order')::integer where id=p_id::bigint returning id into cid;
  end if;
  p_id:=cid::text;select to_jsonb(v) into after_row from public.categories v where id=cid;
  perform private.admin_content_health();
 when 'catalog' then
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in('id','kind','name_vi','name_en','description_vi','description_en','asset_ref','rarity','price','is_active','display_order')) then raise exception 'invalid_fields';end if;
  select * into c from public.cosmetic_catalog where id=p_id for update;
  before_row:=case when found then to_jsonb(c) end;
  if p_id is not null and(before_row is null or c.admin_revision is distinct from p_revision) then raise exception 'revision_conflict';end if;
  if p_id is not null and (p_data->>'id' is distinct from c.id or p_data->>'kind' is distinct from c.kind) then raise exception 'immutable_identifier';end if;
  if before_row is null or c.price is distinct from (p_data->>'price')::integer then perform private.require_admin('catalog.price.write');end if;
  -- Rendering supports only these trusted local glyph/frame/title identifiers.
  if not(case p_data->>'kind'
   when 'avatar' then p_data->>'asset_ref'=any(array['🦊','🐼','🐯','🐸','🐙','🦄','🐲','🦉','🐧','🦁','🐨','🐝','🤖','🧑‍🚀'])
   when 'frame' then p_data->>'asset_ref' in('frame_gold','frame_violet')
   when 'title' then p_data->>'asset_ref' in('title_detective','title_master') else false end)
   or length(coalesce(p_data->>'description_vi',''))>500 or length(coalesce(p_data->>'description_en',''))>500 then raise exception 'invalid_asset';end if;
  if before_row is null then
   insert into public.cosmetic_catalog(id,kind,name_vi,name_en,description_vi,description_en,asset_ref,rarity,price,is_active,display_order)
   values(p_data->>'id',p_data->>'kind',p_data->>'name_vi',p_data->>'name_en',coalesce(p_data->>'description_vi',''),coalesce(p_data->>'description_en',''),p_data->>'asset_ref',p_data->>'rarity',(p_data->>'price')::integer,(p_data->>'is_active')::boolean,(p_data->>'display_order')::integer) returning * into c;
  else
   update public.cosmetic_catalog set name_vi=p_data->>'name_vi',name_en=p_data->>'name_en',description_vi=coalesce(p_data->>'description_vi',''),description_en=coalesce(p_data->>'description_en',''),asset_ref=p_data->>'asset_ref',rarity=p_data->>'rarity',price=(p_data->>'price')::integer,is_active=(p_data->>'is_active')::boolean,display_order=(p_data->>'display_order')::integer,updated_at=clock_timestamp() where id=p_id returning * into c;
  end if;
  p_id:=c.id;after_row:=to_jsonb(c);
 when 'achievements' then
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in('name_vi','name_en','description_vi','description_en','icon_ref','display_order','is_active')) then raise exception 'condition_change_not_approved';end if;
  select * into a from public.achievement_catalog where id=p_id for update;
  if not found or a.admin_revision is distinct from p_revision then raise exception 'revision_conflict';end if;
  before_row:=to_jsonb(a);
  if length(p_data->>'name_vi') not between 1 and 80 or length(p_data->>'name_en') not between 1 and 80
   or length(p_data->>'description_vi') not between 1 and 500 or length(p_data->>'description_en') not between 1 and 500
   or p_data->>'icon_ref' not in('sports_esports','emoji_events','search','masks','visibility','military_tech','star','workspace_premium','collections','group') then raise exception 'invalid_content';end if;
  update public.achievement_catalog set name_vi=p_data->>'name_vi',name_en=p_data->>'name_en',description_vi=p_data->>'description_vi',description_en=p_data->>'description_en',icon_ref=p_data->>'icon_ref',display_order=(p_data->>'display_order')::integer,is_active=(p_data->>'is_active')::boolean where id=p_id returning * into a;
  after_row:=to_jsonb(a);
 when 'moderation' then
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in('status','internal_note')) then raise exception 'invalid_fields';end if;
  select * into r from public.player_reports where id=p_id::bigint for update;
  if not found or r.revision is distinct from p_revision then raise exception 'revision_conflict';end if;
  if not((r.status='pending' and p_data->>'status' in('under_review','dismissed')) or(r.status='under_review' and p_data->>'status' in('under_review','resolved','dismissed'))) then raise exception 'invalid_transition';end if;
  before_row:=jsonb_build_object('status',r.status,'revision',r.revision);
  update public.player_reports set status=p_data->>'status',internal_note=coalesce(p_data->>'internal_note',''),revision=revision+1 where id=r.id returning * into r;
  after_row:=jsonb_build_object('status',r.status,'revision',r.revision);
 when 'announcements' then
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in('title_vi','title_en','body_vi','body_en','status','severity','starts_at','expires_at')) then raise exception 'invalid_fields';end if;
  if p_id is null then
   if p_data->>'status'<>'draft' then raise exception 'announcement_start_draft';end if;
   insert into public.system_announcements(title_vi,title_en,body_vi,body_en,status,severity,starts_at,expires_at,author)
   values(p_data->>'title_vi',p_data->>'title_en',p_data->>'body_vi',p_data->>'body_en','draft',p_data->>'severity',(p_data->>'starts_at')::timestamptz,(p_data->>'expires_at')::timestamptz,actor) returning id into cid;
  else
   select jsonb_build_object('status',v.status,'revision',v.revision,'starts_at',v.starts_at,'expires_at',v.expires_at) into before_row from public.system_announcements v where id=p_id::bigint for update;
   if before_row is null or (before_row->>'revision')::bigint is distinct from p_revision then raise exception 'revision_conflict';end if;
   if before_row->>'status'='archived' then raise exception 'invalid_transition';end if;
   update public.system_announcements set title_vi=p_data->>'title_vi',title_en=p_data->>'title_en',body_vi=p_data->>'body_vi',body_en=p_data->>'body_en',status=p_data->>'status',severity=p_data->>'severity',starts_at=(p_data->>'starts_at')::timestamptz,expires_at=(p_data->>'expires_at')::timestamptz,revision=revision+1 where id=p_id::bigint returning id into cid;
  end if;
  p_id:=cid::text;select jsonb_build_object('status',v.status,'revision',v.revision,'starts_at',v.starts_at,'expires_at',v.expires_at) into after_row from public.system_announcements v where id=cid;
 when 'configuration' then
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in('announcements_visible','catalog_featured_count','adjustment_max')) then raise exception 'configuration_not_allowed';end if;
  if jsonb_typeof(p_data->'announcements_visible') is distinct from 'boolean' or jsonb_typeof(p_data->'catalog_featured_count') is distinct from 'number' or jsonb_typeof(p_data->'adjustment_max') is distinct from 'number' then raise exception 'invalid_fields';end if;
  select * into cfg from public.operational_config for update;
  if cfg.revision is distinct from p_revision then raise exception 'revision_conflict';end if;
  if (p_data->>'adjustment_max')::integer is distinct from cfg.adjustment_max then perform private.require_admin('economy.adjust');end if;
  before_row:=to_jsonb(cfg);
  update public.operational_config set announcements_visible=(p_data->>'announcements_visible')::boolean,catalog_featured_count=(p_data->>'catalog_featured_count')::integer,adjustment_max=(p_data->>'adjustment_max')::integer,revision=revision+1 returning * into cfg;
  after_row:=to_jsonb(cfg);p_id:='singleton';
 when 'administrators' then
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in('role','active')) then raise exception 'invalid_fields';end if;
  if p_id::uuid=actor then raise exception 'self_membership_change_denied';end if;
  if not exists(select 1 from auth.users where id=p_id::uuid and not coalesce(is_anonymous,false)) then raise exception 'admin_account_required';end if;
  select * into ad from public.administrators where user_id=p_id::uuid for update;
  before_row:=case when found then to_jsonb(ad) end;
  if before_row is not null and ad.revision is distinct from p_revision then raise exception 'revision_conflict';end if;
  if before_row is null and p_revision is not null then raise exception 'revision_conflict';end if;
  insert into public.administrators(user_id,role,active) values(p_id::uuid,p_data->>'role',(p_data->>'active')::boolean)
   on conflict(user_id) do update set role=excluded.role,active=excluded.active returning * into ad;
  after_row:=to_jsonb(ad);
 end case;
 result:=jsonb_build_object('id',p_id,'revision',coalesce(after_row->'admin_revision',after_row->'revision'));
 return private.admin_finish('save.'||p_resource,p_request,payload,p_resource,p_id,p_reason,before_row,after_row,result);
end;$$;

create function public.admin_adjust_coins(p_code text,p_amount integer,p_reason text,p_request uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid;balance integer;lim integer;payload jsonb;cached jsonb;result jsonb;begin
 perform private.require_admin('economy.adjust');
 if not exists(select 1 from public.administrators where user_id=auth.uid() and role='owner' and active) then raise exception 'admin_denied';end if;
 payload:=jsonb_build_object('code',p_code,'amount',p_amount,'reason',p_reason);
 cached:=private.admin_begin('economy.adjust',p_request,payload);if cached is not null then return cached;end if;
 select adjustment_max into lim from public.operational_config for share;
 if p_amount is null or p_amount=0 or p_amount::bigint not between -lim and lim then raise exception 'adjustment_limit';end if;
 select player_id into u from public.social_profiles where player_code=upper(btrim(p_code));
 select coins into balance from public.profiles where id=u for update;
 if not found then raise exception 'player_unavailable';end if;
 if balance::bigint+p_amount not between 0 and 2147483647 then raise exception 'insufficient_coins';end if;
 perform set_config('app.coin_source','admin:'||auth.uid()::text||':'||p_request::text,true);
 update public.profiles set coins=coins+p_amount where id=u;
 result:=jsonb_build_object('balance',balance+p_amount,'amount',p_amount);
 return private.admin_finish('economy.adjust',p_request,payload,'player',p_code,p_reason,jsonb_build_object('balance',balance),result,result);
end;$$;

create function public.admin_import_words(p_rows jsonb,p_apply boolean,p_reason text,p_request uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare row_data jsonb;n integer:=0;errors jsonb:='[]';payload jsonb;cached jsonb;result jsonb;msg text;begin
 perform private.require_admin('content.write');
 if p_apply is null or jsonb_typeof(p_rows) is distinct from 'array' or jsonb_array_length(p_rows) not between 1 and 200 then raise exception 'invalid_import';end if;
 payload:=jsonb_build_object('rows',p_rows,'reason',p_reason);
 if p_apply then cached:=private.admin_begin('content.import',p_request,payload);if cached is not null then return cached;end if;end if;
 perform pg_advisory_xact_lock(170017,2);
 -- Preview uses exactly the write validator inside a rolled-back subtransaction.
 begin
  for row_data in select value from jsonb_array_elements(p_rows) loop
   n:=n+1;
   begin perform private.admin_word(null,null,row_data);
   exception when others then
    get stacked diagnostics msg=MESSAGE_TEXT;
    errors:=errors||jsonb_build_array(jsonb_build_object('row',n,'error',case when msg in('duplicate_content','invalid_fields','invalid_content','content_pool_unsafe') then msg else 'invalid_row' end));
   end;
  end loop;
  begin perform private.admin_content_health();exception when others then errors:=errors||jsonb_build_array(jsonb_build_object('row',0,'error','content_pool_unsafe'));end;
  if not p_apply or jsonb_array_length(errors)>0 then raise exception using errcode='Z1700',message='rollback_import';end if;
 exception when sqlstate 'Z1700' then null;
 end;
 result:=jsonb_build_object('valid',jsonb_array_length(errors)=0,'errors',errors,'rows',n,'applied',p_apply and jsonb_array_length(errors)=0);
 if not p_apply or jsonb_array_length(errors)>0 then return result;end if;
 return private.admin_finish('content.import',p_request,payload,'words',null,p_reason,null,jsonb_build_object('created',n),result);
end;$$;
revoke all on function private.pick_room_word(uuid),private.reserve_guess_options(uuid),private.pick_room_word_m13(uuid),private.reserve_guess_options_m13(uuid),private.admin_content_health(),private.admin_word(bigint,bigint,jsonb) from public,anon,authenticated;
revoke all on function public.admin_save(text,text,bigint,jsonb,text,uuid),public.admin_adjust_coins(text,integer,text,uuid),public.admin_import_words(jsonb,boolean,text,uuid) from public,anon,authenticated;
grant execute on function public.admin_save(text,text,bigint,jsonb,text,uuid),public.admin_adjust_coins(text,integer,text,uuid),public.admin_import_words(jsonb,boolean,text,uuid) to authenticated;
