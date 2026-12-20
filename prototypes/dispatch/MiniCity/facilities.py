"""macOS + Pillow. Run from MiniCity. Coordinates in 2px/m JungGu projection."""
import json,io,base64
from pathlib import Path
import shops as s
from shops import rect,oval,block,glass,poly,label,line,shrub,navy,cream
from PIL import Image,ImageDraw
def icon(i):
 if i<5:return s.shop(i)
 a=Image.new('RGBA',(720,660));s.g=ImageDraw.Draw(a)
 oval(12,178,233,214,(50,38,30,75))
 if i==5:
  block(27,88,193,193,'#f8f4e4','#bedcea','#6e93b0')
  for x in (36,65,142,170):glass(x,105,18,66)
  block(80,54,139,196,'#2764a1','#91c2ef','#103d76')
  glass(92,151,35,45)
  poly('#ffce4d',110,68,134,78,126,107,110,118,94,107,86,78)
  label(110,91,'★',23,navy);label(110,134,'경찰',20,'white')
  for x,c in [(81,'#fb5244'),(111,'#4abfff')]:rect(x,41,x+28,55,c,5)
 elif i==6:
  block(50,40,167,195,'#f4b6c6','#ffe9bb','#9e5778')
  for y in (54,88,123):
   for x in (62,97,132):glass(x,y,24,23)
  glass(81,160,51,35);rect(63,148,150,164,'#aa4269',5)
  rect(155,30,197,163,'#582e66',8)
  for j,t in enumerate('MOTEL'):label(176,46+25*j,t,23,'#fff296')
  shrub(53,194)
 elif i==7:
  block(163,46,184,166,'#bf5340',cream,'#753529')
  for y in (55,81):rect(163,y,184,y+9,cream)
  for x in (72,107,142):line('#fffbef',7,x,65,x-7,50,x+3,32,x,19)
  oval(26,66,192,201,'#de7546');rect(25,131,193,193,'#ffc267')
  rect(62,96,157,134,'#83382e',8);label(109,115,'찜질방',22,cream)
  for x in (47,94,141):glass(x,149,30,44)
 elif i==8:
  block(26,75,194,193,'#402f71','#af9cfa','#2a1f52')
  rect(48,36,172,124,'#6cf8ff',10);rect(54,42,166,118,'#24224e',7)
  label(110,80,'PC',54,'#a5ff77')
  for x in (36,87,145):glass(x,142,39,51)
  rect(19,124,201,137,'#ff69c7')
 elif i==9:
  for x in (43,151):
   rect(x,85,x+11,188,'#716e74')
   rect(x+4,115,x+46,193,'#ef5935',6);glass(x+10,124,30,21)
   line(navy,5,x+46,176,x+59,179,x+59,133,x+49,140)
  block(8,61,201,94,'#ff603b','#fff8c6','#ba3518',27)
  rect(8,87,201,95,'#ffce30');label(105,74,'OIL',24,'white')
 elif i==10:
  block(23,120,179,196,'#154d67','#97c5cf','#286b87',36)
  for j in range(7):rect(45-j*3,138+j*9,153+j*3,144+j*9,'#c0d9de')
  rect(83,60,98,129,navy);oval(56,23,126,93,'#248759');label(91,58,'M',42,'white')
  rect(13,100,197,132,'#007759',6);label(105,116,'반월당역',21,'white')
 elif i==11:
  block(24,100,190,193,'#874d32',cream,'#633425')
  for x in range(27,190,27):
   rect(x,139,x+22,190,'#ffe095')
   for j in range(3):oval(x+2,150+j*12,x+18,163+j*12,['#fa6543','#8bc347','#ffab10'][j])
  for j in range(10):
   x=8+j*20;c=cream if j%2 else '#ec4f3e'
   poly(c,x,126,36+j*14,77,50+j*14,77,x+20,126);rect(x,120,x+20,138,c,7)
  rect(44,50,168,89,'#185951',9);label(106,70,'번개시장',23,cream)
 else:
  block(16,55,189,192,'#fff2d1','#ffe294','#ba8057',29)
  for y in (65,91,117,143):rect(21,y,188,y+14,'#4995aa')
  block(77,39,136,194,'#95345c','#ffcb89','#6e2349')
  label(106,90, '★',40,cream);glass(88,146,37,48)
  rect(23,120,193,146,'#962649');label(108,133,'백화점',20,cream)
 return a
