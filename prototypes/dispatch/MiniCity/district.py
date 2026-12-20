# Run from MiniCity, macOS + Pillow
from PIL import Image,ImageDraw,ImageFont,ImageEnhance
import json,random,io,zipfile,math,functools
D=json.load(open('../Sources/JungGu.json'))
R=random.Random(77)
B,C=[zipfile.ZipFile(p+'.zip') for p in ('b','city')]
@functools.lru_cache(None)
def asset(k,w):
 z,n=(B,'PNG/buildingTiles_%03d.png'%k) if k<200 else (C,'Details/cityDetails_010.png' if k==300 else 'PNG/cityTiles_%03d.png'%(k-200))
 a=Image.open(io.BytesIO(z.read(n))).convert('RGBA')
 if k<200 and a.width>=130:
  alpha=a.getchannel('A')
  g=ImageDraw.Draw(alpha)
  h=a.height
  g.polygon([(0,h-55),(66,h-22),(132,h-55),(132,h),(0,h)],0)
  a.putalpha(alpha)
 a=ImageEnhance.Color(a).enhance(1.65)
 return a.resize((w,round(w*a.height/a.width)),Image.Resampling.LANCZOS)
import os
pad=400 if os.getenv('JG_WIDE')=='1' else 0
W,H=4800+2*pad,3320
def xy(p):return ((p[0]-250)*2+pad,(p[1]-350)*2)
def path(a):return list(map(xy,a))
im=Image.new('RGB',(W,H),'#f4e2bf')
d=ImageDraw.Draw(im)
mask=Image.new('L',im.size);m=ImageDraw.Draw(mask)
for p in D['parks']:
 d.polygon(path(p),'#a8d875');m.polygon(path(p),1)
for p in D['blocks']:
 d.polygon(path(p),R.choice(['#e2bea1','#dad1ba','#edc9a6','#b9cfd1']),outline='#fff3d8')
for k,width,col in [('local',10,'#cbc4b5'),('main',34,'#8996a2'),('rail',10,'#68697a')]:
 for w,c in [(width+6,'#fff7da'),(width,col)]:
  for p in D[k]:
   d.line(path(p),c,w,joint='curve');m.line(path(p),2 if k=='local' else 3,width+5)
 if k!='local':
  for p in D[k]:d.line(path(p),'#ffe397' if k=='main' else '#d8bbb0',3)
if pad:
 # Decorative crossings and tree lines, aligned to the OSM streets.
 for road in D['main']:
  pts=path(road)
  for (x,y),(u,v) in zip(pts,pts[1:]):
   length=math.hypot(u-x,v-y)
   if length<60:continue
   a,b=(u-x)/length,(v-y)/length
   def at(t,r):return x+t*a-r*b,y+t*b+r*a
   if length>120:
    for t in range(22,52,6):d.line([at(t,-14),at(t,14)],'#fff8df',4)
   for t in range(68,int(length),82):
    for r in (-32,32):
     i,j=map(round,at(t,r))
     if 0<i<W and 0<j<H and not mask.getpixel((i,j)):
      d.ellipse((i-10,j-8,i+14,j+13),'#998e75')
      d.ellipse((i-11,j-13,i+11,j+9),'#49966a')
      d.ellipse((i-9,j-12,i+6,j+2),'#b3d95b')
      m.ellipse((i-14,j-14,i+14,j+14),3)
