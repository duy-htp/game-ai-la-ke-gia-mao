-- M14: written for deferred integration validation; migration required.
begin;
select plan(13);
insert into auth.users(id,email) values
 ('89000000-0000-4000-8000-000000000001','m14-host@test'),
 ('89000000-0000-4000-8000-000000000002','m14-member@test');
insert into public.profiles(id,username,avatar_id)
 select id,'Revision '||right(id::text,1),'avatar_01'
 from auth.users where email like 'm14-%@test';
select set_config('request.jwt.claim.sub','89000000-0000-4000-8000-000000000001',true);
set local role authenticated;
do $$begin perform public.create_room('impostor',6,'89000000-0000-4000-8000-000000000010');end;$$;
select set_config('m14.revision',public.get_current_room()->>'revision',true);
select lives_ok($$select public.update_room_content_settings(1,'food',45,120,2,current_setting('m14.revision')::bigint, (public.get_current_room()->>'room_id')::uuid)$$,'Matching revision saves settings');
select throws_ok($$select public.update_room_content_settings(1,'random',30,90,null,current_setting('m14.revision')::bigint, (public.get_current_room()->>'room_id')::uuid)$$,'P0001','stale_room_settings','Old revision cannot overwrite newer settings');
select is(public.get_current_room()->'settings'->>'category_key','food','Rejected mutation preserves category');
select is((public.get_current_room()->'settings'->>'word_difficulty')::int,2,'Rejected mutation preserves difficulty');
select throws_ok($$select public.update_room_content_settings(1,'random',30,90,null,null, (public.get_current_room()->>'room_id')::uuid)$$,'P0001','stale_room_settings','Missing revision is rejected');
select ok(to_regprocedure('public.update_room_settings(integer,text,integer,integer)') is null,'Unversioned legacy public path removed');
select ok(to_regprocedure('public.update_room_content_settings(integer,text,integer,integer,integer)') is null,'Five-argument public path removed');
select throws_ok($$select private.update_room_settings(1,'random',30,90)$$,'42501',null,'Client cannot bypass revision via private helper');
select throws_ok($$select public.update_room_content_settings(1,'food',45,120,2,(public.get_current_room()->>'revision')::bigint,'89000000-0000-4000-8000-000000000099')$$,'P0001','stale_room_settings','Request bound to another room cannot mutate current room');
select set_config('m14.room_code',public.get_current_room()->>'code',true);
select set_config('request.jwt.claim.sub','89000000-0000-4000-8000-000000000002',true);
do $$begin perform public.join_room(current_setting('m14.room_code'));perform public.set_ready(true);end;$$;
select throws_ok($$select public.update_room_content_settings(1,'food',30,90,1,(public.get_current_room()->>'revision')::bigint, (public.get_current_room()->>'room_id')::uuid)$$,'P0001','host_required','Member cannot mutate host settings even with current revision');
select set_config('request.jwt.claim.sub','89000000-0000-4000-8000-000000000001',true);
select lives_ok($$select public.update_room_content_settings(1,'food',45,120,1,(public.get_current_room()->>'revision')::bigint, (public.get_current_room()->>'room_id')::uuid)$$,'Host can save after fresh snapshot');
select is((public.get_current_room()->'settings'->>'word_difficulty')::int,1,'New difficulty is authoritative');
reset role;
select ok(not exists(select 1 from public.room_players where player_id='89000000-0000-4000-8000-000000000002' and is_ready and left_at is null),'Settings reset member readiness');
select * from finish();
rollback;
