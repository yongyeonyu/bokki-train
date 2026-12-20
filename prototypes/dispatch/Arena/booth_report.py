import csv
from pathlib import Path
from collections import defaultdict
from statistics import mean
from html import escape
root=Path('Results')
groups=defaultdict(list)
names={'keep':'끝까지 보유','drop':'즉시 폐기','pickup':'상황별 폐기'}
from booth_layouts import layouts,pairs
locations={}
sites={(len(ids),label):ids for label,ids in layouts}
for f in (root/'booths').glob('*.csv'):
    size,layout,policy=f.stem.split('-')
    with f.open() as stream:
        rows=list(csv.DictReader(stream))
    assert len(rows)==4752 and all(x['winner'] in ('thief','police') for x in rows)
    assert len({tuple(r[k] for k in ('id','count','startMinute','automatedSeat','seed')) for r in rows})==4752
    for r in rows:
        locations[int(r['id'])]=r['origin']
        for group in ('전체','출발지에 전화 있음' if int(r['id']) in sites[int(size),layout] else '출발지에 전화 없음','형사 '+r['count']+'명','낮' if r['startMinute']=='700' else '심야',r['origin']):
            groups[int(size),group,policy].append(r)
        groups[int(size),layout,policy].append(r)
def stats(size,group,policy):
    data=groups[size,group,policy]
    n=len(data)
    rate=100*sum(x['winner']=='thief' for x in data)/n
    def avg(k):return round(mean(float(x[k]) for x in data),2)
    return [n,round(rate,2),round(100-rate,2),avg('seconds1x'),avg('alleys'),avg('privateCalls'),round(100*(1-sum(int(x['keptPhone']) for x in data)/n),2)]
assert sum(len(groups[n,'전체','keep']) for n in (6,8,10))==52272
headers=['공중전화 수','조건','전략','판수','도둑 승률(%)','경찰 승률(%)','평균 1배속 초','평균 골목 진입','평균 공중전화 사용','폐기율(%)']
with (root/'booth-balance.csv').open('w',encoding='utf-8-sig') as fp:
    w=csv.writer(fp)
    w.writerow(headers)
    for group in ['전체','형사 2명','형사 3명','형사 4명','낮','심야','출발지에 전화 있음','출발지에 전화 없음',*map(locations.get,sorted(locations)),*'ABCDE','base']:
        for n in (6,8,10):
            for p in names:
                if groups[n,group,p]:w.writerow([n,group,names[p],*stats(n,group,p)])
def table(head,body):
    def row(values,tag):
        return '<tr>'+''.join(f'<{tag}>{escape(str(v))}</{tag}>' for v in values)+'</tr>'
    return '<div><table><thead>'+row(head,'th')+'</thead><tbody>'+''.join(row(r,'td') for r in body)+'</tbody></table></div>'
def pct(x):return f'{x:.2f}%'
def spread(n):
    return round(stats(n,'전체','drop')[1]-stats(n,'전체','pickup')[1],2)
summary=[]
for n in (6,8,10):
    rates=[stats(n,'전체',p)[1] for p in names]
    summary.append([str(n)+'곳',*map(pct,rates),f'{spread(n):+.2f}%p',str(round(stats(n,'전체','pickup')[3],1))+'초'])
html='''<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>대구 추격전 · 공중전화 실험</title>
<style>body{font:16px/1.65 -apple-system,sans-serif;color:#152642;background:#f5f7fa;max-width:900px;margin:auto;padding:24px}h1,h2{letter-spacing:-.05em;line-height:1.25}h2{margin-top:38px;font-size:21px}div{overflow:auto}table{width:100%;background:white;border-collapse:collapse;font-variant-numeric:tabular-nums;white-space:nowrap}td,th{padding:10px 13px;border-bottom:1px solid #dfe6ee;text-align:right}td:first-child,th:first-child{text-align:left}th{background:#183457;color:white;font-size:14px}strong{color:#036d62}p{max-width:760px}small{color:#485f7d}</style>
<small>대구 추격전　/　고난도 AI 대결　/　156,816판</small><h1>공중전화 수에 따른 도둑 승률</h1>'''
html+='<p><strong>첫 플레이 테스트에는 8곳 E 배치를 추천합니다.</strong> 기존 10곳 중 동대구역과 수성구청을 뺀 배치입니다. 상황별 폐기 전략의 도둑 승률이 50%에 가장 가까웠습니다. 같은 실험 결과를 보고 고른 후보이므로 실제 플레이에서 확인이 필요합니다.</p>'
html+=table(['공중전화','끝까지 보유','즉시 폐기','상황별 폐기','즉시 − 상황별','상황별 평균 시간'],summary)
html+='<p>상황별 AI는 공중전화에 도착하거나 추가 지원을 사용하면 휴대폰을 버립니다. 시작 후 8분 이상 지나 픽업 예약이 있고 경찰과 같은 지점에 있어도 버립니다. 평균 시간은 1배속 환산값이며 플레이어의 고민 시간은 제외했습니다.</p>'
html+='<h2>형사 수와 시간대별 도둑 승률</h2>'+table(['조건','전략','6곳','8곳','10곳'],[[g,names[p],*[pct(stats(n,g,p)[1]) for n in (6,8,10)]] for g in ['형사 2명','형사 3명','형사 4명','낮','심야','출발지에 전화 있음','출발지에 전화 없음'] for p in names])

def pair(i):return ' · '.join(locations[k] for k in pairs[i%5])
html+='<h2>배치별 결과</h2><p>기존 10곳에서 두 곳씩 순서대로 뺐습니다. 각 지점이 8곳 실험에서 한 번, 6곳 실험에서 두 번 빠지도록 했습니다.</p>'
html+=table(['배치','10곳 중 제외한 지점','6곳에서 추가 제외','보유','즉시','상황별'],[[f'{l} · {n}곳',pair(i),pair(i+1) if n==6 else '—',*[pct(stats(n,l,p)[1]) for p in names]] for i,l in enumerate('ABCDE') for n in (8,6)])
html+='<h2>실험 조건</h2><p>은행 강도, 범행지 22곳, 형사 2~4명, 낮과 심야, 두 역할, 차량 조건 18가지로 전략과 배치마다 4,752판을 진행했습니다. 6곳과 8곳은 각 5개 배치의 평균이고 10곳은 기존 배치 하나입니다. 같은 조건을 반복한 시뮬레이션으로 실제 이용자 승률과 다를 수 있습니다.</p></html>'
(root/'booth-balance.html').write_text(html)
