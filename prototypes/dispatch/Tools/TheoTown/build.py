from pathlib import Path
import json,sys,itertools
base=Path(__file__).resolve().parent
out=Path(sys.argv[1]); out.mkdir(exist_ok=True,parents=True)
district=json.loads((base/'../../Sources/JungGu.json').read_text())
targets=['중부경찰서','대구역','교동','동성로','동인동','옥분이네','반월당']
maps=[]
def generate(name,title,lines,scale,center):
    size=256
    def project(p):
        return tuple(round(127.5+(x-c)/scale) for x,c in zip(p,center))
    # Consecutive four-way steps are merged into horizontal and vertical runs.
    links=set()
    for points in lines:
        for p,q in zip(points,points[1:]):
            x,y=project(p); u,v=project(q)
            dx,dy=abs(u-x),abs(v-y)
            i=j=0
            while (x,y)!=(u,v):
                old=x,y
                if (1+2*i)*dy<(1+2*j)*dx:
                    x+=1 if u>x else -1;i+=1
                else:
                    y+=1 if v>y else -1;j+=1
                if all(1<=z<size-1 for z in (*old,x,y)):
                    links.add(tuple(sorted((old,(x,y)))))
    runs=[]
    for flip in (False,True):
        cells=sorted((p[not flip],p[flip]) for p,q in links if p[flip]!=q[flip])
        for a,group in itertools.groupby(cells,lambda e:e[0]):
            for _,items in itertools.groupby(enumerate(group),lambda e:e[1][1]-e[0]):
                values=[v for _,(_,v) in items]
                l,r=min(values),max(values)+1
                runs.append([a,l,a,r] if flip else [l,a,r,a])
    assert sum(u-x+v-y for x,y,u,v in runs)==len(links)
    tiles={p for link in links for p in link}
    nodes=[project(p) for p in district['nodes']]
    if name=='DaeguJung':assert all(p in tiles for p in nodes)
    print(name,len(tiles),len(runs),scale,center)
    maps.append(name+'={name="'+name+'",title="'+title+'",size=256,lines={\n'+',\n'.join('{%d,%d,%d,%d}'%tuple(r) for r in runs)+'\n}}')
    svg=['<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1110" viewBox="0 0 256 277.5"><rect width="256" height="278" fill="#102834"/>']
    def label(x,y,text,s,color='#eef8fd'):
        svg.append(f'<text x="{x}" y="{y}" font-family="Apple SD Gothic Neo" font-size="{s}" font-weight="bold" fill="{color}">{text}</text>')
    label(7,10,title,6);label(176,10,f'256 × 256    /    {scale} m',4,'#86dfc8')
    svg.append('<g transform="translate(0 12)">')
    path=''.join(f'M{x} {y}L{u} {v}' for x,y,u,v in runs)
    svg.append(f'<path d="{path}" fill="none" stroke="#74d8c5" stroke-width="0.85" stroke-linecap="round"/>')
    for pt,tag in (zip(nodes,targets) if name=='DaeguJung' else [(project(center),'')]):
        if not tag:continue
        x,y=pt
        svg.append(f'<circle cx="{x}" cy="{y}" r="2" fill="#ffcd65"/><rect x="{x-10}" y="{y-10}" width="{len(tag)*4+5}" height="7" fill="#102834"/>')
        label(x-9,y-5,tag,4,'#ffdb86')
    svg.append('</g>')
    label(7,274,'© OpenStreetMap contributors   ·   ODbL 1.0     /     TheoTown 도로 배치 미리보기',3.4)
    (out/(name+'.svg')).write_text(''.join(svg)+'</svg>')
    (out/(name+'.json')).write_text(json.dumps(dict(metres=scale,center=center,runs=runs),separators=(',',':')))
generate('DaeguJung','대구 중구',district['main']+[s['points'] for s in district['segments']],12,[1450,1100])
if len(sys.argv)>2:
    city=json.loads(Path(sys.argv[2]).read_text())
    xs,ys=zip(*(p for kind,line in city for p in line))
    center=[(max(z)+min(z))//2 for z in (xs,ys)]
    scale=max(max(z)-min(z) for z in (xs,ys))//246+1
    generate('DaeguCity','대구광역시',[line for kind,line in city if kind!='tertiary'],scale,center)
plugin=out/'DaeguRoads';plugin.mkdir(exist_ok=True)
(plugin/'roads.lua').write_text((base/'plugin.lua').read_text().replace('MAP_DATA','{\n'+',\n'.join(maps)+'\n}'))
(plugin/'roads.json').write_text('[{"id":"$gagaq_daegu_roads_01","type":"script","script":"roads.lua"}]\n')
