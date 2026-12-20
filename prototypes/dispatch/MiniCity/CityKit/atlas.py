"""Bake reusable transparent sprites. No map coordinates."""
from PIL import Image,ImageDraw,ImageColor
import json,random,sys,os
from pathlib import Path
ROOT=Path(__file__).resolve().parent
os.chdir(ROOT.parent)
sys.path.insert(0,str(ROOT.parent))
sys.dont_write_bytecode=True
import facilities
sheet=Image.new('RGBA',(2048,2048))
catalog={}
def add(key,a,x,y,span):
 i=len(catalog)
 left=i%8*256; top=i//8*256
 sheet.alpha_composite(a,(left,top))
 catalog[key]=dict(rect=[left,top,256,256],anchor=[x,y],span=span)
def shade(col,t):
 return tuple(min(255,round(v*t)) for v in ImageColor.getrgb(col))
def building(k):
 r=random.Random(k)
 a=Image.new('RGBA',(256,256)); d=ImageDraw.Draw(a)
 wall=['#ffcf97','#ed907a','#ffe8be','#9ddcd2','#fff8df','#b4d4e8'][k%6]
 accent=['#ee6042','#427ea5','#07938a','#f6a433','#786590'][k%5]
 n=[1,2,3,5,7][k//6];h=19*n+9
 def xy(u,v,z):return round(128+82*u-69*v),round(230-34*u-42*v-z)
 def poly(col,*pts):d.polygon([xy(*p) for p in pts],col)
 def roof(u,v,U,V,z,col):poly(col,(u,v,z),(U,v,z),(U,V,z),(u,V,z))
 d.ellipse((42,144,247,233),(37,51,86,59))
 for side in range(2):
  def face(u,U,z,Z,c):
   def p(t,w):return (0,t,w) if side else (t,0,w)
   poly(shade(c,1 if side else .78),p(u,z),p(U,z),p(U,Z),p(u,Z))
  face(0,1,0,h,wall)
  face(0,1,0,5,'#728591')
  for j in range(n):
   z=5+j*19
   for i in range(4):
    u=.055+i*.237
    face(u,u+.17,z,z+13,'#35728c' if r.randrange(7) else '#ffe789')
    face(u,u+.17,z+8,z+11,'#9cdeea')
    face(u-.015,u+.18,z-1,z+1,'#ffffff')
   if k%3==0:face(0,1,z+14,z+16,'#fff8ee')
  if n<=3 or k%2==0:
   for j in range(10):face(j*.1,(j+1)*.1,13,21,accent if j%2 else '#fff3db')
   face(.37,.64,0,13,'#20445a')
  if n>=4:
   face(.03,.14,20,h,accent)
   for j in range(n-1):face(.05,.12,26+j*19,30+j*19,'#fff2bc')
  face(0,1,h-5,h,'#fffaec')
 roof(0,0,1,1,h,'#fff8e4')
 if n<=2 and k%3:
  poly(wall,(0,0,h),(0,.5,h+24),(0,1,h))
  for v in (0,1):
   poly(shade(accent,.86 if v==0 else 1.17),(-.05,v,h),(1.05,v,h),(1.05,.5,h+24),(-.05,.5,h+24))
  d.line([xy(0,.5,h+24),xy(1,.5,h+24)],'#fff6bc',3)
 else:
  roof(.06,.06,.94,.94,h,'#98b9ae' if k%2 else '#a1bbcf')
  for i in [.14,.48]:
   roof(i,.29,i+.26,.73,h,'#567284')
   roof(i,.29,i+.26,.73,h+6,'#fff8df')
   roof(i+.03,.35,i+.22,.65,h+6,'#88a5af')
  if n>=5:d.line([xy(.8,.78,h),xy(.8,.78,h+23)],'#3c6682',3)
 return a
for k in range(30):add('house.%02d'%k,building(k),128,195,152)
for i in range(7):
 a=Image.new('RGBA',(256,256)); d=ImageDraw.Draw(a)
 d.ellipse((44,149,248,224),(36,65,55,55)); d.rectangle((116,98,142,197),'#865946')
 c=['#69b64f','#9fc751','#49aa85','#449972','#f48255','#e892ac','#fac445'][i]
 for x,y,w in [(84,124,57),(168,113,60),(129,78,64)]:
  for dy,q,t in [(0,w,.78),(-11,w*.89,1),(-29,w*.53,1.23)]:
   d.ellipse((x-q,y+dy-q,x+q,y+dy+q),shade(c,t))
 add('tree.'+str(i),a,128,192,206)
# Keep the two district-specific names out of the shared sprite sheet.
_original_label=facilities.label
def generic_label(x,y,text,n,color):
 return _original_label(x,y,{"반월당역":"지하철역","번개시장":"전통시장"}.get(text,text),n,color)
facilities.label=generic_label
for i,f in enumerate(facilities.rows):
 icon=facilities.icon(i).resize((256,235),Image.Resampling.LANCZOS)
 add('poi.'+f['kind'],icon,128,207,224)
sheet.save(ROOT/'atlas.png')
(ROOT/'assets.json').write_text(json.dumps(dict(version=1,assets=catalog),ensure_ascii=False,indent=2))
(ROOT/'junggu.json').write_text(json.dumps(dict(version=1,id='junggu',bounds=[50,350,2850,2010],geometry='../../Sources/JungGu.json',facilities=[dict(kind=f['kind'],name=f['name'],at=[250+f['x']/2,350+f['y']/2])for f in facilities.rows]),ensure_ascii=False,indent=2))
