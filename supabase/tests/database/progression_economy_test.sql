begin;
select no_plan();
insert into auth.users(id,email,is_anonymous) values
 ('91000000-0000-4000-8000-000000000001','economy-a@test',true),
 ('91000000-0000-4000-8000-000000000002','economy-b@test',true);
insert into profiles(id,username,avatar_id,coins) values
 ('91000000-0000-4000-8000-000000000001','Economy A','avatar_03',2000),
 ('91000000-0000-4000-8000-000000000002','Economy B','avatar_04',0);
select is((select coins from profiles where id='91000000-0000-4000-8000-000000000001'),2000,'Opening audit does not mutate balance');
select is((select amount from coin_transactions where player_id='91000000-0000-4000-8000-000000000001' and reason='opening'),2000,'Opening row captures exact pre-existing value');
select is((select count(*)::int from cosmetic_catalog where is_free),12,'All twelve avatars remain free');
select is((select price from cosmetic_catalog where id='avatar_robot'),300,'Server provisional robot price');
select ok(not exists(select 1 from (values
 ('avatar_robot',300),('avatar_astronaut',1200),('frame_gold',500),
 ('frame_violet',2000),('title_detective',500),('title_master',3000)
) v(id,price) left join cosmetic_catalog c on c.id=v.id where c.price is distinct from v.price),
 'All seed prices are authoritative provisional prices');
select ok(not has_function_privilege('authenticated','public.process_verified_ad_reward(text,text,text,text,timestamptz,text)','execute'),'SSV processing remains privileged after M15');
select set_config('request.jwt.claim.sub','91000000-0000-4000-8000-000000000001',true);
set local role authenticated;
select is(get_my_economy()->'profile'->>'avatar_id','avatar_03','Avatar selection preserved');
select throws_ok($$update profiles set coins=99999$$,'42501',null,'No direct client balance write');
select throws_ok($$update cosmetic_catalog set price=0$$,'42501',null,'No client pricing manipulation');
select throws_ok($$insert into cosmetic_inventory values(auth.uid(),'frame_gold',clock_timestamp(),'coin_purchase')$$,'42501',null,'No client inventory insertion');
select throws_ok($$select * from coin_transactions$$,'42501',null,'History is RPC only');
select throws_ok($$select * from cosmetic_inventory$$,'42501',null,'Inventory is RPC only');
select is((purchase_cosmetic('avatar_robot','91000000-0000-4000-8000-000000000010',300)->'receipt'->>'charged')::int,300,'Purchase charges server price');
select is((get_my_economy()->'profile'->>'coins')::int,1700,'Purchase debits once');
select is((purchase_cosmetic('avatar_robot','91000000-0000-4000-8000-000000000010',300)->'receipt'->>'charged')::int,300,'Retry returns original receipt');
select is((get_my_economy()->'profile'->>'coins')::int,1700,'Retry does not debit');
select is((purchase_cosmetic('avatar_robot','91000000-0000-4000-8000-000000000011',300)->'receipt'->>'charged')::int,0,'Different request for owned item costs zero');
select throws_ok($$select purchase_cosmetic('frame_gold','91000000-0000-4000-8000-000000000010',500)$$,'P0001','purchase_request_conflict','Key cannot be reused with another item');
select throws_ok($$select purchase_cosmetic('missing','91000000-0000-4000-8000-000000000012',0)$$,'P0001','cosmetic_not_found','Missing item rejected');
select throws_ok($$select purchase_cosmetic('title_master','91000000-0000-4000-8000-000000000013',3000)$$,'P0001','insufficient_coins','Insufficient balance rejected');
select throws_ok($$select equip_cosmetic('frame','frame_gold')$$,'P0001','cosmetic_not_owned','Cannot equip unowned item');
select throws_ok($$select equip_cosmetic('frame','avatar_robot')$$,'P0001','invalid_cosmetic_slot','Slot type enforced');
select is(equip_cosmetic('avatar','avatar_robot')->'profile'->'cosmetics'->'avatar'->>'id','avatar_robot','Owned avatar can be equipped');
select is(equip_cosmetic('avatar',null)->'profile'->>'avatar_id','avatar_03','Default restores original free avatar');
select is(equip_cosmetic('avatar','avatar_07')->'profile'->>'avatar_id','avatar_07','Free avatars remain selectable without purchasing');
reset role;
update cosmetic_catalog set is_active=false where id='avatar_robot';
set local role authenticated;
select is(equip_cosmetic('avatar','avatar_robot')->'profile'->'cosmetics'->'avatar'->>'id','avatar_robot','Inactive but owned stays equip-able');
select is((purchase_cosmetic('avatar_robot','91000000-0000-4000-8000-000000000010',300)->'receipt'->>'charged')::int,300,'Successful retry works after deactivation');
select is(jsonb_array_length(get_my_coin_history(1,null)->'items'),1,'History page limit');
select ok((get_my_coin_history(1,null)->>'next_id') is not null,'History exposes next cursor');
select is(jsonb_array_length(get_my_coin_history(1,(get_my_coin_history(1,null)->>'next_id')::bigint)->'items'),1,'History next page');
select set_config('request.jwt.claim.sub','91000000-0000-4000-8000-000000000002',true);
select throws_ok($$select purchase_cosmetic('avatar_robot','91000000-0000-4000-8000-000000000020',300)$$,'P0001','cosmetic_unavailable','Inactive cannot be purchased');
select throws_ok($$select equip_cosmetic('avatar','avatar_robot')$$,'P0001','cosmetic_not_owned','Cross-account ownership does not authorize equipment');
select is(jsonb_array_length(get_my_coin_history()->'items'),1,'Other account only sees its opening balance');
select is((get_my_economy()->'profile'->>'coins')::int,0,'Other account balance untouched');
reset role;
-- Same UID identity upgrade must not move/copy inventory or ledger.
update auth.users set is_anonymous=false where id='91000000-0000-4000-8000-000000000001';
select is((select count(*)::int from cosmetic_inventory where player_id='91000000-0000-4000-8000-000000000001'),1,'Inventory survives same-UID identity upgrade');
select is((select sum(amount)::int from coin_transactions where player_id='91000000-0000-4000-8000-000000000001'),1700,'Audited sum equals authoritative balance');
select is((select count(*)::int from coin_transactions where player_id='91000000-0000-4000-8000-000000000001' and reason='purchase'),1,'Exactly one debit row');
-- Real M12 RPC, not a substitute grant path.
insert into ad_reward_challenges(token_hash,player_id,expires_at)
 values(encode(extensions.digest(repeat('a',64),'sha256'),'hex'),'91000000-0000-4000-8000-000000000001',clock_timestamp()+interval '1 hour');
