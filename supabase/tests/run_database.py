"""Run SQL/pgTAP fixtures only against the positively verified disposable target."""
import argparse
import json
from pathlib import Path
import subprocess
import time
from disposable_target import verified_target


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--output', required=True)
    parser.add_argument('files', nargs='+')
    args = parser.parse_args()
    container = verified_target()
    base = ['docker','exec','-i',container,'psql','-X','-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1','-Atq']
    subprocess.run(base, input='create extension if not exists pgtap with schema extensions;', text=True, check=True, capture_output=True)
    output = Path(args.output); output.mkdir(parents=True, exist_ok=True)
    results=[]
    for name in args.files:
        file=Path(name).resolve()
        if file.parent != Path(__file__).resolve().parent/'database':
            raise ValueError('Only repository database fixtures are accepted')
        started=time.monotonic()
        result=subprocess.run(base,input='set search_path=public,extensions;\n'+file.read_text(),text=True,capture_output=True)
        lines=result.stdout.splitlines()
        assertions=sum(line.startswith(('ok ', 'not ok ')) for line in lines)
        failures=sum(line.startswith('not ok ') for line in lines)
        plans=[int(line[3:]) for line in lines if line.startswith('1..') and line[3:].isdigit()]
        passed=result.returncode==0 and failures==0 and len(plans)==1 and plans[0]==assertions
        (output/(file.name+'.log')).write_text(result.stdout+result.stderr)
        entry=dict(file=file.name,exit=result.returncode,assertions=assertions,failed=failures,plan=plans,passed=passed,seconds=round(time.monotonic()-started,3))
        results.append(entry); print(json.dumps(entry),flush=True)
        if not passed:
            print('\n'.join(l for l in (result.stdout+result.stderr).splitlines() if l.startswith(('not ok','#','ERROR:','CONTEXT:')))[:1500],flush=True)
    (output/'results.json').write_text(json.dumps(results,indent=2))
    return 0 if all(r['passed'] for r in results) else 1


if __name__=='__main__':
    raise SystemExit(main())
