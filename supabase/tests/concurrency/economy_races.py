"""Deferred LOCAL-only races. Uses fixed local Supabase Docker container.
Run after M15 migration: python3 supabase/tests/concurrency/economy_races.py
No provider calls; SSV events are local verifier-RPC fixtures.
"""
from concurrent.futures import ThreadPoolExecutor
import subprocess
import uuid

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from disposable_target import verified_target

CONTAINER = verified_target()

def sql(statement):
    return subprocess.run(
        ["docker", "exec", CONTAINER, "psql", "-U", "postgres", "-d", "postgres",
         "-Atq", "-v", "ON_ERROR_STOP=1", "-c", statement],
        capture_output=True, text=True, check=True).stdout.strip()

def user_sql(uid, statement):
    return sql(f"begin;set local role authenticated;select set_config('request.jwt.claim.sub','{uid}',true);{statement};commit;")

def race(a, b):
    with ThreadPoolExecutor(max_workers=2) as pool:
        futures = [pool.submit(a), pool.submit(b)]
        results = []
        for future in futures:
            try:
                results.append(("ok", future.result()))
            except subprocess.CalledProcessError as error:
                results.append(("error", error.stderr))
        return results

def check(condition, message):
    if not condition:
        raise AssertionError(message)

if __name__ == "__main__":
    players = [str(uuid.uuid4()), str(uuid.uuid4())]
    suffix = uuid.uuid4().hex
    items = ["race_a_" + suffix, "race_b_" + suffix]
    try:
        for player, balance in zip(players, [500, 300]):
            sql(f"insert into auth.users(id,email)values('{player}','{player}@economy-race.test');"
                f"insert into profiles(id,username,avatar_id,coins)values('{player}','Economy Race','avatar_01',{balance});")
        for item in items:
            sql(f"insert into cosmetic_catalog(id,kind,name_vi,name_en,asset_ref,rarity,price)"
                f"values('{item}','title','Đua','Race','title_detective','standard',300);")
        requests = [str(uuid.uuid4()), str(uuid.uuid4())]
        result = race(
            lambda: user_sql(players[0], f"select purchase_cosmetic('{items[0]}','{requests[0]}',300)"),
            lambda: user_sql(players[0], f"select purchase_cosmetic('{items[1]}','{requests[1]}',300)"))
        check(sum(status == "ok" for status, _ in result) == 1, str(result))
        check(any("insufficient_coins" in output for status, output in result if status == "error"), str(result))
        check(sql(f"select coins from profiles where id='{players[0]}'") == "200", "Overspending")
        winner = sql(f"select item_id from cosmetic_inventory where player_id='{players[0]}'")
        request = requests[items.index(winner)]
        result = race(
            lambda: user_sql(players[0], f"select purchase_cosmetic('{winner}','{request}',300)"),
            lambda: user_sql(players[0], f"select purchase_cosmetic('{winner}','{uuid.uuid4()}',300)"))
        check(all(status == "ok" for status, _ in result), str(result))
        check(sql(f"select count(*) from coin_transactions where player_id='{players[0]}' and reason='purchase'") == "1", "Duplicate charge")
        challenge = uuid.uuid4().hex + uuid.uuid4().hex
        event = uuid.uuid4().hex
        occurred = sql("select clock_timestamp()")
        sql(f"insert into ad_reward_challenges(token_hash,player_id,expires_at)"
            f"values(encode(extensions.digest('{challenge}','sha256'),'hex'),'{players[1]}',clock_timestamp()+interval '1 hour')")
        grant = (f"select process_verified_ad_reward('{challenge}','admob','{event}',"
                 f"'local-race-unit','{occurred}',repeat('b',64));")
        result = race(
            lambda: user_sql(players[1], f"select purchase_cosmetic('{items[0]}','{uuid.uuid4()}',300)"),
            lambda: sql("begin;select set_config('request.jwt.claim.role','service_role',true);" + grant + "commit;"))
        check(all(status == "ok" for status, _ in result), str(result))
        check(sql(f"select coins from profiles where id='{players[1]}'") == "50", "Purchase/reward lost update")
        sql("begin;select set_config('request.jwt.claim.role','service_role',true);" + grant + "commit;")
        for player in players:
            check(sql(f"select (select sum(amount) from coin_transactions where player_id=p.id)=p.coins and p.coins>=0 from profiles p where id='{player}'") == "t", "Ledger/balance mismatch")
        check(sql(f"select count(*) from coin_transactions where player_id='{players[1]}' and reason='rewarded_ad'") == "1", "Duplicate SSV audit")
        print("PASS: overspend, duplicate purchase/retry, purchase + verified reward, audit conservation")
    finally:
        # Only remove this run's random local fixtures.
        for player in players:
            sql(f"delete from ad_rewards where player_id='{player}';delete from ad_reward_challenges where player_id='{player}';delete from auth.users where id='{player}';")
        for item in items:
            sql(f"delete from cosmetic_catalog where id='{item}';")
