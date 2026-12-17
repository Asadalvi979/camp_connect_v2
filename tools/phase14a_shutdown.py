"""Verify the named disposable stack has released its lock, processes and recorded ports."""
from datetime import datetime, timezone
import errno
import fcntl
import json
import os
from pathlib import Path
import re
import socket
import sys

import phase03
from phase14a_verify import ROOT, STACK, EVIDENCE


def verify():
    work=phase03.workspace(STACK)
    state=next(p for p in (phase03.LOCAL/'cli/stacks').glob('*/state.json')
               if json.loads(p.read_text())['identity']['projectRoot']==str(work))
    with (state.parent/'owner.lock').open() as lock:
        try:
            fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
            free=True
        except BlockingIOError:
            free=False
    status=json.loads(phase03.cli(work,'stack','status','--stack',STACK,'--output-format','json'))
    assert status['identity']['name']==STACK and status['identity']['project_root']==str(work)
    ports={}
    for f in EVIDENCE.glob('check*.json'):
        for line in json.loads(f.read_text()).get('observations',[]):
            parsed=re.fullmatch(r'(API_URL|DB_URL|MAILPIT_URL|STUDIO_URL) 127\.0\.0\.1 (\d+)',line)
            if parsed:ports[parsed[1]]=int(parsed[2])
    assert {'API_URL','DB_URL','MAILPIT_URL'}<=ports.keys()
    checks={}
    for name,port in ports.items():
        with socket.socket() as s:
            s.settimeout(1)
            result=s.connect_ex(('127.0.0.1',port))
            checks[name]={'port':port,'result':errno.errorcode.get(result,str(result))}
    active=[]
    for p in Path('/proc').glob('[0-9]*'):
        try:
            if int(p.name)==os.getpid():continue
            cwd=(p/'cwd').resolve(strict=True)
            args=(p/'cmdline').read_bytes().decode(errors='replace').split('\0')
            exe=Path(args[0]).name
            if cwd.is_relative_to(work) or (cwd==ROOT and (
                any(a in ('tools/phase07_ui.cjs','supabase/integration/architecture-gates.mjs','tools/phase05_browser.mjs') for a in args)
                or (exe.startswith('dart') and ('test' in args or 'build' in args or 'compile' in args))
                or (exe.startswith('node') and any('supabase/tests/' in a for a in args))
            )):
                active.append({'pid':int(p.name),'executable':exe})
        except (OSError,ValueError):pass
    states={item['service']:item['state'] for item in status['services']}
    passed=(free and status['owner']=='unavailable' and not status['endpoints'] and bool(states)
            and set(states.values())<={'stopped','unavailable'} and not active
            and all(p['result']=='ECONNREFUSED' for p in checks.values()))
    result={'checked':datetime.now(timezone.utc).isoformat(),'stack':STACK,'ownerLockAvailable':free,
            'cliOwner':status['owner'],'endpointCount':len(status['endpoints']),'services':states,
            'ports':checks,'ownedProcesses':active,'exit':0 if passed else 1}
    target=EVIDENCE/'shutdown.json'
    if target.exists():
        target=EVIDENCE/('shutdown-'+datetime.now(timezone.utc).strftime('%H%M%S')+'.json')
    target.write_text(json.dumps(result,indent=2)+'\n')
    print('Verified shutdown' if passed else 'Shutdown needs attention')
    return result['exit']

if __name__=='__main__':sys.exit(verify())
