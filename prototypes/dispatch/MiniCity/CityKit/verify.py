from pathlib import Path
from PIL import Image
import json
r=Path(__file__).resolve().parent
get=lambda p:json.loads((r/p).read_text())
a=get('assets.json')['assets']
assert len(a)==50 and len(set(tuple(v['rect']) for v in a.values()))==50
for name in ['river','junggu','pilot']:
 d=get(name+'/layout.json');w,h=d['size'];img=Image.open(r/name/'map.jpg')
 assert img.size==(w,h);img.verify()
 assert all(k in a and 0<=x<w and 0<=y<h and s>0 for k,x,y,s in d['objects'])
 assert len(d['facilities'])==len(get(name+'.json')['facilities'])
 seen=[]
 for f in d['facilities']:
  x,y,X,Y=f['hit']
  assert 0<=x<X<w and 0<=y<Y<h
  for u,v,U,V in seen:assert x>=U or u>=X or y>=V or v>=Y
  seen.append(f['hit'])
 print(name,len(d['objects']),len(seen),'OK')
p=get('pilot.json')
assert all(len(p[key])==1 for key in ['main','local','water','parks','blocks','rail'])
assert [f['kind'] for f in p['facilities']]==['카페','경찰서']
assert abs(p['main'][0][1][0]-539.76)<1 and abs(p['local'][0][0][1]-444.78)<1
for f in get('pilot/layout.json')['facilities']:
 assert [round((v+100)*2.4) for v in f['at']]==f['pin']
print('GeoJSON projection + layer classification + touch anchors OK')
