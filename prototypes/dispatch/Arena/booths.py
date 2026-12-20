"""Rotate omitted pairs so every site is absent equally often for each size."""
import csv, subprocess, sys
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
root=Path('Results')
out=root/'booths'
out.mkdir(exist_ok=True)
from booth_layouts import layouts
strategies={'keep':'끝까지 보유','drop':'즉시 폐기','pickup':'상황별 폐기'}
def run(job):
    strategy,sites,shard=job
    return subprocess.check_output([sys.argv[1],str(shard),'4',strategy,sites])
with ThreadPoolExecutor(4) as pool:
    for layout,sites in layouts:
        for strategy in strategies:
            reference=(root/(strategy+'.csv')).read_bytes()
            jobs=[(strategy,','.join(map(str,sorted(sites))),i) for i in range(4)]
            data=reference.splitlines(keepends=True)[0]+b''.join(pool.map(run,jobs))
            if layout=='base': assert data==reference, strategy
            assert len(data.splitlines())==4753 and b',timeout,' not in data
            (out/f'{len(sites)}-{layout}-{strategy}.csv').write_bytes(data)
            print(layout,len(sites),strategy,sum(r['winner']=='thief' for r in csv.DictReader(data.decode().splitlines())),flush=True)
