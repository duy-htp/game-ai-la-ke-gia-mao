#!/usr/bin/env bash
set -euo pipefail
db="$(python3 "$(dirname "$0")/../disposable_target.py" "$0")"
player="$(uuidgen | tr '[:upper:]' '[:lower:]')"
event_prefix="${player//-/}"
ssv_race_dir=$(mktemp -d /tmp/money_race.XXXXXX)
run_service(){ docker exec "$db" psql -U postgres -d postgres -v ON_ERROR_STOP=1 -Atq -c "begin;select set_config('request.jwt.claim.role','service_role',true);$1;commit;"; }
cleanup(){ docker exec "$db" psql -U postgres -d postgres -q -c "delete from monetization_events where player_id='$player';delete from player_entitlements where player_id='$player';delete from ad_rewards where player_id='$player';delete from ad_reward_challenges where player_id='$player';delete from profiles where id='$player';delete from auth.users where id='$player';" >/dev/null 2>&1||true;rm -f "$ssv_race_dir"/*;rmdir "$ssv_race_dir"; }
trap cleanup EXIT
docker exec "$db" psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q -c "insert into auth.users(id,email)values('$player','race@money.test');insert into profiles(id,username,avatar_id)values('$player','Money Race','avatar_01');"
# Local fixture challenges; real clients obtain random challenges through the RPC.
# Use a fixed timestamp shared by retries, taken from this local DB run.
event_time=$(docker exec "$db" psql -U postgres -d postgres -Atq -c "select clock_timestamp()")
reward_sql(){
  local n="$1"
  printf "select process_verified_ad_reward('$event_prefix'||lpad('%s',32,'0'),'admob','$event_prefix'||lpad('%s',8,'0'),'race-unit','%s',repeat('b',64));" "$n" "$n" "$event_time"
}
docker exec "$db" psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q -c "insert into ad_reward_challenges(token_hash,player_id,expires_at) select encode(extensions.digest('$event_prefix'||lpad(i::text,32,'0'),'sha256'),'hex'),'$player',clock_timestamp()+interval '1 hour' from generate_series(1,12) i;"
for n in {1..9}; do run_service "$(reward_sql "$n")" >/dev/null; done
run_service "$(reward_sql 10)" >"$ssv_race_dir"/reward1 2>&1&a=$!
run_service "$(reward_sql 11)" >"$ssv_race_dir"/reward2 2>&1&b=$!
wait "$a";wait "$b"
read -r granted coins <<<"$(docker exec "$db" psql -U postgres -d postgres -Atq -F ' ' -c "select count(*)filter(where status='granted'),(select coins from profiles where id='$player')from ad_rewards where player_id='$player'")"
[[ "$granted $coins" == "10 500" ]]||{ echo "reward race failed: grants=$granted coins=$coins";exit 1; }
# Concurrent retries of both events cannot consume additional slots or coins.
run_service "$(reward_sql 10)" >"$ssv_race_dir"/retry1 2>&1&a=$!
run_service "$(reward_sql 11)" >"$ssv_race_dir"/retry2 2>&1&b=$!
wait "$a";wait "$b"
read -r granted coins <<<"$(docker exec "$db" psql -U postgres -d postgres -Atq -F ' ' -c "select count(*)filter(where status='granted'),(select coins from profiles where id='$player')from ad_rewards where player_id='$player'")"
[[ "$granted $coins" == "10 500" ]]||{ echo "retry race failed";exit 1; }
# Move fixtures to yesterday, then race the SAME new transaction.
docker exec "$db" psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q -c "update ad_rewards set granted_at=granted_at-interval '1 day' where player_id='$player' and status='granted';"
run_service "$(reward_sql 12)" >"$ssv_race_dir"/duplicate1 2>&1&a=$!
run_service "$(reward_sql 12)" >"$ssv_race_dir"/duplicate2 2>&1&b=$!
wait "$a";wait "$b"
coins=$(docker exec "$db" psql -U postgres -d postgres -Atq -c "select coins from profiles where id='$player'")
[[ "$coins" == "550" ]]||{ echo "duplicate grant race failed";exit 1; }
run_service "select process_verified_entitlement_event('$player','revenuecat','race-purchase-0001','race-original-tx',true,'$event_time');" >"$ssv_race_dir"/ent1 2>&1&a=$!
run_service "select process_verified_entitlement_event('$player','revenuecat','race-purchase-0001','race-original-tx',true,'$event_time');" >"$ssv_race_dir"/ent2 2>&1&b=$!
wait "$a";wait "$b"
read -r entitlements events active <<<"$(docker exec "$db" psql -U postgres -d postgres -Atq -F ' ' -c "select (select count(*)from player_entitlements where player_id='$player'),(select count(*)from monetization_events where player_id='$player'),(select active from player_entitlements where player_id='$player')")"
[[ "$entitlements $events $active" == "1 1 t" ]]||{ echo "entitlement race failed: $entitlements $events $active";exit 1; }
# Race independent purchases, then refund only one source.
run_service "select process_verified_entitlement_event('$player','revenuecat','race-refund-original','race-original-tx',false,clock_timestamp());" >/dev/null
run_service "select process_verified_entitlement_event('$player','revenuecat','race-source-a','race-source-a',true,'$event_time');" >"$ssv_race_dir"/sourcea 2>&1&a=$!
run_service "select process_verified_entitlement_event('$player','revenuecat','race-source-b','race-source-b',true,'$event_time');" >"$ssv_race_dir"/sourceb 2>&1&b=$!
wait "$a";wait "$b"
run_service "select process_verified_entitlement_event('$player','revenuecat','race-refund-a','race-source-a',false,clock_timestamp());" >/dev/null
active=$(docker exec "$db" psql -U postgres -d postgres -Atq -c "select active from player_entitlements where player_id='$player'")
[[ "$active" == "t" ]]||{ echo "independent purchase race failed";exit 1; }
echo "PASS: tenth-slot race capped at 10/+500, retries unchanged, concurrent same-event granted once and duplicate purchase produced one active entitlement"
