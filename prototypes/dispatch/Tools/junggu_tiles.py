# macOS / Python 3 + Pillow
import json,random,math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[1]
D=json.loads((root/'Sources/JungGu.json').read_text())
out=root/'JungGuPreview'
out.mkdir(exist_ok=True)
R=random.Random(573)
names=['중부경찰서','대구역','교동','동성로','동인동','옥분이네','반월당']
def xy(p):return ((p[0]-168)*2,(p[1]-296)*2)
def pts(a):return list(map(xy,a))
im=Image.new('RGB',(5120,3072),'#25444c')
d=ImageDraw.Draw(im)
for p in D['parks']:
    a=pts(p);d.polygon(a,'#186057')
    for x,y in a:
        for i in range(4):
            u=x+R.randrange(-18,19);v=y+R.randrange(-18,19)
            d.ellipse((u-9,v-5,u+10,v+12),'#113e41')
            d.ellipse((u-8,v-10,u+8,v+6),R.choice(['#288567','#339c76','#21765e']))
for k,w in [('rail',9),('local',9),('main',27)]:
    for width,c in [(w+5,'#50717a'),(w,'#102639')]:
        for p in D[k]:d.line(pts(p),c,width,joint='curve')
    if k!='local':
        for p in D[k]:d.line(pts(p),'#957d64' if k=='rail' else '#46617a',3)
for p in sorted(D['blocks'],key=lambda a:max(y for x,y in a)):
    a=pts(p)
    if len(a)<3:continue
    x,y=map(min,zip(*a));u,v=map(max,zip(*a))
    h=R.choice([5,7,10,13,17,22]) if u-x<85 else R.choice([12,24,35,44])
    d.polygon([(i+6,j+4) for i,j in a],'#142c38')
    for z in range(h):d.polygon([(i,j-z) for i,j in a],'#193144')
    for (i,j),(k,l) in zip(a,a[1:]):
        if i<k:continue
        for t in range(4,i-k,8):
            b=int(j+(l-j)*t/(i-k))
            for z in range(4,h-2,7):
                d.rectangle((i-t,b-z,i-t+3,b-z+2),R.choice(['#42627a','#31516b','#ffc875','#ffecab']))
    top=[(i,j-h) for i,j in a]
    d.polygon(top,R.choice(['#416478','#507584','#395a70','#48627b','#475671','#436775','#755966']),outline='#76939b',width=2)
    if u-x>35 and v-y>32:
        i,j=map(lambda t:sum(t)//len(t),zip(*top))
        d.rectangle((i-6,j-4,i+6,j+5),'#293c51',outline='#9aabb3')
im.save(out/'city.png')
nodes=pts(D['nodes'])
roads=[pts(s['points']) for s in D['segments']]
layers=[dict(id=1,type='tilelayer',name='중구 · 새벽',width=20,height=12,x=0,y=0,data=list(range(1,241)))]
for idx,(title,items) in enumerate([('이동 경로',roads),('거점',[[p] for p in nodes])],2):
    objs=[]
    for n,a in enumerate(items):
        x,y=a[0]
        s=D['segments'][n]
        obj=dict(id=idx*100+n,name=names[n] if idx==3 else names[s['a']]+' → '+names[s['b']],x=x,y=y,width=0,height=0,rotation=0,visible=True)
        if idx==2:obj['polyline']=[dict(x=i-x,y=j-y) for i,j in a]
        else:obj['point']=True
        objs.append(obj)
    layers.append(dict(id=idx,name=title,type='objectgroup',objects=objs,color='#ffbb44' if idx==3 else '#00ffee'))
m=dict(type='map',version='1.10',orientation='orthogonal',renderorder='right-down',width=20,height=12,tilewidth=256,tileheight=256,infinite=False,nextlayerid=4,nextobjectid=307,layers=layers,tilesets=[dict(firstgid=1,name='중구',image='city.png',imagewidth=5120,imageheight=3072,tilewidth=256,tileheight=256,columns=20,tilecount=240,spacing=0,margin=0)],properties=[dict(name='credit',type='string',value=D['credit'])])
(out/'JungGu.tmj').write_text(json.dumps(m,ensure_ascii=False))
ink='#081929';mint='#62ffe2';gold='#ffbd55';red='#ff6855'
for zoom in [False,True]:
    sc=.4 if not zoom else .80
    left,up=(0,0) if not zoom else (1270,760)
    def at(p):return (round((p[0]-left)*sc),round((p[1]-up)*sc))
    pic=im.crop((left,up,left+round(2048/sc),up+round(1228/sc))).resize((2048,1228),Image.Resampling.LANCZOS)
    d=ImageDraw.Draw(pic)
    def txt(x,y,t,size,c='white',anchor='mm'):
        d.text((x,y),t,c,ImageFont.truetype('/System/Library/Fonts/AppleSDGothicNeo.ttc',size,index=6),anchor=anchor)
    for w,c in [(14,ink),(7,'#7597b1'),(6,mint)]:
        for s,a in zip(D['segments'],roads):
            if w==6 and s['a']!=0:continue
            d.line(list(map(at,a)),c,w,joint='curve')
    for i,p in enumerate(nodes):
        x,y=at(p)
        c=[mint,'#fff4d6',red,'#fff4d6','#fff4d6',gold,'#fff4d6'][i]
        for r,fill in [(20,ink),(15,c),(7,ink)]:d.ellipse((x-r,y-r,x+r,y+r),fill)
        title={0:'출동  ·  중부경찰서',2:'목격  ·  교동',5:'옥분이네  ↗'}.get(i,names[i])
        b=round(d.textlength(title,ImageFont.truetype('/System/Library/Fonts/AppleSDGothicNeo.ttc',29,index=6))/2)+19
        yy=y-50 if i!=3 else y+50
        d.rounded_rectangle((x-b,yy-26,x+b,yy+26),12,ink,c,2)
        txt(x,yy,title,29,c)
    d.rounded_rectangle((28,26,462,140),20,ink)
    txt(53,58,'가가 가가?    /    대구  01     +     05:36',23,mint,'lm')
    txt(53,103,'동성로 일대' if zoom else '중구  ·  새벽의 한 프레임',36,'white','lm')
    d.rectangle((0,1158,2048,1228),ink)
    for j,(c,t) in enumerate([(mint,'출동 가능'),('#92aec8','연결 도로'),(red,'마지막 목격'),(gold,'탈출 후보')]):
        x=45+j*205;d.line((x,1193,x+35,1193),c,7);txt(x+48,1193,t,24,c,'lm')
    txt(2015,1193,'© OpenStreetMap contributors   /   ODbL 1.0',21,'#c3d5df','rm')
    pic.save(out/('detail.png' if zoom else 'map.png'))
    pic.resize((800,480)).save('/tmp/jg'+str(zoom)+'.png')
