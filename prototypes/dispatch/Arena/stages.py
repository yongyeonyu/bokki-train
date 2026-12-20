"""Validate paired five-stage matches and report conditional win rates."""
import csv,statistics
from collections import defaultdict
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'Results'
modes={'free':'무료','hints':'추가 추천 허용','support':'한 판 지원','funded':'지원과 추가 추천 허용'}
groups=defaultdict(dict)
with (root/'stages.csv').open() as f:
    for r in csv.DictReader(f):
        seat,mode=r['automatedSeat'],r['mode']
        stage=int(r['stage'])
        k=tuple(r[x] for x in ('id','startMinute','count','crime','seed','trial','tactic'))
        assert -25<=int(r['bias'])<=25 and int(r['windows'])>=0
        group=groups[seat,mode,stage]
        assert k not in group and r['winner'] in ('police','thief')
        assert int(r['paid'])==max(0,int(r['used'])-2)
        assert 0<=int(r['used'])<=(2 if mode in ('free','support') else 5)
        assert 0<=int(r['events'])<=2 and float(r['seconds1x'])>0
        group[k]=(int(seat==r['winner']),float(r['seconds1x']),int(r['paid']),int(r['events']),int(r['used']))
reference=groups['police','free',1].keys()
assert len(groups)==40 and len(reference)==2640 and all(g.keys()==reference for g in groups.values())
assert [len(set(z)) for z in zip(*reference)]==[22,2,3,10,18,20,2]
with (root/'stage-summary.csv').open('w',encoding='utf-8-sig',newline='') as f:
    out=csv.writer(f)
    out.writerow('역할,조건,단계,판수,승률%,평균초,중앙초,평균추천,추가추천사용판,평균비상금차감(원),평균신규이벤트,무료대비패→승,무료대비승→패'.split(','))
    for seat,label in [('police','경찰'),('thief','도둑')]:
        for mode,title in modes.items():
            prior=1.01
            for stage in range(1,6):
                g=groups[seat,mode,stage]
                w,t,p,e,u=zip(*g.values())
                rate=statistics.mean(w)
                assert rate<prior,(seat,mode,stage)
                prior=rate
                flips=[g[k][0]-groups[seat,'free',stage][k][0] for k in reference]
                def avg(v):return round(statistics.mean(v),2)
                mean_cost=statistics.mean(p)+(10 if mode in ('support','funded') else 0)
                out.writerow([label,title,stage,len(w),round(rate*100,2),avg(t),round(statistics.median(t),2),avg(u),sum(x>0 for x in p),round(mean_cost*1_000_000),avg(e),flips.count(1),flips.count(-1)])
print('PASS 105600 matches, 2640 paired cases per cell, 8 decreasing curves, all finished')
# Compare both roles separately before aggregating the common public table.
targets={'free':[75,62.5,50,37.5,25],'support':[90,80,70,60,50]}
def rate(seat,mode,stage):
    return 100*statistics.mean(v[0] for v in groups[seat,mode,stage].values())
with (root/'market-targets.csv').open('w',encoding='utf-8-sig',newline='') as f:
    out=csv.writer(f)
    out.writerow(['역할','조건','단계','판수','공통 목표%','실측%','차이%p'])
    deviations=[]
    for mode,rates in targets.items():
        for stage,target in enumerate(rates,1):
            for seat,role in [('police','경찰'),('thief','도둑')]:
                observed=rate(seat,mode,stage)
                deviations.append(abs(observed-target))
                out.writerow([role,modes[mode],stage,len(reference),target,round(observed,2),round(observed-target,2)])
    print('Mean and maximum absolute deviation (pp)',round(statistics.mean(deviations),2),round(max(deviations),2))
with (root/'common-rates.csv').open('w',encoding='utf-8-sig',newline='') as f:
    out=csv.writer(f)
    out.writerow(['단계','무료 목표%','무료 실측%','지원 목표%','지원 실측%','실측 상승%p','최대 역할별 오차%p'])
    for i in range(5):
        a,b=targets['free'][i],targets['support'][i]
        x,y=[[rate(s,m,i+1) for s in ('police','thief')] for m in targets]
        u,v=statistics.mean(x),statistics.mean(y)
        err=max(abs(z-t) for z,t in zip(x+y,[a,a,b,b]))
        out.writerow([i+1,a,round(u,2),b,round(v,2),round(v-u,2),round(err,2)])
assert max(deviations)<=2, 'A role is more than 2 pp away from its target'
