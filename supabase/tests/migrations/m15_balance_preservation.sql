-- Execute only on a disposable LOCAL database at M14, before M15 is applied.
-- Never run on production/staging. Whole rehearsal is rolled back.
\set ON_ERROR_STOP on
begin;
insert into auth.users(id,email) values('92000000-0000-4000-8000-000000000001','m15-backfill@test');
insert into public.profiles(id,username,avatar_id,coins,xp,level)
 values('92000000-0000-4000-8000-000000000001','Backfill','avatar_09',137,621,2);
create temporary table before_m15 as select id,coins,xp,level,avatar_id from public.profiles;
create temporary table before_reward_counts as select (select count(*) from game_rewards) games,(select count(*) from ad_rewards) ads;
\ir ../../migrations/20261202010000_progression_economy.sql
do $$begin
 if exists(select id,coins,xp,level,avatar_id from before_m15 except select id,coins,xp,level,avatar_id from public.profiles)
 then raise exception 'Migration changed balances/progression/avatar';end if;
 if exists(select 1 from before_m15 b left join coin_transactions t on t.player_id=b.id and t.reason='opening'
 where t.id is null or t.amount<>b.coins or t.balance_after<>b.coins)
 then raise exception 'Opening balance audit mismatch';end if;
 if (select games from before_reward_counts)<>(select count(*) from game_rewards)
 or (select ads from before_reward_counts)<>(select count(*) from ad_rewards)
 then raise exception 'Migration replayed reward history';end if;
 if exists(select 1 from cosmetic_inventory)then raise exception 'Unexpected paid ownership backfill';end if;
end;$$;
rollback;
