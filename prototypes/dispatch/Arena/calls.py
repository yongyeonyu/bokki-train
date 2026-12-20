"""Pair trials by settings and vehicle seed, including trials with no call."""
import csv
from pathlib import Path
from statistics import mean
root = Path(__file__).resolve().parent.parent / 'Results'
def load(name):
    with (root/name).open() as f:
        rows = list(csv.DictReader(f))
    by_key = {tuple(r[k] for k in ('id','startMinute','count','automatedSeat','seed')):r for r in rows}
    assert len(by_key)==len(rows)==4752
    assert all(r['winner'] in ('thief','police') for r in rows)
    return by_key
a,b=load('incoming.csv'),load('pickup.csv')
assert a.keys()==b.keys()
with (root/'pickup-compare.csv').open('w',encoding='utf-8-sig') as f:
    w=csv.writer(f)
    w.writerow(['조건','판수','수신만 도둑 승','발신 허용 도둑 승','수신만 도둑 승률(%)','발신 허용 도둑 승률(%)','변화(%p)','경찰→도둑 승','도둑→경찰 승','미사용','배차','골목','치료','수신만 평균 초','발신 허용 평균 초'])
    def row(name,keys):
        n=len(keys)
        x=sum(a[k]['winner']=='thief' for k in keys)
        y=sum(b[k]['winner']=='thief' for k in keys)
        flip=lambda who:sum(a[k]['winner']!=b[k]['winner'] and b[k]['winner']==who for k in keys)
        line=[name,n,x,y,round(x*100/n,2),round(y*100/n,2),round((y-x)*100/n,2),flip('thief'),flip('police')]
        line.extend(sum(b[k]['call']==str(i) for k in keys) for i in range(-1,3))
        line.extend(round(mean(float(d[k]['seconds1x']) for k in keys),1) for d in (a,b))
        w.writerow(line)
    row('전체',list(b))
    for col in ['count','startMinute','origin']:
        for v in sorted({r[col] for r in b.values()}):
            name={'700':'낮 11시 40분','1420':'심야 23시 40분'}.get(v,v)
            row('형사 '+v+'명' if col=='count' else name,[k for k in b if b[k][col]==v])

strategies=[('끝까지 보유',load('keep.csv')),('즉시 폐기',load('drop.csv')),('상황별 폐기',b)]
with (root/'phone.csv').open('w',encoding='utf-8-sig') as f:
    w=csv.writer(f)
    w.writerow(['조건','전략','판수','도둑 승','도둑 승률(%)','경찰 승률(%)','평균 초(1배속)','폐기한 판','공중전화 횟수'])
    def compare(name,keys):
        for title,d in strategies:
            assert d.keys()==b.keys()
            n=len(keys)
            wins=sum(d[k]['winner']=='thief' for k in keys)
            w.writerow([name,title,n,wins,round(wins*100/n,2),round((n-wins)*100/n,2),
                        round(mean(float(d[k]['seconds1x']) for k in keys),1),
                        sum(d[k]['keptPhone']=='0' for k in keys),sum(int(d[k]['privateCalls']) for k in keys)])
    compare('전체',list(b))
    for col in ['count','startMinute','origin']:
        for v in sorted({r[col] for r in b.values()}):
            name={'700':'낮 11시 40분','1420':'심야 23시 40분'}.get(v,v)
            compare('형사 '+v+'명' if col=='count' else name,[k for k in b if b[k][col]==v])