for s in D['segments']:m.line(path(s['points']),3,26)
occ=Image.new('L',im.size);pen=ImageDraw.Draw(occ)
things=[]
def place(x,y,w):
 if not(0<x<W and 0<y<H) or mask.getpixel((x,y)) or occ.getpixel((x,y)):return
 if any(mask.getpixel((x+i,y+j))==3 for i,j in [(0,-w//2),(w//3,0),(-w//3,0)] if 0<x+i<W and 0<y+j<H):return
 tower=3450<x-pad<3930 and 650<y<1220
 shop=1750<x-pad<3100 and 1250<y<2220
 market=2250<x-pad<3170 and y<1200
 if tower:w=112
 elif market:w=min(w,78)
 r=w*(.72 if market else .86)
 pen.ellipse((x-r,y-r*.76,x+r,y+r*.76),1)
 typ=R.choice([108,113,99,117,115,34,18,2] if shop else [18,26,34,4,41,99,113] if market else [30,37,14,21,22,29,108,124,115,2,1,3])
 levels=0
 if tower or (w>=100 and not market):
  typ=R.choice([1,2,3,9]);levels=R.randint(3,5) if tower else R.randint(1,3)
 things.append((y,x,w,typ,levels))
for p in sorted(D['blocks'],key=lambda a:-len(a)):
 a=path(p[:-1]);x,y=[round(sum(b)/len(b)) for b in zip(*a)]
 size=max(i for i,j in a)-min(i for i,j in a)
 place(x,y,max(66,min(132,54+size//2)))
count=len(things)
# Illustrative infill in areas with sparse OSM coverage
for _ in range(18000):
 x=R.randrange(W);y=R.randrange(H)
 if y>315 and (y<1280 or x-pad<1220 or x-pad>3760):place(x,y,R.randrange(67,95))
print(count,len(things))
if not pad:json.dump([dict(x=x/2+250,y=y/2+350,width=w,tile=k,extra=l,source='osm-anchor' if i<count else 'illustrative') for i,(y,x,w,k,l) in enumerate(things)],open('places-anchors.json','w'))
for _ in range(24000):
 x=R.randrange(W);y=R.randrange(H)
 if mask.getpixel((x,y))==1 or (not mask.getpixel((x,y)) and R.random()<.05 and not occ.getpixel((x,y))):
  things.append((y,x,R.randint(22,43),300,0))
def paste(k,x,y,w):
 a=asset(k,w)
 if pad:
  w=round(w*W/4800)
  a=a.resize((w,a.height),Image.Resampling.LANCZOS)
 im.paste(a,(x-w//2,y-a.height),a)
from PIL import ImageColor
def tint(c,f):return tuple(min(255,int(t*f)) for t in ImageColor.getrgb(c))
def building(x,y,w,f,style):
 a=w*R.uniform(.46,.73)
 b=w-a
 if style=='row':a,b=w*.82,w*.26
 if style=='tower':a,b=w*.49,w*.38
 if R.random()<.5:a,b=b,a
 h=R.randint(13,19)*f+6
 def p(u,v,z):return (int(x+((b-a)/2+u*a-v*b)*W/4800),int(y-(u*a+v*b)*.48-z))
 def poly(coords,c):d.polygon([p(*q) for q in coords],c)
 wall=R.choice(['#fff0cd','#ffce91','#fff5e6','#f5a18a','#a0d9cf','#ecb897','#f7e5b7'])
 accent=R.choice(['#f45d49','#218f94','#ffac37','#3575a5','#dd5956'])
 if style=='tower':wall=R.choice(['#b7ddeb','#fdf8df','#91c3d2'])
 def face(side,u,v,z,t,c):
  def q(i,j):return (i,0,j) if side else (0,i,j)
  poly([q(u,z),q(v,z),q(v,t),q(u,t)],c)
 for side in [0,1]:
  light=1 if side else .79
  face(side,0,1,0,h,tint(wall,light))
  n=max(2,int((a if side else b)/12))
  for j in range(f):
   z=3+j*h/f
   for i in range(n):
    c=R.choice(['#376780','#416986','#467594','#6294ad'] if style!='tower' else ['#519bb6','#74bbd3','#4790af'])
    face(side,(i+.12)/n,(i+.9)/n,z,z+h/f*.64,tint(c,light))
    face(side,(i+.12)/n,(i+.9)/n,z+h/f*.5,z+h/f*.64,'#a4e0ee')
   if style=='tower' and j%3==2:face(side,0,1,z-3,z,'#fff7df')
  if style in ('row','shop'):
   for i in range(n*2):face(side,i/(2*n),(i+1)/(2*n),10,17,accent if i%2 else '#fff7d9')
  if f>=3 and side==0 and style!='tower':
   face(side,.1,.38,12,h-4,accent)
   for z in range(16,h-8,9):face(side,.16,.32,z,z+4,'white')
 def roof(u,v,r,s,z,c):poly([(u,v,z),(r,v,z),(r,s,z),(u,s,z)],c)
 roof(0,0,1,1,h,'#fff7df')
 if style in ('gable','row'):
  c=R.choice(['#ec7452','#327689','#dd5844','#569e97','#627394','#ffb144'])
  t=h+min(25,b*.45)
  poly([(0,0,h),(0,1,h),(0,.5,t)],wall)
  for v,col in [(1,c),(0,tint(c,.82))]:
   poly([(-.07,v,h),(1.07,v,h),(1.07,.5,t),(-.07,.5,t)],col)
  d.line([p(-.07,.5,t),p(1.07,.5,t)],tint(c,1.24),3)
 else:
  roof(.07,.07,.93,.93,h,R.choice(['#a2b9bc','#9bb9c9','#a5c986','#dbbea8']))
  for u in [.21,.52][:R.randint(1,2)]:
   roof(u,.3,u+.23,.69,h,'#76879a')
   roof(u,.3,u+.23,.69,h+4,'#fff3d8')
  if style=='tower':
   d.line([p(.5,.5,h),p(.5,.5,h+25)],'#527088',3)
   d.ellipse((p(.5,.5,h+25)[0]-3,p(.5,.5,h+25)[1]-3,p(.5,.5,h+25)[0]+3,p(.5,.5,h+25)[1]+3),'#ff5341')
 if pad and style=='shop':
  i,j=p(.5,0,h-3)
  d.rounded_rectangle((i-17,j-10,i+17,j+6),4,accent,'#fff7df',2)
  d.text((i,j-2),['CAFE','24','BUN','TEA'][x%4],fill='white',anchor='mm',font_size=10)
layout=[]
for y,x,w,k,l in sorted(things):
 if k==300:paste(k,x,y,w);continue
 east=3450<x-pad<3930 and 650<y<1220
 market=2250<x-pad<3170 and y<1200
 downtown=1650<x-pad<3100 and 1200<y<2220
 style=R.choice(['tower','tower','shop'] if east else ['row','row','gable','kenney','shop'] if market else ['tower','shop','shop','flat','kenney','shop','row'] if downtown else ['gable','kenney','kenney','row','flat','shop','gable','flat'])
 f=R.randint(6,12) if style=='tower' else R.randint(2,5 if downtown else 3) if style in ('flat','shop') else R.choice([1,1,2]) if style=='gable' else 1
 w=int(w*R.uniform(.78,1.14))
 layout.append([x,y,w,style,f])
 d.ellipse((x-w//3,y-w//3,x+w//2+f*3,y-4),'#c4ad90')
 if style=='kenney':paste(k,x,y+w//5,w)
 else:building(x,y,w,f,style)
if not pad:json.dump(layout,open('places-layout.json','w'))
# Illustrative rooftop wheel
x,y=2680+pad,1735
building(x,y+205,180,3,"shop")
for dx in [-54,54]:d.line((x+dx,y+105,x,y),'#3e6686',12)
for color,width in [('#be4746',12),('#ffedba',5)]:
 d.ellipse((x-87,y-99,x+87,y+99),outline=color,width=width)
for i in range(14):
 t=i*math.pi/7;u=x+85*math.cos(t);v=y+97*math.sin(t)
 d.line((x,y,u,v),'#fff9eb',4)
 d.rounded_rectangle((u-11,v-6,u+11,v+14),6,['#ed5147','#ffae28','#2197ac'][i%3],'white',2)
 d.rectangle((u-6,v-2,u+6,v+5),'#283e61')
d.ellipse((x-16,y-16,x+16,y+16),'#ff7946','white',4)
for x,y in [(1010,813),(2010,1330)]:
 paste(243,*xy((x,y)),128)
def text(pic,x,y,t,size,bg,fg='#fffdf3'):
 g=ImageDraw.Draw(pic);f=ImageFont.truetype('/System/Library/Fonts/AppleSDGothicNeo.ttc',size,index=6)
 w=int(g.textlength(t,f)/2)+size*.65
 g.rounded_rectangle((x-w,y-size*.9,x+w,y+size*.9),size*.75,bg,'#fffdf5',max(2,size//10))
 g.text((x,y),t,fg,f,anchor='mm')
def credit(pic):
 g=ImageDraw.Draw(pic);g.rectangle((0,pic.height-44,pic.width,pic.height),'#244353')
 g.text((24,pic.height-22),'DAEGU    /    JUNG-GU                                  © OpenStreetMap contributors    ·    ODbL 1.0      /      Kenney    ·    CC0',font=ImageFont.truetype('/System/Library/Fonts/AppleSDGothicNeo.ttc',21,index=6),fill='white',anchor='lm')
if __name__=='__main__':
 import shops
 im=im.crop((0,0,4800,2880))
 shops.render(im)
 credit(im)
 im.save('district.jpg',quality=95)
 pic=im.crop((800,790,4400,2650)).resize((2160,1116),Image.Resampling.LANCZOS)
 credit(pic);pic.save('walk.jpg',quality=95)
