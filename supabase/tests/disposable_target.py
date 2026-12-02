"""Fail-closed target verification for mutating local backend tests.

M20_TEST_MANIFEST must identify a newly provisioned disposable stack. Merely
being localhost, or having a familiar container name, is not sufficient.
"""
import json
import os
from pathlib import Path
import re
import subprocess


def validate_manifest(m):
    project = m.get('project', '')
    if not re.fullmatch(r'm20b-[a-z0-9_-]+', project):
        raise ValueError('disposable project required')
    if m.get('container') != 'supabase_db_' + project:
        raise ValueError('container/project mismatch')
    if m.get('host') != '127.0.0.1' or m.get('database') != 'postgres':
        raise ValueError('explicit local database required')
    if m.get('port') in (None, 54322) or not isinstance(m['port'], int):
        raise ValueError('existing/default database port forbidden')
    if m.get('api') != f"http://127.0.0.1:{m.get('api_port')}" or m.get('api_port') in (None, 54321):
        raise ValueError('explicit isolated API required')
    if not re.fullmatch(r'[a-f0-9]{64}', m.get('marker', '')):
        raise ValueError('disposable marker required')
    if not m.get('container_id') or not m.get('volume'):
        raise ValueError('container and volume identities required')
    return m


def command(args):
    return subprocess.check_output(args, text=True).strip()


def verified_target(fixture_file=None):
    location = os.environ.get('M20_TEST_MANIFEST')
    if not location:
        raise ValueError('M20_TEST_MANIFEST required; no default stack')
    m = validate_manifest(json.loads(Path(location).read_text()))
    info = json.loads(command(['docker', 'inspect', m['container']]))[0]
    if info['Id'] != m['container_id'] or info['Config']['Labels'].get('com.supabase.cli.project') != m['project']:
        raise ValueError('container identity mismatch')
    ports = info['NetworkSettings']['Ports'].get('5432/tcp') or []
    if not any(p['HostPort'] == str(m['port']) for p in ports):
        raise ValueError('database port mismatch')
    mounts = info['Mounts']
    if not any(x.get('Name') == m['volume'] and x['Destination'] == '/var/lib/postgresql/data' for x in mounts):
        raise ValueError('database volume mismatch')
    volume = json.loads(command(['docker', 'volume', 'inspect', m['volume']]))[0]
    if (volume.get('Labels') or {}).get('com.supabase.cli.project') != m['project']:
        raise ValueError('volume ownership mismatch')
    api = json.loads(command(['docker', 'inspect', 'supabase_kong_' + m['project']]))[0]
    if api['Config']['Labels'].get('com.supabase.cli.project') != m['project']:
        raise ValueError('API project mismatch')
    if not any(p['HostPort'] == str(m['api_port']) for p in (api['NetworkSettings']['Ports'].get('8000/tcp') or [])):
        raise ValueError('API port mismatch')
    base = ['docker', 'exec' , m['container'], 'psql', '-U', 'postgres', '-d', m['database'], '-Atq', '-v', 'ON_ERROR_STOP=1', '-c']
    identity = command(base + ["select current_database()||':'||marker from m20_validation.identity"])
    if identity != 'postgres:' + m['marker']:
        raise ValueError('database disposable marker mismatch')
    if fixture_file:
        ids = sorted(set(re.findall(r'[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}', Path(fixture_file).read_text())))
        if ids:
            values = ','.join("'" + i + "'::uuid" for i in ids)
            found = command(base + [f'select (select count(*) from auth.users where id in ({values})) + (select count(*) from public.rooms where id in ({values})) + (select count(*) from public.games where id in ({values}))'])
            if found != '0':
                raise ValueError('fixture IDs already exist; refuse cleanup ownership ambiguity')
    return m['container']


if __name__ == '__main__':
    import sys
    try:
        print(verified_target(sys.argv[1] if len(sys.argv) > 1 else None))
    except (ValueError, KeyError, OSError, subprocess.CalledProcessError):
        sys.exit('Unsafe/ambiguous test target: refused before mutation')
