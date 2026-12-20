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
W,H=4800,2880
def xy(p):return ((p[0]-250)*2,(p[1]-350)*2)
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
for s in D['segments']:m.line(path(s['points']),3,26)
occ=Image.new('L',im.size);pen=ImageDraw.Draw(occ)
things=[]
def place(x,y,w):
 if not(0<x<W and 0<y<H) or mask.getpixel((x,y)) or occ.getpixel((x,y)):return
 if any(mask.getpixel((x+i,y+j))==3 for i,j in [(0,-w//2),(w//3,0),(-w//3,0)] if 0<x+i<W and 0<y+j<H):return
 tower=3450<x<3930 and 650<y<1220
 shop=1750<x<3100 and 1250<y<2220
 market=2250<x<3170 and y<1200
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
 if y>315 and (y<1280 or x<1220 or x>3760):place(x,y,R.randrange(67,95))
print(count,len(things))
json.dump([dict(x=x/2+250,y=y/2+350,width=w,tile=k,extra=l,source='osm-anchor' if i<count else 'illustrative') for i,(y,x,w,k,l) in enumerate(things)],open('placements.json','w'))
for _ in range(24000):
 x=R.randrange(W);y=R.randrange(H)
 if mask.getpixel((x,y))==1 or (not mask.getpixel((x,y)) and R.random()<.05 and not occ.getpixel((x,y))):
  things.append((y,x,R.randint(22,43),300,0))
def paste(k,x,y,w):
 a=asset(k,w);im.paste(a,(x-w//2,y-a.height),a)
for y,x,w,k,l in sorted(things):
 d.ellipse((x-w*2//5,y-w*2//5,x+w*3//5,y-w//6),'#b5ae8d' if k!=300 else '#79ae65')
 paste(k,x,y+w//12 if k!=300 else y,w)
 for i in range(l):paste(24 if k==3 else 16,x,y-round(w*(.35+i*.21)),round(w*.745))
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
base=im.copy();credit(base);base.save('city.jpg',quality=95)
for w,c in [(30,'#fff7de'),(20,'#617389'),(16,'#079f9c')]:
 for s in D['segments']:
  if w==16 and s['a']:continue
  d.line(path(s['points']),c,w,joint='curve')
for i,(x,y) in enumerate(path(D['nodes'])):
 c=['#1668bb','#244353','#ea5140','#244353','#244353','#a75b20','#244353'][i]
 d.ellipse((x-36,y-36,x+36,y+36),c,'white',8)
 d.ellipse((x-10,y-10,x+10,y+10),'white')
 text(im,x,y-88,['중부경찰서','대구역','교동 · 목격','동성로','동인동','옥분이네','반월당'][i],55,c)
for x,y,t in [(1010,813,'경상감영공원'),(2010,1330,'국채보상운동기념공원')]:
 x,y=xy((x,y));text(im,x,y+43,t,35,'#307753')
for name,pic in [('map',im.resize((2400,1440),Image.Resampling.LANCZOS)),('detail',im.crop((1240,510,3300,2190)))]:
 credit(pic);pic.save(name+'.jpg',quality=94);pic.thumbnail((800,600));pic.save('/tmp/'+name+'kg.jpg')
