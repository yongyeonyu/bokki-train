import csv
from statistics import mean
from pathlib import Path
root=Path('Results')
with (root/'funds.csv').open('w',encoding='utf-8-sig') as out:
    w=csv.writer(out)
    w.writerow(['역할','조건','작전','판수','승률(%)','평균 1배속 초'])
    keys=None
    for mode,title in [('mobility','기동'),('alley','골목'),('funded','비상금')]:
        with (root/f'funds-{mode}.csv').open() as stream:rows=list(csv.DictReader(stream))
        trials={tuple(r[k] for k in ('id','startMinute','count','automatedSeat','seed')) for r in rows}
        assert len(trials)==len(rows)==4752 and all(r['winner'] in ('police','thief') for r in rows)
        if keys is not None:assert keys==trials
        keys=trials
        for seat,name in [('police','경찰'),('thief','도둑')]:
            for col in ('','count','startMinute','origin'):
                for v in sorted({r[col] for r in rows}) if col else ['전체']:
                    subset=[r for r in rows if r['automatedSeat']==seat and (not col or r[col]==v)]
                    label='형사 '+v+'명' if col=='count' else {'700':'낮','1420':'심야'}.get(v,v)
                    w.writerow([name,label,title,len(subset),round(100*mean(r['winner']==seat for r in subset),2),round(mean(float(r['seconds1x']) for r in subset),1)])

def summary(name):
    with (root/name).open(encoding='utf-8-sig') as f:
        return {(r['역할'],r['작전']):float(r['승률(%)']) for r in csv.DictReader(f) if r['조건']=='전체'}
before=summary('before-rivals.csv')
after=summary('funds.csv')
with (root/'rivals.csv').open('w',encoding='utf-8-sig') as fp:
    w=csv.writer(fp)
    w.writerow(['역할','작전','판수','기존 승률(%)','변경 승률(%)','변화(%p)','심리전 횟수','심리전 승리','정보원 사용 판수','가방 획득 판수','상대 가방 획득 판수','평균 골목 진입'])
    for mode,title in [('mobility','기동'),('alley','골목'),('funded','비상금')]:
        with (root/f'funds-{mode}.csv').open() as f:rows=list(csv.DictReader(f))
        for seat,name,prize in [('police','경찰','1'),('thief','도둑','2')]:
            subset=[r for r in rows if r['automatedSeat']==seat]
            x=before[name,title];y=after[name,title]
            assert all(0<=int(r['duelWins'])<=int(r['duels'])<=3 for r in subset)
            w.writerow([name,title,len(subset),x,y,round(y-x,2),
                        *[sum(int(r[k]) for r in subset) for k in ['duels','duelWins','scout']],
                        sum(r['bag']==prize for r in subset),sum(r['bag'] not in ('0',prize) for r in subset),
                        round(mean(int(r['alleys']) for r in subset),2)])
