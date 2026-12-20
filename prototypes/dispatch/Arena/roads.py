import csv
from pathlib import Path
from statistics import mean
root=Path('Results')
matrix={}
for key,label in [('plain','차량 없음'),('car','차량 + CCTV'),('posts','차량 + CCTV + 검문')]:
    with (root/f'roads-{key}.csv').open() as f:
        rows=list(csv.DictReader(f))
    assert len(rows)==4752 and all(r['winner'] in ('police','thief') for r in rows)
    matrix[label]=rows
def ids(rows):return [tuple(r[k] for k in ('id','startMinute','count','automatedSeat','seed')) for r in rows]
assert len(set(ids(rows)))==4752 and all(ids(group)==ids(rows) for group in matrix.values())
with (root/'road-balance.csv').open('w',encoding='utf-8-sig') as f:
    w=csv.writer(f)
    w.writerow(['조건','규칙','판수','경찰 승률(%)','도둑 승률(%)','평균 1배속 초','탑승 판수','CCTV 포착','검문소 설치','검문 적발','검문 적발 판수'])
    for field in ['','count','startMinute','origin']:
        for val in sorted({r[field] for r in rows}) if field else ['전체']:
            for name,group in matrix.items():
                subset=[r for r in group if not field or r[field]==val]
                n=len(subset)
                rate=sum(r['winner']=='police' for r in subset)*100/n
                title='형사 '+val+'명' if field=='count' else {'700':'낮','1420':'심야'}.get(val,val)
                w.writerow([title,name,n,round(rate,2),round(100-rate,2),round(mean(float(r['seconds1x']) for r in subset),1),*[sum(int(r[col]) for r in subset) for col in ['vehicle','cameras','built','checks']],sum(int(r['checks'])>0 for r in subset)])
