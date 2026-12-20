import xml.etree.ElementTree as ET,math,collections
root=ET.parse('daegu.osm').getroot()
def tags(e):return {t.get('k'):t.get('v') for t in e.findall("tag")}
def ll(n):return float(n.get('lon')),float(n.get('lat'))
def project(x,y):return round((x-128.58)*90300),round((35.88-y)*111000)
pos={n.get('id'):project(*ll(n)) for n in root.findall('node')}
ways=[([t.get('ref') for t in w.findall('nd')],tags(w)) for w in root.findall('way')]
def center(ns):return tuple(round(sum(c)/len(ns)) for c in zip(*(pos[i] for i in ns)))
import heapq
G=collections.defaultdict(dict)
for ns,t in ways:
 if t.get('highway') not in ('primary','secondary','tertiary','living_street','residential','service','pedestrian','unclassified','trunk','primary_link','secondary_link','tertiary_link','trunk_link'):continue
 if t.get('access')=='private' or t.get('service') in ('parking_aisle','driveway'):continue
 for a,b in zip(ns,ns[1:]):
  G[a][b]=G[b][a]=math.dist(pos[a],pos[b])
def nearest(p):return min(G,key=lambda a:math.dist(p,pos[a]))
def route(start,end,via=[]):
 if via:
  m=nearest(via[0])
  return route(start,m)[:-1]+route(m,end,via[1:])
 q=[(0,start,[])];seen=set()
 while q:
  d,a,h=heapq.heappop(q)
  if a in seen:continue
  if a==end:return h+[a]
  seen.add(a)
  for b,c in G[a].items():
   if b not in seen:heapq.heappush(q,(d+c,b,h+[a]))
 raise Exception(start,end)
sites=[nearest(p) for p in [(1210,1011),(1420,565),(1740,750),(1335,1320),(2390,1235),(565,1320),(1207,1628)]]
print([pos[s] for s in sites])
links={(0,2):[(1429,748)],(0,1):[],(0,6):[(1015,1280)],(1,2):[],(0,3):[],(2,3):[],(2,4):[],(3,4):[(1845,1462),(2210,1482)],(3,5):[],(3,6):[(1339,1520)],(0,5):[],(5,6):[],(1,5):[(806,470),(562,1116)]}
# Insert the perpendicular projection of the detectives' entrance on Gukchaebosang-ro.
street=[(a,b) for ns,t in ways if t.get("name")=="국채보상로" and t.get("highway") for a,b in zip(ns,ns[1:]) if min(pos[a][0],pos[b][0])<=1213<=max(pos[a][0],pos[b][0])]
a,b=min(street,key=lambda pair: abs(pos[pair[0]][1]-990))
x,y=pos[a];u,v=pos[b]
pos['front']=(1213,round(y+(1213-x)*(v-y)/(u-x)))
for i in a,b:G[i]['front']=G['front'][i]=math.dist(pos[i],pos['front'])
del G[a][b],G[b][a]
sites[0]='front'
import json,pathlib
layers=collections.defaultdict(list)
for nodes,t in ways:
 pts=[pos[i] for i in nodes]
 if t.get('leisure')=='park':k='parks'
 elif t.get('railway')=='rail':k='rail'
 elif t.get('highway'):k='main' if t['highway'] in ['trunk','primary','secondary','tertiary'] else 'local'
 elif t.get('building') and 3<len(pts)<100:k='blocks'
 else:continue
 if any(0<x<3100 and 200<y<2000 for x,y in pts):
  layers[k].append(pts)
segments=[]
for (a,b),via in links.items():
 ns=route(sites[a],sites[b],via)
 clean=[]
 for n in ns:
  if n in clean:clean=clean[:clean.index(n)+1]
  else:clean.append(n)
 ns=clean
 pts=[pos[i] for i in ns]
 assert len(ns)==len(set(ns)),(a,b)
 assert not set(ns[1:-1]).intersection(sites)
 segments.append(dict(a=a,b=b,points=pts))
 print(a,b,round(sum(math.dist(i,j) for i,j in zip(pts,pts[1:]))))
print('Station',pos['front'])
out=pathlib.Path(__file__).resolve().parents[1]/'Sources'/'JungGu.json'
out.write_text(json.dumps(dict(credit="© OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright",nodes=[pos[i] for i in sites],segments=segments,**layers),separators=(',',':')))
