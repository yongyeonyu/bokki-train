import csv,json,statistics as stats,collections,pathlib
out=pathlib.Path(__file__).resolve().parent.parent/'Results'
groups=collections.defaultdict(list)
for mode in ['baseline','expert']:
    rows=list(csv.DictReader((out/(mode+'.csv')).open()))
    assert len(rows)==4752
    keys=set()
    for r in rows:
        k=(r['origin'],int(r['count']),int(r['startMinute']),r['automatedSeat'],int(r['seed']))
        assert k not in keys
        keys.add(k)
        groups[(mode,*k[:3])].append(r)
    if mode=='baseline':original=keys
    else:assert keys==original
data=[]
with (out/'compare.csv').open('w',encoding='utf-8-sig') as f:
    w=csv.writer(f);w.writerow('모드 범행지 형사수 시작시각 판수 경찰승 도둑승 미종료 경찰승률 도둑승률 평균초 중앙초 평균게임분 평균골목횟수 평균후보평가'.split())
    for (mode,loc,n,t),rs in sorted(groups.items()):
        assert len(rs)==36
        p=sum(r['winner']=='police' for r in rs)
        b=sum(r['winner']=='thief' for r in rs)
        durations=[float(r['seconds1x']) for r in rs if r['winner']!='timeout']
        mean=lambda key:round(stats.mean(float(r[key]) for r in rs),2)
        w.writerow(['기본' if mode=='baseline' else '고난도',loc,n,'11:40' if t==700 else '23:40',36,p,b,36-p-b,round(p/36*100,1),round(b/36*100,1),round(stats.mean(durations),1),round(stats.median(durations),1),mean('gameMinutes'),mean('alleys'),mean('evaluations')])
        data.append([mode,loc,n,t,p,b,durations,mean('evaluations')])
