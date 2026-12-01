-- M19: written, NOT RUN. Execute only in disposable M20 database; rollback fixtures.
begin;
select no_plan();
insert into auth.users(id,is_anonymous) values
 ('a1900000-0000-4000-8000-000000000001',true),
 ('a1900000-0000-4000-8000-000000000002',false),
 ('a1900000-0000-4000-8000-000000000003',false);
insert into auth.sessions(id,user_id,created_at,updated_at) select id,id,clock_timestamp(),clock_timestamp() from auth.users where id::text like 'a1900000-%';
insert into public.profiles(id,username,avatar_id) select id,'M19 fixture','avatar_01' from auth.users where id::text like 'a1900000-%';
insert into public.administrators(user_id,role) values('a1900000-0000-4000-8000-000000000003','owner');
insert into public.rooms(id,code,host_id,created_by,game_type,status,create_request_id)
 values('a1900000-0000-4000-8000-000000000021','XYZ234','a1900000-0000-4000-8000-000000000001','a1900000-0000-4000-8000-000000000001','impostor','in_game',gen_random_uuid());
insert into public.room_players(room_id,player_id,seat) values('a1900000-0000-4000-8000-000000000021','a1900000-0000-4000-8000-000000000001',1);
insert into public.games(id,room_id,round_number,status,category_id,keyword_id,phase_started_at,phase_ends_at,started_by,start_request_id,impostor_count,clue_seconds,discussion_seconds)
 select 'a1900000-0000-4000-8000-000000000022','a1900000-0000-4000-8000-000000000021',1,'role_reveal',category_id,id,clock_timestamp(),clock_timestamp()+interval '1 hour','a1900000-0000-4000-8000-000000000001',gen_random_uuid(),1,30,60 from public.words order by id limit 1;
insert into public.game_players(game_id,player_id,role,turn_order) values('a1900000-0000-4000-8000-000000000022','a1900000-0000-4000-8000-000000000001','normal',1);
select set_config('request.jwt.claims',jsonb_build_object('sub','a1900000-0000-4000-8000-000000000001','session_id','a1900000-0000-4000-8000-000000000001','role','authenticated','iat',extract(epoch from clock_timestamp())::bigint)::text,true);
set local role authenticated;
select throws_ok($$select request_account_deletion(gen_random_uuid(),'wrong')$$,'P0001','identity_verification_required','Guest needs session-bound confirmation');
select set_config('test.confirmation',prepare_account_deletion()->>'confirmation',true);
select set_config('test.challenge',create_ad_reward_challenge()->>'challenge',true);
select is(request_account_deletion('a1900000-0000-4000-8000-000000000011',current_setting('test.confirmation'))->>'state','access_revoked','Guest accepted without linking');
select is(request_account_deletion('a1900000-0000-4000-8000-000000000012','wrong')->>'request_id','a1900000-0000-4000-8000-000000000011','Duplicate cannot create another deletion');
select throws_ok($$select get_my_profile()$$,'P0001','account_unavailable','Previously issued JWT cannot read through RPC');
select throws_ok($$select complete_profile('Recreate','avatar_01')$$,'P0001','account_unavailable','Cannot recreate profile');
select is((select count(*) from public.profiles),0::bigint,'Direct SELECT denied by restrictive RLS');
select is(account_deletion_status()->>'state','access_revoked','Status remains available');
select throws_ok($$select finish_account_deletion('a1900000-0000-4000-8000-000000000001')$$,'42501',null,'Client cannot finish privileged deletion');
reset role;
select ok(exists(select 1 from room_players where player_id='a1900000-0000-4000-8000-000000000001' and left_at is null),'Active membership preserved until existing game ends');
select is((select status from games where id='a1900000-0000-4000-8000-000000000022'),'role_reveal','Deletion does not force an outcome');
select is((select username from profiles where id='a1900000-0000-4000-8000-000000000001'),'Deleted player','Name erased');
select ok(exists(select 1 from social_profiles where player_id='a1900000-0000-4000-8000-000000000001' and not global_board and not friends_board),'Player code reserved, boards disabled');
select is((select count(*) from social_relationships where 'a1900000-0000-4000-8000-000000000001'::uuid in(a,b)),0::bigint,'Relationships removed');
select set_config('request.jwt.claims','{"role":"service_role"}',true);
set local role service_role;
select ok(claim_account_deletion('a1900000-0000-4000-8000-000000000001'),'First worker obtains lease');
select ok(not claim_account_deletion('a1900000-0000-4000-8000-000000000001'),'Concurrent worker defers');
select is(process_verified_ad_reward(current_setting('test.challenge'),'admob','1900000000000001','fixture-unit',clock_timestamp(),repeat('a',64))->>'status','account_deleted','Late verified SSV rejected durably');
select throws_ok($$select finish_account_deletion('a1900000-0000-4000-8000-000000000001')$$,'P0001','auth_removal_pending','No premature completion');
reset role;
select is((select count(*) from ad_rewards where player_id='a1900000-0000-4000-8000-000000000001' and status='granted'),0::bigint,'No SSV credit');
delete from auth.users where id='a1900000-0000-4000-8000-000000000001';
set local role service_role;
select is(finish_account_deletion('a1900000-0000-4000-8000-000000000001')->>'state','auth_removed','Finish after Auth deletion');
select lives_ok($$select process_verified_entitlement_event('a1900000-0000-4000-8000-000000000001','revenuecat','m19-event-001','m19-original-001',false,clock_timestamp())$$,'Refund evidence still accepted for original owner');
reset role;
select ok(exists(select 1 from ad_rewards where provider_event_id='1900000000000001'),'Transaction evidence survives Auth deletion');
select set_config('request.jwt.claims',jsonb_build_object('sub','a1900000-0000-4000-8000-000000000002','session_id','a1900000-0000-4000-8000-000000000002','role','authenticated','iat',extract(epoch from clock_timestamp())::bigint)::text,true);
set local role authenticated;
select is(account_deletion_status(),null::jsonb,'Cannot read another account deletion');
select throws_ok($$select request_account_deletion(gen_random_uuid(),current_setting('test.confirmation'))$$,'P0001','identity_verification_required','Confirmation cannot be used across accounts');
select set_config('test.google_confirmation',prepare_account_deletion()->>'confirmation',true);
select is(request_account_deletion(gen_random_uuid(),current_setting('test.google_confirmation'))->>'state','access_revoked','Nonanonymous account follows same verified UID flow');
reset role;
select set_config('request.jwt.claims',jsonb_build_object('sub','a1900000-0000-4000-8000-000000000003','session_id','a1900000-0000-4000-8000-000000000003','role','authenticated','iat',extract(epoch from clock_timestamp())::bigint)::text,true);
set local role authenticated;
select throws_ok($$select prepare_account_deletion()$$,'P0001','administrator_deprovision_required','Ordinary deletion cannot remove Owner');
select throws_ok($$select admin_update_release_configuration('{}',1,'test configuration',gen_random_uuid())$$,'P0001','admin_mfa_required','Release config requires MFA');
select lives_ok($$select get_release_configuration()$$,'Public safe release config');
reset role;
select ok(not exists(select 1 from pg_class where relname in('account_deletions','deletion_verifications') and(not relrowsecurity or not relforcerowsecurity)),'Lifecycle tables FORCE RLS');
select * from finish();
rollback;
