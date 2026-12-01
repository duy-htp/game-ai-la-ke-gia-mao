-- Reuse the single M17 configuration record, revision, RBAC and audit receipts.
alter table public.operational_config
 add column maintenance_enabled boolean not null default false,
 add column maintenance_vi text not null default '',
 add column maintenance_en text not null default '',
 add column maintenance_starts_at timestamptz,
 add column maintenance_ends_at timestamptz,
 add column android_min_build integer not null default 0 check(android_min_build>=0),
 add column android_latest_build integer not null default 0 check(android_latest_build>=android_min_build),
 add column ios_min_build integer not null default 0 check(ios_min_build>=0),
 add column ios_latest_build integer not null default 0 check(ios_latest_build>=ios_min_build),
 add column update_vi text not null default '',add column update_en text not null default '',
 add column required_vi text not null default '',add column required_en text not null default '',
 add column android_store_url text not null default '',add column ios_store_url text not null default '',
 add constraint release_text_bounds check(length(maintenance_vi)<=500 and length(maintenance_en)<=500 and length(update_vi)<=500 and length(update_en)<=500 and length(required_vi)<=500 and length(required_en)<=500),
 add constraint release_store_destinations check((android_store_url='' or android_store_url='https://play.google.com/store/apps/details?id=com.duyhtp.ailakegiamao') and (ios_store_url='' or ios_store_url ~ '^https://apps\.apple\.com/app/id[0-9]+$')),
 add constraint maintenance_window check(maintenance_ends_at is null or maintenance_starts_at is null or maintenance_ends_at>maintenance_starts_at);
create function public.get_release_configuration() returns jsonb language sql security definer set search_path='' as $$
 select to_jsonb(c)-array['singleton','adjustment_max','announcements_visible','catalog_featured_count'] from public.operational_config c;
$$;
create function public.admin_update_release_configuration(p_data jsonb,p_revision bigint,p_reason text,p_request uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare c public.operational_config;b jsonb;r jsonb;payload jsonb:=jsonb_build_object('data',p_data,'revision',p_revision,'reason',p_reason);begin
 perform private.assert_account_access();perform private.require_admin('configuration.write');
 r:=private.admin_begin('release.configuration',p_request,payload);if r is not null then return r;end if;
 if p_data is null or jsonb_typeof(p_data)<>'object' or exists(select 1 from jsonb_object_keys(p_data)k where k not in
 ('maintenance_enabled','maintenance_vi','maintenance_en','maintenance_starts_at','maintenance_ends_at','android_min_build','android_latest_build','ios_min_build','ios_latest_build','update_vi','update_en','required_vi','required_en','android_store_url','ios_store_url')) then raise exception 'configuration_not_allowed';end if;
 select * into c from public.operational_config for update;
 if c.revision is distinct from p_revision then raise exception 'revision_conflict';end if;b:=to_jsonb(c);
 c:=jsonb_populate_record(c,p_data);
 update public.operational_config set maintenance_enabled=c.maintenance_enabled,maintenance_vi=c.maintenance_vi,maintenance_en=c.maintenance_en,
 maintenance_starts_at=c.maintenance_starts_at,maintenance_ends_at=c.maintenance_ends_at,
 android_min_build=c.android_min_build,android_latest_build=c.android_latest_build,ios_min_build=c.ios_min_build,ios_latest_build=c.ios_latest_build,
 update_vi=c.update_vi,update_en=c.update_en,required_vi=c.required_vi,required_en=c.required_en,
 android_store_url=c.android_store_url,ios_store_url=c.ios_store_url,revision=revision+1 returning * into c;
 return private.admin_finish('release.configuration',p_request,payload,'configuration','release',p_reason,b,to_jsonb(c),jsonb_build_object('revision',c.revision));
end;$$;
revoke all on function public.get_release_configuration(),public.admin_update_release_configuration(jsonb,bigint,text,uuid) from public,anon,authenticated;
grant execute on function public.get_release_configuration() to anon,authenticated;
grant execute on function public.admin_update_release_configuration(jsonb,bigint,text,uuid) to authenticated;
-- Maintenance is presentation-only: existing games, recovery and callbacks continue.
-- This is NOT a security or deployment compatibility boundary.
