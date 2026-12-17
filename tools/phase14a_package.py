"""Index only asserted final-build frames, verify their hashes, and package local evidence."""
from collections import Counter
from hashlib import file_digest
from pathlib import Path
import json
import re
import subprocess
import zipfile
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[1]
DOC=ROOT/'Documentation'
OUT=DOC/'Phase14A'
OLD=DOC/'Phase14'
REC=OUT/'Receipts'
MAIN=DOC/'CampConnect_Phase_14A_Completion_Report.md'
ZIP=OUT/'CampConnect_Phase14A_OwnerReview.zip'

def digest(path):
    with path.open('rb') as f: return file_digest(f,'sha256').hexdigest()

def read(path): return json.loads(path.read_text())

def manifest():
    history=read(REC/'baseline.json')
    assert all(digest(ROOT/p)==h for p,h in history['historical'].items())
    expected=history['migrations']
    assert expected=={p.name:digest(p) for p in (ROOT/'supabase/migrations').glob('*.sql')}
    source={s.split('  ',1)[1] for s in (OLD/'Source.sha256').read_text().splitlines()}
    source.update(p for p in subprocess.check_output(['git','ls-files','--others','--exclude-standard','--','supabase','tools','lib','test'],cwd=ROOT,text=True).splitlines() if p)
    (OUT/'Source.sha256').write_text(''.join(f'{digest(ROOT/p)}  {p}\n' for p in sorted(source)))
    return len(source)

def frames():
    build=digest(ROOT/'build/phase14a-web/main.dart.js')
    current={}
    for f in sorted((OUT/'screenshots').glob('*/index.json'),key=lambda p:p.stat().st_mtime):
        d=read(f)
        for e in d['entries']:
            png=f.parent/e['file']
            assert png.is_file() and e['sha256']==digest(png)
            with Image.open(png) as im: assert list(im.size)==e['viewport']
            if e['build']==build:
                key=(e['scenario'],*e['viewport'],e['textScale'])
                current[key]={**e,'receipt':str(f.relative_to(OUT)), 'path':str(png.relative_to(OUT))}
    rows=sorted(current.values(),key=lambda e:(e['scenario'],e['textScale'],e['viewport'][0]))
    counts=Counter(e['sha256'] for e in rows)
    lines=['# Phase 14A screenshot index','',f'{len(rows)} indexed frames, {len(counts)} distinct SHA-256 values. Current Web build `{build}`. Each row references its individual post-assertion capture receipt. Earlier build attempts and Phase 14 originals are excluded from this index.','','| Scenario and role | Viewport and text | File and checksum | Visible assertion and receipt |','|---|---|---|---|']
    for e in rows:
        lines.append(f"| {e['scenario']} · {e['role']} | {e['viewport'][0]} × {e['viewport'][1]} · {e['textScale']*100}% | [PNG]({e['path']}) · `{e['sha256']}` | {e['visible']} [Receipt]({e['receipt']}) |")
    for h,n in counts.items():
        if n>1: lines.append(f'\n{n} byte-identical frames share `{h}`.')
    (OUT/'Screenshot_Index.md').write_text('\n'.join(lines)+'\n')
    return rows

def comparisons(rows):
    index=(OLD/'Screenshot_Index.md').read_text()
    oldpaths=[OLD/p for p in re.findall(r'\[PNG\]\(([^)]+)\)',index)]
    pairs=[
        ('desktop-thread','private-conversation-1440','conversation',1440,1),
        ('wide-thread','private-conversation-1920','conversation',1920,1),
        ('mobile-inbox','inbox-390','inbox',390,1),
        ('enlarged-inbox','inbox-1440','enlarged-inbox',1440,2),
        ('message-receipt','acknowledged-message-390','receipt-read',390,1),
        ('report','report-selected-evidence-390','voluntary-evidence',390,1),
    ]
    results=[]
    for label,oldname,newname,width,scale in pairs:
        olds=[f for f in oldpaths if f.stem==oldname]
        if label=='enlarged-inbox': olds=[f for f in olds if 'large' in str(f)]
        news=[r for r in rows if r['scenario']==newname and r['viewport'][0]==width and r['textScale']==scale]
        if not olds or not news:continue
        old=olds[0];new=OUT/news[0]['path']
        ims=[]
        for f in [old,new]:
            with Image.open(f) as im:
                tile=im.convert('RGB');tile.thumbnail((900,650),Image.Resampling.LANCZOS);ims.append(tile)
        w=max(i.width for i in ims);h=max(i.height for i in ims)
        card=Image.new('RGB',(w*2+36,h+62),'#f7f7f2');d=ImageDraw.Draw(card)
        font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',17)
        for j,(im,heading) in enumerate(zip(ims,['Phase 14 · historical','Phase 14A · current'])):
            x=12+j*(w+12);d.text((x,10),heading,fill='#173a4a',font=font);card.paste(im,(x,44))
        out=OUT/'comparisons'/f'{label}.png';card.save(out)
        results.append({'file':str(out.relative_to(OUT)),'sha256':digest(out),'historical':str(old.relative_to(DOC)),'historicalSha256':digest(old),'current':news[0]['path'],'currentSha256':digest(new)})
    (OUT/'comparisons/index.json').write_text(json.dumps(results,indent=2)+'\n')
    return results