select set_config('request.jwt.claim.role','service_role',true);
select is((process_verified_ad_reward(repeat('a',64),'admob','abcdef1234567890','local-test-unit',clock_timestamp(),repeat('b',64))->>'credited_now')::int,50,'Verified reward still grants exactly fifty');
select is((select coins from profiles where id='91000000-0000-4000-8000-000000000001'),1750,'Reward composes with purchase balance');
select is((select amount from coin_transactions where player_id='91000000-0000-4000-8000-000000000001' and reason='rewarded_ad'),50,'Verified reward audited once');
select is(private.rewarded_daily_maximum(),10,'M12 cap unchanged');
select throws_ok($$update profiles set coins=-1 where id='91000000-0000-4000-8000-000000000001'$$,'23514',null,'No negative authoritative balance');
select is((select sum(amount)::int from coin_transactions where player_id='91000000-0000-4000-8000-000000000001'),1750,'Failed debit cannot leave ledger changes');

select set_config('request.jwt.claim.sub','91000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claim.role','authenticated',true);
set local role authenticated;
select lives_ok($$select purchase_cosmetic('frame_gold','91000000-0000-4000-8000-000000000030',500)$$,'Frame purchase');
select lives_ok($$select purchase_cosmetic('title_detective','91000000-0000-4000-8000-000000000031',500)$$,'Title purchase');
select is(equip_cosmetic('frame','frame_gold')->'profile'->'cosmetics'->'frame'->>'id','frame_gold','Frame equipment');
select is(equip_cosmetic('title','title_detective')->'profile'->'cosmetics'->'title'->>'id','title_detective','Title equipment');
select ok(not ((equip_cosmetic('frame',null)->'profile'->'cosmetics') ? 'frame'),'Frame can be removed for free');
select is((get_my_economy()->'profile'->>'coins')::int,750,'Equip and unequip do not charge coins');
select throws_ok($$select private.cosmetic_projection('91000000-0000-4000-8000-000000000002')$$,'42501',null,'No arbitrary private projection RPC');
select * from finish();
rollback;