html='''<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>대구 추격전 · AI 대결</title>
<style>
body{font:16px/1.55 -apple-system,sans-serif;margin:0 auto;max-width:1060px;padding:30px 4%;color:#152a3e;background:#f8fafc}h1{font-size:30px;margin:0}h2{font-size:19px;margin:24px 0 10px}p,small{color:#516274}select{font:inherit;padding:7px 10px;border-radius:7px;color:inherit;background:white;border:1px solid #b8c6d2}section{display:flex;gap:10px;flex-wrap:wrap}article{flex:1;min-width:235px;background:white;border:1px solid #dee5ec;border-radius:12px;padding:18px}b{font-size:23px;display:block;color:#095da7}i{display:block;height:6px;background:#459ed4;border-radius:3px}table{width:100%;border-collapse:collapse;font-variant-numeric:tabular-nums;white-space:nowrap}td,th{padding:9px 7px;text-align:right;border-bottom:1px solid #e1e7ee}th:first-child,td:first-child{text-align:left}th{font-weight:600;background:#e8eff5}td:nth-child(4){font-weight:700;color:#095da7}main{overflow:auto}a{color:#095da7}summary{cursor:pointer}details{margin-top:20px}strong{color:#934713}
</style><h1>대구 추격전 · AI 대결</h1>
<p>은행 강도 한 사건을 22곳에서 시험했습니다. 모드별 4,752판, 총 9,504판입니다.</p>
<section><select id="staff" aria-label="형사 수"><option value="0">형사 전체</option><option value="2">2명</option><option value="3">3명</option><option value="4">4명</option></select>
<select id="period" aria-label="시작 시각"><option value="0">낮과 심야</option><option value="700">낮 11시 40분</option><option value="1420">심야 23시 40분</option></select>
<select id="order" aria-label="정렬"><option>고난도 경찰 승률순</option><option>고난도 평균 시간순</option><option>지명순</option></select></section>
<h2>선택한 조건의 결과</h2><section id="stats"></section>
<h2>범행지별 승률과 한 판 시간</h2><main><table><thead><tr><th>범행지</th><th>기본 경찰</th><th>기본 평균</th><th>고난도 경찰</th><th>고난도 도둑</th><th>고난도 평균</th><th>고난도 중앙값</th></tr></thead><tbody id="grid"></tbody></table></main>
<p>시간은 ×1 속도의 예상 분·초입니다. 수면 가속과 골목 확대를 반영했으며 선택지를 읽거나 터치해 멈춘 시간은 제외했습니다.</p>
<details open><summary>실험 조건과 해석</summary><p>형사 2~4명과 2교대, 낮과 심야의 시작 시각, 각 장소를 조합했습니다. 조건마다 차량 출발점 9개 × 진행 방향 2개 × 플레이어 자리를 맡은 AI의 역할 2개로 36판입니다. 역할 전용 선택지가 달라 두 방향을 같은 비중으로 합쳤습니다. 낮이나 심야에 시작해도 게임 안의 시간은 계속 흐릅니다.</p>
<p>기본판은 기존 게임의 AI를 두고 플레이어 자리도 자동으로 조작했습니다. 고난도는 양쪽의 판단 방식과 장비, 도시 사건이 함께 바뀝니다. 후보 평가 수는 형사 배치 조합과 도주 경로·승차 시간대를 점수로 비교한 횟수입니다. 모든 연산량을 의미하지 않습니다. 한정된 조건을 맞춰 반복한 결과이므로 사람의 실제 승률이나 한 요소만의 효과로 해석하기 어렵습니다.</p></details>
<p><a href="compare.csv">세부 비교표</a> · <a href="baseline.csv">기본 원자료</a> · <a href="expert.csv">고난도 원자료</a></p>
<script>
const data=DATASET, $=id=>document.getElementById(id), percent=x=>x.toFixed(1)+'%',clock=x=>Math.floor(Math.round(x)/60)+'분 '+String(Math.round(x)%60).padStart(2,'0')+'초';
function calc(rows){
let d=rows.flatMap(r=>r[6]).sort((a,b)=>a-b),m=d.length/2,n=rows.length*36,sum=i=>rows.reduce((a,r)=>a+r[i],0);
return {n,p:100*sum(4)/n,t:100*sum(5)/n,avg:d.reduce((a,b)=>a+b,0)/d.length,med:(d[Math.floor(m)]+d[Math.ceil(m)-1])/2,e:Math.round(sum(7)/rows.length),miss:n-d.length}}
function show(){
let s=+$('staff').value,h=+$('period').value,rs=data.filter(r=>(!s||r[2]==s)&&(!h||r[3]==h)),modes=['baseline','expert'];
$('stats').innerHTML=modes.map((m,i)=>{let a=calc(rs.filter(r=>r[0]==m));return '<article>'+(i?'고난도':'기본')+' · '+a.n+'판<b>경찰 '+percent(a.p)+' · 도둑 '+percent(a.t)+'</b>평균 '+clock(a.avg)+' · 중앙값 '+clock(a.med)+(i?'<br>판당 후보 평가 '+a.e.toLocaleString()+'회':'')+(a.miss?'<br>미종료 '+a.miss+'판':'')+'</article>'}).join('');
let all=[...new Set(rs.map(r=>r[1]))].map(loc=>[loc,...modes.map(m=>calc(rs.filter(r=>r[0]==m&&r[1]==loc)))]);
all.sort((a,b)=>[$('order').selectedIndex==0?b[2].p-a[2].p:$('order').selectedIndex==1?b[2].avg-a[2].avg:a[0].localeCompare(b[0],'ko')][0]);
$('grid').innerHTML=all.map(([loc,b,e])=>'<tr><td>'+loc+'</td><td>'+percent(b.p)+'</td><td>'+clock(b.avg)+'</td><td>'+percent(e.p)+'<i style="width:'+e.p+'%"></i></td><td>'+percent(e.t)+'</td><td>'+clock(e.avg)+'</td><td>'+clock(e.med)+'</td></tr>').join('')}
document.querySelectorAll('select').forEach(s=>s.onchange=show);show()
</script></html>'''
(out/'report.html').write_text(html.replace('DATASET',json.dumps(data,ensure_ascii=False)))