def backend():
    directory='backend-final' if (REC/'backend-final/inventory.json').exists() and read(REC/'backend-final/inventory.json')['exit']==0 else 'backend-qualified'
    result=read(REC/directory/'inventory.json')
    assert result['files']==[suite['file'] for suite in result['suites']]
    assert len(result['files'])==len(set(result['files']))
    assert all(digest(ROOT/path)==checksum for path,checksum in result['sourceHashes'].items())
    assert all(sum(suite['totals'][key] for suite in result['suites'])==total for key,total in result['totals'].items())
    lines=['# Embedded backend test inventory','',f"Command `{result['command']}` with per-process TAP capture. Node {result['node']}, {result['started']} through {result['ended']}, exit {result['exit']}. Base revision `{result['revision']}`. Each test file has a recorded input hash.",'',f"{len(result['suites'])} separate files, totals {result['totals']}. The Phase 14 receipt retained only the final six named results. The original command ran each file in its own Node process. Summing the final TAP summary of just one process loses all preceding files.",'','The first Phase 14A collection attempts encountered EPERM collecting child output. Their inventories remain in Receipts and contribute zero cases to the qualified run. The collector regression covers nested leaves, skipped and todo cases, cancellation and interrupted streams. [Full inventory](Receipts/'+directory+'/inventory.json) · [Collector tests](Receipts/inventory-collector.tap)','']
    for suite in result['suites']:
        lines+=['## '+suite['file'],'',f"Exit {suite['exit']}. {suite['totals']}. [Sanitized TAP](Receipts/{directory}/{suite['file']}.tap)",'']
        lines.extend(f"- {e['status']} · {e['name']}" for e in suite['events'] if not e['container'])
        lines.append('')
    (OUT/'Backend_Test_Inventory.md').write_text('\n'.join(lines)+'\n')

def archive(rows,pairs):
    included=[MAIN,*OUT.glob('*.md'),OUT/'Source.sha256',*(p for p in REC.rglob('*') if p.is_file()),
              *(OUT/r['path'] for r in rows),*(OUT/'screenshots').glob('*/index.json'),
              *(OUT/p['file'] for p in pairs),OUT/'comparisons/index.json']
    pending=ZIP.with_suffix('.zip.tmp')
    with zipfile.ZipFile(pending,'w',compression=zipfile.ZIP_DEFLATED) as z:
        for p in sorted(set(included)):
            z.write(p,p.relative_to(DOC))
    with zipfile.ZipFile(pending) as z:
        assert z.testzip() is None
        from hashlib import sha256
        expected={str(p.relative_to(DOC)) for p in included}
        assert len(z.namelist())==len(expected) and set(z.namelist())==expected
        for path,checksum in [(r['path'],r['sha256']) for r in rows]+[(p['file'],p['sha256']) for p in pairs]:
            assert sha256(z.read('Phase14A/'+path)).hexdigest()==checksum
        secrets=re.compile(rb'(?:eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}|sb_secret_[A-Za-z0-9_-]{12,}|postgres(?:ql)?://[^/@\s]+:[^/@\s]+@|-----BEGIN [A-Z ]*PRIVATE KEY-----|[?&](?:token|X-Amz-Signature)=[^&\s]{12,})',re.I)
        for name in z.namelist():
            if name.endswith(('.json','.md','.tap','.sha256')):
                assert not secrets.search(z.read(name)), f'Review sensitive material in {name}'
        for line in z.read('Phase14A/Source.sha256').decode().splitlines():
            checksum,name=line.split('  ',1)
            assert digest(ROOT/name)==checksum
    pending.replace(ZIP)
    print(f'{len(rows)} indexed frames, {len(pairs)} comparisons, verified archive {digest(ZIP)}')

if __name__=='__main__':
    import sys
    count=manifest();backend();rows=frames();pairs=comparisons(rows)
    print(f'{count} sources; {len(rows)} frames')
    if '--archive' in sys.argv: archive(rows,pairs)
