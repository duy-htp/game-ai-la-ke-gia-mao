"""M16 deferred LOCAL-only concurrency suite; does not run on import.
Uses fixed local Docker container through economy_races.sql; no remote URL.
Run only during approved validation after M16 migration:
  python3 supabase/tests/concurrency/social_races.py
"""
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier
import json
import uuid
from economy_races import sql, user_sql, check


def simultaneous(*operations):
    barrier = Barrier(len(operations))

    def run(operation):
        barrier.wait(timeout=10)
        return operation()

    with ThreadPoolExecutor(max_workers=len(operations)) as pool:
        futures = [pool.submit(run, operation) for operation in operations]
        return [future.result(timeout=30) for future in futures]


def call(player, expression):
    output = user_sql(player, 'select ' + expression)
    return json.loads(output.splitlines()[-1])


if __name__ == '__main__':
    players = [str(uuid.uuid4()) for _ in range(205)]
    a, b, c, d, e = players[:5]
    rooms = []
    try:
        check(sql('select max_friends=200 and outgoing_pending=20 and request_attempts=20 from social_config') == 't',
              'Suite expects provisional seed limits; use isolated local DB')
        values = ','.join(f"('{p}','{p}@social-race.test')" for p in players)
        sql('insert into auth.users(id,email) values ' + values)
        values = ','.join(f"('{p}','Social Race','avatar_01')" for p in players)
        sql('insert into profiles(id,username,avatar_id) values ' + values)
        ids = ','.join(f"'{p}'" for p in players)
        sql(f'update social_profiles set allow_requests=true,allow_invites=true where player_id in({ids})')
        codes = dict(line.split('|') for line in sql(f'select player_id,player_code from social_profiles where player_id in({ids})').splitlines())

        def relationship(actor, action, target):
            return call(actor, f"social_relationship_action('{action}','{codes[target]}')")

        result = simultaneous(lambda: relationship(a, 'request', b), lambda: relationship(b, 'request', a))
        check(sorted(r['status'] for r in result) == ['incoming_pending', 'ok'], str(result))
        pair = f"a=least('{a}'::uuid,'{b}'::uuid) and b=greatest('{a}'::uuid,'{b}'::uuid)"
        check(sql(f"select count(*) from social_relationships where {pair} and status='pending'") == '1', 'Crossed requests duplicated or auto accepted')
        requester = sql(f'select requester from social_relationships where {pair}')
        recipient = b if requester == a else a
        result = simultaneous(lambda: relationship(recipient, 'accept', requester), lambda: relationship(requester, 'block', recipient))
        check(all('error' not in r or r['error'] == 'player_unavailable' for r in result), str(result))
        check(sql(f"select status from social_relationships where {pair}") == 'closed', 'Accept/block left friendship')
        relationship(requester, 'unblock', recipient)
        relationship(a, 'request', b)
        relationship(b, 'accept', a)
        relationship(a, 'request', c)
        relationship(c, 'accept', a)
        relationship(a, 'request', d)
        relationship(d, 'accept', a)
        room = call(a, f"create_room('impostor',3,'{uuid.uuid4()}')")
        rooms.append(room['room_id'])
        invite_b = call(a, f"send_room_invitation('{rooms[0]}','{codes[b]}')")['id']
        invite_c = call(a, f"send_room_invitation('{rooms[0]}','{codes[c]}')")['id']
        invite_d = call(a, f"send_room_invitation('{rooms[0]}','{codes[d]}')")['id']
        result = simultaneous(lambda: call(b, f"room_invitation_action({invite_b},'accept')"), lambda: call(b, f"room_invitation_action({invite_b},'accept')"))
        check(all(r.get('room', {}).get('room_id') == rooms[0] for r in result), str(result))
        check(sql(f"select count(*) from room_players where player_id='{b}' and left_at is null") == '1', 'Duplicate membership')
        # One final seat: two independent invites and ordinary join_room compete.
        result = simultaneous(lambda: call(c, f"room_invitation_action({invite_c},'accept')"),
                              lambda: call(d, f"room_invitation_action({invite_d},'accept')"),
                              lambda: user_sql(e, f"do $$begin perform join_room('{room['code']}'); exception when sqlstate 'P0001' then if SQLERRM <> 'room_full' then raise; end if; end$$"))
        check(sql(f"select count(*) from room_players where room_id='{rooms[0]}' and left_at is null") == '3', 'Room capacity race')
        check(sql(f"select count(*) from room_players where room_id='{rooms[0]}' and player_id in('{c}','{d}','{e}') and left_at is null") == '1', 'Exactly one final seat')
        # Final friend slot: both independently valid pending requests target e.
        fixtures = players[5:204]  # 199 accepted, leaving one of 200 slots.
        values = ','.join(f"(least('{e}'::uuid,'{p}'::uuid),greatest('{e}'::uuid,'{p}'::uuid),'{e}','accepted')" for p in fixtures)
        sql('insert into social_relationships(a,b,requester,status) values ' + values)
        relationship(a, 'request', e)
        relationship(b, 'request', e)
        result = simultaneous(lambda: relationship(e, 'accept', a), lambda: relationship(e, 'accept', b))
        check(sum(r.get('status') == 'ok' for r in result) == 1 and sum(r.get('error') == 'social_limit' for r in result) == 1, str(result))
        check(sql(f"select private.social_friend_count('{e}')") == '200', 'Friend cap race')
        # Final outstanding slot uses shared actor serialization across different pairs.
        f = players[204]
        values = ','.join(f"(least('{f}'::uuid,'{p}'::uuid),greatest('{f}'::uuid,'{p}'::uuid),'{f}','pending')" for p in fixtures[:19])
        sql('insert into social_relationships(a,b,requester,status) values ' + values)
        result = simultaneous(lambda: relationship(f, 'request', a), lambda: relationship(f, 'request', b))
        check(sum(r.get('status') == 'ok' for r in result) == 1 and sum(r.get('error') == 'social_limit' for r in result) == 1, str(result))
        check(sql(f"select count(*) from social_relationships where requester='{f}' and status='pending'") == '20', 'Pending cap race')
        # Same achievement reconciled concurrently: one unlock/one notification.
        sql(f"update profiles set games_played=1 where id='{d}'")
        simultaneous(lambda: call(d, 'get_my_achievements()'), lambda: call(d, 'get_my_achievements()'))
        check(sql(f"select count(*) from player_achievements where player_id='{d}' and achievement_id='first_game'") == '1', 'Duplicate unlock')
        check(sql(f"select count(*) from social_notifications where recipient='{d}' and event_key='achievement:first_game'") == '1', 'Duplicate achievement notice')
        print('PASS: crossed requests, accept/block, duplicate invitation, last room seat, last friend slot, last pending slot, achievement dedup')
    finally:
        # Delete only this run's random local fixtures, never reset the database.
        for room in rooms:
            sql(f"delete from room_players where room_id='{room}';delete from rooms where id='{room}'")
        ids = ','.join(f"'{p}'" for p in players)
        sql(f'delete from auth.users where id in({ids})')
