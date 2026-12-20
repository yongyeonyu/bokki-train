"""Run bash Arena/run.sh hints and PHASE=late bash Arena/run.sh hints first."""
import csv
from pathlib import Path
from collections import defaultdict
from statistics import mean
root=Path(__file__).resolve().parents[1]/'Results'
def read(name):
    with (root/name).open() as f:
        yield from csv.DictReader(f)
def key(r):
    return tuple(r[x] for x in ('id','startMinute','count','automatedSeat','seed'))
baseline={(mode,*key(r)):r for mode in ('mobility','alley','funded') for r in read(f'funds-{mode}.csv')}
assert len(baseline)==14256
with (root/'hints.csv').open('w',encoding='utf-8-sig',newline='') as f:
    out=csv.writer(f)
    out.writerow('시점,역할,작전,추천한도,판수,승률%,평균추천,평균차감,추가구매판수,평균1배속초,기준한도,패→승,승→패,승률차%p'.split(','))
    for phase,label in [('early','초반부터'),('late','차량 공개 후')]:
        groups=defaultdict(dict)
        for r in read(f'hint-{phase}.csv'):
            k=(r['mode'],*key(r))
            n=int(r['limit'])
            assert r['winner'] in ('police','thief') and 0<=int(r['used'])<=n
            assert int(r['paid'])==max(0,int(r['used'])-2)
            if n==0:
                assert all(r[x]==baseline[k][x] for x in ('winner','gameMinutes','seconds1x'))
            assert n not in groups[k]
            groups[k][n]=r
        assert groups.keys()==baseline.keys() and all(set(v)=={0,1,2,5} for v in groups.values())
        for seat,role in [('police','경찰'),('thief','도둑')]:
            for mode,op in [('both','지원 없음 합계'),('funded','10점 지원'),('mobility','기동'),('alley','골목')]:
                rows=[v for (m,_,_,_,s,_),v in groups.items() if s==seat and (m!='funded' if mode=='both' else m==mode)]
                for n in [0,1,2,5]:
                    ref=2 if n==5 else 0
                    def avg(x):
                        return round(mean(float(v[n][x]) for v in rows),2)
                    def win(v,j):
                        return v[j]['winner']==seat
                    plus=sum(win(v,n) and not win(v,ref) for v in rows)
                    minus=sum(not win(v,n) and win(v,ref) for v in rows)
                    out.writerow([label,role,op,n,len(rows),round(100*mean(win(v,n) for v in rows),2),avg('used'),avg('paid'),sum(int(v[n]['paid'])>0 for v in rows),avg('seconds1x'),ref,plus,minus,round(100*(plus-minus)/len(rows),2)])
