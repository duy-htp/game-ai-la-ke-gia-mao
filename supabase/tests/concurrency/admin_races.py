"""M17 deferred, LOCAL-only races. Never point this at a shared or remote DB.
Requires all migrations in a disposable local validation database. Creates random
fixtures and retains their append-only audit evidence; no trigger bypass/cleanup.
Run only during approved validation, after pgTAP: python3 supabase/tests/concurrency/admin_races.py
"""
import json
import uuid
from economy_races import sql, user_sql, race, check


def admin(uid, statement):
    return user_sql(uid, "select set_config('request.jwt.claims','{\"aal\":\"aal2\"}',true);" + statement)


def literal(value):
    return "'" + json.dumps(value).replace("'", "''") + "'::jsonb"


def main():
    owners = [str(uuid.uuid4()), str(uuid.uuid4())]
    player = str(uuid.uuid4())
    suffix = uuid.uuid4().hex
    items = ['m17_race_' + suffix + str(i) for i in range(2)]
    for uid in owners + [player]:
        sql(f"insert into auth.users(id,email,is_anonymous)values('{uid}','{uid}@m17-race.test',false);"
            f"insert into profiles(id,username,avatar_id,coins)values('{uid}','M17 local race','avatar_01',1000);")
    for uid in owners:
        sql(f"insert into administrators(user_id,role)values('{uid}','owner')")
    for item in items:
        sql(f"insert into cosmetic_catalog(id,kind,name_vi,name_en,asset_ref,rarity,price)"
            f"values('{item}','title','Thử','Test','title_detective','standard',300)")
    code = sql(f"select player_code from social_profiles where player_id='{player}'")
    request = str(uuid.uuid4())
    adjust = f"select admin_adjust_coins('{code}',50,'local race fixture','{request}')"
    result = race(lambda: admin(owners[0], adjust),
                  lambda: user_sql(player, f"select purchase_cosmetic('{items[0]}','{uuid.uuid4()}',300)"))
    check(all(s == 'ok' for s, _ in result), str(result))
    check(sql(f"select coins from profiles where id='{player}'") == '750', 'Lost balance update')
    result = race(lambda: admin(owners[0], adjust), lambda: admin(owners[0], adjust))
    check(all(s == 'ok' for s, _ in result), str(result))
    check(sql(f"select count(*) from admin_audit where actor='{owners[0]}' and request_id='{request}'") == '1', 'Duplicate audit')
    check(sql(f"select coins from profiles where id='{player}'") == '750', 'Retry charged again')
    item = items[1]
    data = json.loads(sql(f"select (to_jsonb(c)-'is_free'-'created_at'-'updated_at'-'admin_revision')::text from cosmetic_catalog c where id='{item}'"))
    data['price'] = 400
    revision = sql(f"select admin_revision from cosmetic_catalog where id='{item}'")
    purchase_id = str(uuid.uuid4())
    result = race(
        lambda: admin(owners[0], f"select admin_save('catalog','{item}',{revision},{literal(data)},'local price race','{uuid.uuid4()}')"),
        lambda: user_sql(player, f"select purchase_cosmetic('{item}','{purchase_id}',300)"))
    check(all(s == 'ok' for s, _ in result), str(result))
    receipt = sql(f"select count(*) from cosmetic_purchases where player_id='{player}' and request_id='{purchase_id}'")
    balance = sql(f"select coins from profiles where id='{player}'")
    check((receipt, balance) in [('1', '450'), ('0', '750')], 'Different price charged')
    if receipt == '1':
        user_sql(player, f"select purchase_cosmetic('{item}','{purchase_id}',300)")
        check(sql(f"select coins from profiles where id='{player}'") == '450', 'Receipt replay debited')
    else:
        check('price_changed' in result[1][1], 'Missing structured conflict')
    # Opposing role updates serialize before authorization. The losing actor is revoked.
    result = race(*[
        lambda i=i: admin(owners[i], f"select admin_save('administrators','{owners[1-i]}',1,'{{\"role\":\"viewer\",\"active\":true}}','local owner race','{uuid.uuid4()}')")
        for i in range(2)
    ])
    check(sum(s == 'ok' for s, _ in result) == 1, str(result))
    check(any('admin_denied' in output for status, output in result if status == 'error'), str(result))
    check(sql(f"select count(*) from administrators where user_id in('{owners[0]}','{owners[1]}') and role='owner' and active") == '1', 'Owners lost')
    check(sql(f"select coins=(select sum(amount) from coin_transactions where player_id=p.id) from profiles p where id='{player}'") == 't', 'Ledger conservation')
    print('PASS: adjust/purchase, duplicate adjustment, price/confirmation, opposing membership updates; local fixtures retained')


if __name__ == '__main__':
    main()
