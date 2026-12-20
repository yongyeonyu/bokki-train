"""Compare paired runs against the frozen original Q outputs."""
import csv
from pathlib import Path
from statistics import mean
root=Path(__file__).resolve().parents[1]/'Results'
def data(name):
    with (root/name).open() as f:
        rows={}
        for r in csv.DictReader(f):
            if r['limit'] not in ('2','5'):continue
            k=tuple(r[x] for x in ('automatedSeat','limit','mode','id','startMinute','count','seed'))
            assert k not in rows and r['winner'] in ('police','thief')
            assert 0<=int(r['used'])<=int(r['limit']) and int(r['paid'])==max(0,int(r['used'])-2)
            rows[k]=r
        assert len(rows)==28512
        return rows
with (root/'q-compare.csv').open('w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f)
    w.writerow('시점,역할,한판지원,상한,판수,이전승률%,새승률%,차이%p,패→승,승→패,이전평균초,새평균초,새평균추천,새평균차감'.split(','))
    for phase,label in [('early','초반'),('late','차량공개')]:
        old,new=[data(f'{v}-{phase}.csv') for v in ('hint','q256')]
        assert old.keys()==new.keys()
        for side,role in [('police','경찰'),('thief','도둑')]:
            for funded in (False,True):
                for limit in ('2','5'):
                    keys=[k for k in old if k[:2]==(side,limit) and (k[2]=='funded')==funded]
                    wins=[(old[k]['winner']==side,new[k]['winner']==side) for k in keys]
                    plus=wins.count((False,True));minus=wins.count((True,False))
                    def avg(db,col):
                        return round(mean(float(db[k][col]) for k in keys),2)
                    w.writerow([label,role,10 if funded else 0,limit,len(keys),*[round(100*mean(z),2) for z in zip(*wins)],round(100*(plus-minus)/len(keys),2),plus,minus,avg(old,'seconds1x'),avg(new,'seconds1x'),avg(new,'used'),avg(new,'paid')])
