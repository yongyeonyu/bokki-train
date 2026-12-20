"""python render.py junggu.json river.json"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import json,math,random,sys,functools
root=Path(__file__).resolve().parent
read=lambda p:json.loads(p.read_text())
atlas=Image.open(root/'atlas.png')
assets=read(root/'assets.json')['assets']
@functools.lru_cache(1024)
def sprite(k,w):
 a=assets[k];x,y,W,H=a['rect'];s=w/a['span']
 return (atlas.crop((x,y,x+W,y+H)).resize((round(W*s),round(H*s)),Image.Resampling.LANCZOS),*[round(t*s) for t in a['anchor']])
def draw(spec, *, game_anchors=None, game_image=None, wide=False):
 c=read(spec);r=random.Random(c.get('seed',301))
 assert c['version']==1 and c['id'].replace('-','').isalnum()
 m=read(spec.parent/c['geometry']) if 'geometry'in c else c
 x0,y0,x1,y1=c['bounds'];scale=min(2.4,4608/max(x1-x0,y1-y0))
 W,H=round((x1-x0)*scale),round((y1-y0)*scale)
 # Wide game layout has extra side scenery. Project anchors before populating lots.
 if wide:
  W,H=9216,2880
  xy=lambda p:(768+round((p[0]-x0)*7680/(x1-x0)),round((p[1]-y0)*H/(y1-y0)))
 else:
  xy=lambda p:(round((p[0]-x0)*scale),round((p[1]-y0)*scale))
 im=Image.new('RGB',(W,H),'#efdeba')
 d=ImageDraw.Draw(im)
 if game_image and c['id']=='junggu':
  from board import surface
  def piece(k,x,y,w):
   a,u,v=sprite(k,w);im.paste(a,(x-u,y-v),a)
  surface(im,d,xy,m,game_anchors,piece,wide)
  im.save(game_image,format='PNG')
  result=[]
  for f in c['facilities']:
   i,j=xy(game_anchors[f['kind']])
   hit=[i-142,j-210,i+142,j+36]
   assert 0<=hit[0]<hit[2]<W and 0<=hit[1]<hit[3]<H
   for previous in result:
    a,b,A,B=previous['hit']
    assert hit[2]<=a or hit[0]>=A or hit[3]<=b or hit[1]>=B
   result.append(dict(**f,pin=list(xy(f['at'])),anchor=[i,j],hit=hit))
  return result
 mask=Image.new('L',im.size);md=ImageDraw.Draw(mask)
 layers={k:[[xy(p) for p in line]for line in m.get(k,[])] for k in ('parks','water','blocks','main','local','rail')}
 for key,color,num in [('blocks','#e4c79e',0),('parks','#b0db7d',1),('water','#62c5cc',2)]:
  for f in layers[key]:
   d.polygon(f,color,'#fff2cd',3);md.polygon(f,num)
 for _ in range(W*H//100):
  x,y=r.randrange(W),r.randrange(H)
  if mask.getpixel((x,y))==2:d.line((x,y,x+15,y),'#98dfdc',2)
  else:d.ellipse((x,y,x+3,y+3),'#efd099' if not mask.getpixel((x,y)) else '#8ebd62')
 for k,width,col in [('local',10,'#c5bcae'),('main',34,'#74869a'),('rail',9,'#685d6a')]:
  for w,a in [(width+11,'#c3ad91'),(width+8,'#fff3db'),(width,col)]:
   for f in layers[k]:d.line(f,a,w,joint='curve');md.line(f,3,width+10)
  if k=='local':continue
  for f in layers[k]:
   d.line(f,'#ffd072' if k=='main' else '#c5aea1',2)
   for (x,y),(X,Y) in zip(f,f[1:]):
    L=math.hypot(X-x,Y-y)
    if L<1:continue
    a,b=(X-x)/L,(Y-y)/L
    def p(t,o):return (x+t*a-b*o,y+t*b+a*o)
    if k=='rail':
     for t in range(0,int(L),8):d.line([p(t,-5),p(t,5)],'#ebd5b4',3)
    else:
     for t in range(0,int(L),180):
      if t+95<L:
       for j in range(t+20,t+48,6):d.line([p(j,-14),p(j,14)],'#fffbee',4)
       d.line([p(t+62,8),p(t+84,8)],'#314457',12)
       d.line([p(t+62,8),p(t+82,8)],r.choice(['#ff5d38','#ffcf37','#fffbf0','#45bada']),10)
       d.line([p(t+67,8),p(t+69,8)],'#24557c',8)
 occupied=Image.new('1',im.size);od=ImageDraw.Draw(occupied)
 objects=[];pois=[]
 def place(k,x,y,w):
  a,u,v=sprite(k,w);im.paste(a,(x-u,y-v),a)
  objects.append([k,x,y,w])
 for f in c.get('facilities',[]):
  k='poi.'+f['kind'];assert k in assets,k
  x,y=xy(f['at'])
  assert 0<=x<W and 0<=y<H
  if game_anchors is not None:
   i,l=xy(game_anchors[f['kind']])
   hit=[i-142,l-210,i+142,l+36]
   assert 0<=hit[0]<hit[2]<W and 0<=hit[1]<hit[3]<H
   for previous in pois:
    a,b,A,B=previous['hit']
    assert hit[2]<=a or hit[0]>=A or hit[3]<=b or hit[1]>=B
  else:
   for j in range(700):
    i=int(x+12*math.sqrt(j)*math.cos(2.4*j));l=int(y+12*math.sqrt(j)*math.sin(2.4*j))
    if 120<i<W-120 and 180<l<H-105 and not occupied.getpixel((i,l)) and mask.getpixel((i,l))!=2:break
   else:raise ValueError('Facility density exceeds readable scale')
   od.rectangle((i-218,l-221,i+218,l+221),1)
   hit=[i-95,l-160,i+95,l+40]
  pois.append(dict(**f,pin=[x,y],anchor=[i,l],hit=hit))
 occupied=Image.new('1',im.size);od=ImageDraw.Draw(occupied)
 for f in pois:
  od.rectangle(tuple(f['hit']),1)
 things=[]
 def lot(x,y):
  if not(8<x<W-8 and 5<y<H-30) or occupied.getpixel((x,y)) or mask.getpixel((x,y)):return
  w=r.randrange(76,124) if game_image else r.randrange(64,112)
  if any(mask.getpixel((i,j))>1 for i,j in [(x-w//3,y),(x+w//3,y),(x,y-w//4)] if 0<=i<W and 0<=j<H):return
  v=math.hypot(x/W-.57,y/H-.46)
  level=r.choices(range(5),[2,2,5,5,3] if v<.27 else [6,5,4,2,1])[0]
  od.ellipse((x-w*.89,y-w*.65,x+w*.89,y+w*.65),1)
  things.append((y,x,'house.%02d'%(level*6+r.randrange(6)),w))
 for f in layers['blocks']:lot(round(sum(p[0] for p in f)/len(f)),round(sum(p[1] for p in f)/len(f)))
 for _ in range(W*H//300):lot(r.randrange(W),r.randrange(H))
 for _ in range(W*H//210):
  x,y=r.randrange(W),r.randrange(H);flag=mask.getpixel((x,y))
  if flag>1 or occupied.getpixel((x,y)) or (not flag and r.random()>.22):continue
  od.ellipse((x-19,y-14,x+19,y+14),1)
  things.append((y,x,'tree.'+str(r.choices(range(7),[12,14,10,9,1,2,1])[0]),r.randrange(26,49)))
 for y,x,k,w in sorted(things):place(k,x,y,w)
 font=ImageFont.truetype('/System/Library/Fonts/AppleSDGothicNeo.ttc',44 if game_image else 33,index=7)
 for f in pois:
  i,l=f['anchor'];x,y=f['pin']
  if game_image:
   place('poi.'+f['kind'],i,l,278)

  else:
   d.line((i,l,x,y),'#263956',6);d.ellipse((x-9,y-9,x+9,y+9),'#ffe274','#273551',4)
   place('poi.'+f['kind'],i,l,200)
   d.rounded_rectangle((i-88,l-10,i+88,l+40),22,'#1d3954','#fff7df',3)
   d.text((i,l+14),f['kind'],'white',font,'mm')
 if game_image:
  # In game the road ends at the entrance and the board paints attribution.
  im.save(game_image,format='PNG')
  return pois
 d.rectangle((0,H-33,W,H),'#1d3954');d.text((14,H-18),m['credit'],fill='white',anchor='lm',font_size=20)
 out=root/c['id'];out.mkdir(exist_ok=True)
 im.save(out/'map.jpg',quality=95,subsampling=0)
 im.thumbnail((1140,800));im.save(out/'preview.jpg',quality=92)
 (out/'layout.json').write_text(json.dumps(dict(version=1,size=[W,H],bounds=c['bounds'],scale=scale,credit=m['credit'],facilities=pois,objects=objects),ensure_ascii=False))
 print(out,len(objects),len(pois),W,H)
if __name__=='__main__':
 for name in sys.argv[1:]:draw(Path(name))
