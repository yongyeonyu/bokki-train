import json,base64,math
from pathlib import Path
data=json.loads(Path('../Sources/Assets.xcassets/Facilities.dataset/list.json').read_text())
points=json.loads(Path('../Sources/JungGu.json').read_text())['nodes']
for r in data:
 n=min(range(7),key=lambda i:math.dist(points[i],[250+r['x']/2,350+r['y']/2]))
 r['site']=['중부경찰서','대구역','교동','동성로','동인동','옥분이네','반월당'][n]
html="""<!DOCTYPE html><html lang=ko><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1,viewport-fit=cover"><title>가가 가가? · 중구 시설 지도</title>
<style>
*{box-sizing:border-box}body{margin:0;color:#fff8e8;background:#102937;font:16px -apple-system,sans-serif;display:flex;align-items:center;min-height:100dvh;padding:env(safe-area-inset-top) max(10px,env(safe-area-inset-right)) env(safe-area-inset-bottom) max(10px,env(safe-area-inset-left));gap:14px}
main{position:relative;width:min(139dvh,73%);margin:auto}img{display:block;width:100%;border-radius:16px}aside{flex:1;text-align:center;min-width:190px}button{font:inherit;font-weight:bold;border:0;border-radius:12px;padding:12px;background:#254758;color:inherit;touch-action:manipulation}
main button{position:absolute;width:9%;height:14%;min-width:40px;min-height:40px;transform:translate(-50%,-50%);background:transparent;padding:0}
main button.on{outline:4px solid #ffab29;box-shadow:0 0 0 7px #fff9}
aside .on,#use{background:#ffbf58;color:#102937}h2{margin:12px 0 5px}p{font-size:14px;line-height:1.4;margin:10px 0}small{color:#8cddd0}#use{width:95%}#result{color:#ffde93}
@media(orientation:portrait){body{flex-direction:column;justify-content:center}main{width:100%;margin:0}aside{flex:0;width:100%}}@media(max-height:450px){body{font-size:14px}p{font-size:12px;margin:6px}button{padding:9px}}
</style><main id="town"><img alt="대구 중구 지도" src="data:image/jpeg;base64,IMAGE"></main>
<aside><small>대구 중구 · 시설 체험판</small><p><button id="cop" class="on">경찰</button> <button id="run">도둑</button></p><h2 id="title">시설 13곳</h2><p id="nameBox">지도의 건물을 터치하세요</p><small id="site"></small><p id="effect"></p><button id="use" hidden></button><p id="result" aria-live="polite"></p></aside>
<script>
const rows=DATA,$=id=>document.getElementById(id)
let police=true,selected=-1
function show(i){
selected=i
$('cop').classList.toggle('on',police);$('run').classList.toggle('on',!police)
if(i<0)return
const r=rows[i]
document.querySelectorAll('main button').forEach((b,j)=>b.classList.toggle('on',i===j))
$('title').textContent=r.kind;$('nameBox').textContent=r.name;$('site').textContent='이용 거점 · '+r.site
$('effect').textContent=police?({경찰서:'목격지 확인',백화점:'20분간 제보 강화',은행:'18분간 승차 차단',지하철역:'18분간 승차 차단'}[r.kind]||'새 흔적 확인 시 수사비 보상'):['은행','PC방'].includes(r.kind)?'최근 흔적 한 건 삭제':['편의점','카페','식당','병원','주유소','지하철역'].includes(r.kind)?'10분간 이동 속도 1.7배':'14분간 변장 · 잔상 삭제'
$('use').hidden=false;$('use').textContent=(police?r.cop:r.runner)+' 체험';$('result').textContent='앱에서는 거점 도착 후 이용합니다'
}
function tap(b,fn){b.addEventListener('click',e=>{if(e.pointerType!=='mouse')fn()})}
rows.forEach((r,i)=>{let b=document.createElement('button');b.style.left=(r.x+r.dx)/48+'%';b.style.top=(r.y+r.dy-105)/33.2+'%';b.setAttribute('aria-label',r.kind);tap(b,()=>show(i));$('town').append(b)})
tap($('cop'),()=>{police=true;show(selected)});tap($('run'),()=>{police=false;show(selected)})
tap($('use'),()=>{$('result').textContent='연습 · '+rows[selected].site+'에서 '+(police?rows[selected].cop:rows[selected].runner)+' 선택 완료'})
</script></html>"""
Path('facilities.html').write_text(html.replace('DATA',json.dumps(data,ensure_ascii=False)).replace('IMAGE',base64.b64encode(Path('facilities.jpg').read_bytes()).decode()))
