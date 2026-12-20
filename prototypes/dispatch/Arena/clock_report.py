"""Run after bash Arena/run.sh clock and bash Arena/run.sh jitter."""
import csv,json
from pathlib import Path
from collections import defaultdict
root=Path('Results')
rates=[1,2,4,8]
modes={'mobility':'기동','alley':'골목','funded':'비상금'}
seats={'police':'경찰','thief':'도둑'}
def key(r):return tuple(r[k] for k in ['id','startMinute','count','automatedSeat','seed','mode'])
def load(test):
    data={i:{} for i in [0,*rates]}
    with (root/(test+'-trials.csv')).open() as f:
        for r in csv.DictReader(f):
            d=data[int(r['liveRate'])]
            assert key(r) not in d and r['winner'] in seats
            d[key(r)]=r
    assert len(data[0])==14256 and all(d.keys()==data[0].keys() for d in data.values())
    if test=='clock':
        for m in modes:
            with (root/f'funds-{m}.csv').open() as f:
                for old in csv.DictReader(f):
                    r=data[0][key(dict(old,mode=m))]
                    assert all(r[k]==old[k] for k in ('winner','gameMinutes','seconds1x','alleys','cards','items'))
    return data
def collect(test):
    data=load(test)
    groups=defaultdict(list)
    for k,r in data[0].items():
        tags=['전체','형사 '+r['count']+'명','낮' if r['startMinute']=='700' else '심야',r['origin']]
        for tag in tags:
            for mode in [modes[r['mode']]]+(['일반 합계'] if r['mode']!='funded' else []):
                groups[seats[r['automatedSeat']],mode,tag].append(k)
    def stats(keys,rate):
        n=len(keys)
        wins=0;up=0;down=0
        sums=[0.0]*10
        for k in keys:
            r=data[rate][k]
            ok=r['winner']==r['automatedSeat']
            base=data[0][k]['winner']==r['automatedSeat']
            wins+=ok;up+=base and not ok;down+=ok and not base
            for i,c in enumerate(('minutes','seconds1x','sleepSeconds','alleys','reviews','cards','duels','postHits','cameras','privateCalls')):sums[i]+=float(r[c])
        return [n,100*wins/n,*[x/n for x in sums],up,down]
    return [[*g,*[stats(ks,i) for i in (0,*rates)]] for g,ks in groups.items()]
experiments={'4분 고정':collect('clock'),'3~5분 변동':collect('jitter')}
def wall(a,rate,held):
    minutes,base,sleep,alley,reviews,cards=a[2:8]
    fixed=sleep+alley*0.65
    return (base-fixed)/rate+fixed+cards*3+(reviews*2 if held else 0)
with (root/'clock-balance.csv').open('w',encoding='utf-8-sig') as f:
    w=csv.writer(f)
    w.writerow(['검토 간격','역할','작전','조건','배속','조건당 판수','정지 승률 %','진행 승률 %','정지 이득 %p','정지만 승','진행만 승','정지 게임 분','진행 게임 분','정지 예상 초','진행 예상 초','정지 검토 횟수','진행 검토 횟수','정지 선택창 수','진행 선택창 수'])
    for test,groups in experiments.items():
        for seat,mode,tag,a,*others in groups:
            for rate,b in zip(rates,others):
                w.writerow([test,seat,mode,tag,rate,a[0],*[round(x,2) for x in (a[1],b[1],a[1]-b[1],b[-2],b[-1],a[2],b[2],wall(a,rate,True),wall(b,rate,False),a[6],b[6],a[7],b[7])]])
                if tag=='전체' and mode in ['일반 합계','비상금']:
                    print(test,seat,mode,rate,*[round(x,1) for x in [a[1],b[1],a[1]-b[1],wall(a,rate,True),wall(b,rate,False)]])
template=Path('Arena/clock.html').read_text()
(root/'clock.html').write_text(template.replace('/*TABLES*/',json.dumps(experiments,ensure_ascii=False)))