# kind, name, x,y, original record, offset from anchor, investigator action, runner action
rows=[]
def add(kind,name,x,y,ref,dx,dy,cop,runner):
 rows.append(dict(kind=kind,name=name,x=x,y=y,ref=ref,dx=dx,dy=dy,cop=cop,runner=runner))
for i,key in enumerate(s.keys):
 r=s.rows[key];add(s.names[i], ' '.join(r[3:-4]),int(r[1]),int(r[2]),r[-4]+'/'+r[-3],*[(120,-60),(0,0),(0,0),(-178,-90),(0,0)][i],['점원 탐문','손님 탐문','주변 수색','출입 통제','접수대 탐문'][i],['간식 보급','커피 보충','식사 보충','흔적 정리','체력 보강'][i])
add('경찰서','대구중부경찰서 형사팀 · 국채보상로 573',1926,1318,'chapter/0',-50,-75,'수배 전단','외곽에서 변장')
add('모텔','2X 모텔',3675,899,'node/6254657179',-150,30,'숙박객 탐문','객실 은신')
add('찜질방','그린빌사우나',1693,2960,'https://ltw.purpleo.kr/article/2540',-145,0,'이용객 탐문','찜질복 변장')
add('PC방','OXPC',2042,1913,'node/13824167801',181,42,'이용 기록 수색','흔적 정리')
add('주유소','동인현대셀프주유소',4119,911,'node/368907681',95,0,'주유소 수색','연료 보급')
add('지하철역','반월당역',1984,2542,'node/355174001',155,-24,'승차 차단','환승 가속')
add('전통시장','번개시장',2717,378,'node/2357093440',100,120,'상인 탐문','인파 속 변장')
add('백화점','더현대 대구',1428,2260,'way/221820720',90,164,'전광판 수배','새 옷 구매')
# Symbol positions leave the active roads, intersection names and report labels clear.
# Each callout retains its original geographic pin.
for row,(u,v) in zip(rows,[(2460,1350),(3220,1755),(940,1810),(1350,1790),(3770,2730),
                           (1610,980),(3540,1070),(1350,3030),(2520,1770),(4220,1010),
                           (2520,2820),(3260,365),(1350,2240)]):
 row.update(dx=u-row['x'],dy=v-row['y'])
def build(im):
 global asset
 data=Path('../Sources/Assets.xcassets')
 def save(n,a):
  p=data/(n+'.imageset');p.mkdir(exist_ok=True)
  f=n+'.png';a.save(p/f)
  (p/'Contents.json').write_text(json.dumps(dict(images=[dict(filename=f,idiom='universal',scale='1x')],info=dict(author='xcode',version=1))))
 pad=(im.width-4800)//2
 g=ImageDraw.Draw(im,'RGBA');g.rectangle((0,0,*im.size),(255,244,217,45))
 for i,r in enumerate(rows):
  x,y=pad+r['x'],r['y'];u=x+r['dx'];v=y+r['dy']
  g.line((x,y,u,v-65),(32,62,86,110),6);g.ellipse((x-17,y-17,x+17,y+17),cream,navy,7)
 for i,r in enumerate(rows):
  x=pad+r['x']+r['dx'];y=r['y']+r['dy']
  width=round(352*im.width/4800)
  a=icon(i).resize((width,323),Image.Resampling.LANCZOS)
  im.paste(a,(x-width//2,y-310),a)
  s.g=g;rect(x/3-48,y/3-4,x/3+48,y/3+23,navy,12);label(x/3,y/3+9,r['kind'],18,'white')
 if pad:
  save('FacilityMap',im)
  preview=im.copy()
  from district import credit
  credit(preview)
  preview.save('wide.jpg',quality=94)
  return
 im=im.resize((2400,1660),Image.Resampling.LANCZOS)
 g=ImageDraw.Draw(im);g.text((28,1610),'© OpenStreetMap contributors   ·   ODbL 1.0    /    Kenney   ·   CC0',font=s.font(8),fill=navy,stroke_width=3,stroke_fill=cream)
 im.save('facilities.jpg',quality=93);im.thumbnail((900,700));im.save('/tmp/check13.jpg')
 p=data/'Facilities.dataset';p.mkdir(exist_ok=True)
 (p/'list.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
 (p/'Contents.json').write_text('{"data":[{"filename":"list.json","idiom":"universal"}],"info":{"author":"xcode","version":1}}')
if __name__=='__main__':
 import os
 os.environ["JG_WIDE"]="1"
 import district
 build(district.im)
