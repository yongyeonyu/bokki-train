"""Illustrated play surface for CityKit. Layout is independent of screen aspect."""
import math,random
from district_tiles import draw_tile

def surface(im,d,xy,geo,anchors,place,wide):
    W,H=im.size
    rng=random.Random(1931)
    def pt(u,v):return xy((50+2800*u,350+1660*v))
    def oval(x,y,w,h,c):d.ellipse((x-w,y-h,x+w,y+h),c)
    def path(points,c,w):d.line(points,c,w,joint='curve')
    def poly(v,c):d.polygon([pt(*p) for p in v],c)
    d.rectangle((0,0,W,H),'#f4e4bb')
    # Distinct paper colours for the market, old town, east and southern neighbourhoods.
    for vertices,c in [
        ([(-.2,-.2),(.36,-.2),(.25,.34),(.08,.59),(-.2,.55)],'#c6dfad'),
        ([(.25,.34),(.36,-.2),(.71,-.2),(.67,.34),(.43,.45)],'#f5d39c'),
        ([(.71,-.2),(1.2,-.2),(1.2,.8),(.74,.75),(.67,.34)],'#c6e4c6'),
        ([(-.2,.55),(.08,.59),(.25,.34),(.43,.45),(.43,.78),(-.2,.78)],'#f4ceb2'),
        ([(-.2,.78),(.74,.75),(1.2,.8),(1.2,1.1),(-.2,1.1)],'#d9e6ad')]:
        poly(vertices,c)
    for p in geo['parks']:
        d.polygon([xy(q) for q in p],'#a7d69c')
    for _ in range(W*H//1750):
        x=rng.randrange(W);y=rng.randrange(H)
        oval(x,y,3,2,rng.choice(['#f7ebc8','#e0ce9c','#fbebca']))
    # Only the major boulevards are printed. Playable roads are inked by the app.
    for p in geo['main']:
        path([xy(q) for q in p],'#fff1d1',23)
    for p in geo['rail']:
        path([xy(q) for q in p],'#c6b997',12)
    river=[pt(.995+.015*math.cos(7*i/100),i/100) for i in range(-10,111)]
    for color,width in [('#74b998',208),('#a9d37e',180),('#ffefc4',146),('#77cfda',125),('#50b7d2',91)]:
        path(river,color,width)
    for i in range(0,100,2):
        x,y=river[i+10];x+=rng.randrange(-30,31)
        path([(x-12,y),(x+11,y-3)],'#c5f5e7',5)
    for i in (22,54,79):
        x,y=river[i+10]
        for col,width in [('#8c6954',72),('#ffe8ac',56),('#d59a65',42)]:
            path([(x-132,y+18),(x+132,y-18)],col,width)
        for a in range(-118,119,18):path([(x+a,y-a*.14-18),(x+a+4,y-a*.14+18)],'#ad7858',3)
    tiles=[('lake',170,765,370),('garden',939,776,238),('square',1860,1050,237),
           ('bell',2530,1020,286),('market',185,1200,286),('market',2600,1760,245),
           ('market',1680,560,240),('church',725,1470,204),('chapel',620,1150,195)]
    locations=[xy(p) for p in anchors.values()]+[xy(p) for p in geo['nodes']]+[xy(t[1:3]) for t in tiles]
    # Preserve breathing room around the routes and each playable illustration.
    reserved=locations[:]
    for seg in geo['segments']:
        line=[xy(p) for p in seg['points']]
        for a,b in zip(line,line[1:]):
            n=1+int(math.dist(a,b)/95)
            reserved.extend((a[0]+(b[0]-a[0])*j/n,a[1]+(b[1]-a[1])*j/n) for j in range(n))
    def tree(x,y,w):
        oval(x+w*.14,y,w*.58,w*.23,'#88b480')
        d.rounded_rectangle((x-w*.08,y-w*.63,x+w*.08,y),5,'#955f45')
        dark,leaf,light=rng.choice([('#308770','#54b787','#9cda7a'),('#408c64','#81c66a','#c5e978'),('#238277','#48ae91','#87d4a1'),('#de8362','#f5a45c','#ffd277')])
        for a,b,r in [(0,-.88,.43),(-.22,-.62,.29),(.22,-.62,.29)]:
            oval(x+w*a,y+w*b,w*r,w*r,dark)
            oval(x+w*a,y+w*(b-.08),w*r*.96,w*r*.92,leaf)
            oval(x+w*(a-.07),y+w*(b-.18),w*r*.59,w*r*.52,light)
    plots=[]
    for _ in range(1250 if wide else 760):
        x=rng.randrange(W);y=rng.randrange(H)
        if min(abs(river[10+int(100*y/H)][0]-x),9999)<105:continue
        if any(abs(a-x)<212 and -330<y-b<150 for a,b in locations):continue
        if any(abs(a-x)<105 and abs(b-y)<88 for a,b in reserved):continue
        if any(abs(a-x)<227 and abs(b-y)<176 for a,b in plots):continue
        plots.append((x,y))
    for x,y in sorted(plots,key=lambda v:v[1]):
        green=rng.random()<.47 or min(y,H-y)<135
        if green:
            oval(x,y,100,52,'#95c780');oval(x,y-9,100,52,'#aedc85')
            for _ in range(8):
                a=x+rng.randrange(-74,75);b=y+rng.randrange(-35,27)
                oval(a,b,5,5,rng.choice(['#ffffd5','#ffce54','#fcf5c7']))
            for a,b in [(-38,-10),(30,-4),(-3,26)]:tree(x+a,y+b,rng.randrange(45,84))
        else:
            oval(x,y,105,50,'#c5b888');oval(x,y-9,105,50,'#fff1cb')
            place('house.%02d'%rng.randrange(24),x-18,y+16,rng.randrange(109,151))
            tree(x+64,y+8,54)
    for kind,a,b,width in tiles:
        draw_tile(d,place,kind,*xy((a,b)),round(width*(1.19 if wide else 1)))
    for k,p in anchors.items():
        x,y=xy(p);w=318 if wide else 273
        oval(x,y-9,w*.51,w*.18,'#bd9971')
        oval(x,y-19,w*.51,w*.18,'#fff3ce')
        place('poi.'+k,x,y-10,w)
