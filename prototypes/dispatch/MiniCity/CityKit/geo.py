"""Offline OSM GeoJSON FeatureCollection to CityKit."""
from pathlib import Path
import argparse,math,json
from render import root,read,draw
kinds={'amenity':{'restaurant':'식당','fast_food':'식당','bank':'은행','cafe':'카페','police':'경찰서','fuel':'주유소','hospital':'병원','clinic':'병원','marketplace':'전통시장','internet_cafe':'PC방','public_bath':'찜질방'},'shop':{'convenience':'편의점','department_store':'백화점'},'tourism':{'motel':'모텔'},'railway':{'subway_entrance':'지하철역'},'station':{'subway':'지하철역'},'leisure':{'sauna':'찜질방'}}
def center(points):
 if len(points)<=2:return points[0]
 closed=points+[points[0]]
 cross=[(x*v-y*u,x+u,y+v) for (x,y),(u,v) in zip(closed,closed[1:])]
 mass=3*sum(t[0] for t in cross)
 if abs(mass)<1e-9:return points[0]
 return [sum(t[0]*t[i] for t in cross)/mass for i in (1,2)]
def convert(data,name,margin=100):
 if data.get('type')!='FeatureCollection':raise ValueError('FeatureCollection required')
 pieces=[]
 for f in data['features']:
  g=f.get('geometry') or {};t=g.get('type','')
  p=f.get('properties') or {};p={**(p.get('tags') if isinstance(p.get('tags'),dict) else {}),**p}
  if t not in ['Point','MultiPoint','LineString','MultiLineString','Polygon','MultiPolygon']:continue
  for geom in g['coordinates'] if t.startswith('Multi') else [g['coordinates']]:
   kind=t.removeprefix('Multi')
   pts=[geom] if kind=='Point' else geom[0] if kind=='Polygon' else geom
   if not pts:continue
   for x,y,*_ in pts:
    if not (-180<=x<=180 and -85<=y<=85):raise ValueError('Invalid longitude or latitude')
   pieces.append((kind,p,pts))
 if not pieces:raise ValueError('Empty input')
 coords=[a[:2] for _,_,pts in pieces for a in pts]
 xs,ys=zip(*coords);west,north=min(xs),max(ys)
 dx=math.pi*6371008.8/180
 sx=dx*math.cos(math.radians((north+min(ys))*.5))
 w=(max(xs)-west)*sx;h=(north-min(ys))*dx
 if max(w,h)>12000:raise ValueError('Use a district smaller than 12 km')
 m=dict(version=1,id=name,bounds=[-margin,-margin,max(w,220)+margin,max(h,180)+margin],credit=data.get('credit','© OpenStreetMap contributors · ODbL 1.0 · https://www.openstreetmap.org/copyright'),projection=dict(west=west,north=north,sx=sx,sy=dx),facilities=[],main=[],local=[],rail=[],blocks=[],water=[],parks=[])
 for geom,p,raw in pieces:
  pts=[[round((x-west)*sx,2),round((north-y)*dx,2)]for x,y,*_ in raw]
  if geom=='LineString' and len(pts)>=2:
   road=p.get('highway','')
   if road:m['main' if road.split('_')[0] in ['motorway','trunk','primary','secondary','tertiary'] else 'local'].append(pts)
   elif p.get('railway') in ['rail','subway','light_rail','tram']:m['rail'].append(pts)
   continue
  if geom=='Polygon' and len(pts)>=3:
   if p.get('natural')=='water' or p.get('water') or p.get('waterway')=='riverbank':m['water'].append(pts)
   elif p.get('leisure') in ['park','garden'] or p.get('natural') in ['wood','grassland'] or p.get('landuse') in ['grass','forest','recreation_ground','meadow']:m['parks'].append(pts)
   if p.get('building') not in (None,'no'):m['blocks'].append(pts)
  key=next((v[p[k]] for k,v in kinds.items() if p.get(k) in v),None)
  if key:
   at=center(pts)
   if not any(f['kind']==key and math.dist(f['at'],at)<10 for f in m['facilities']):
    m['facilities'].append(dict(kind=key,at=at,name=p.get('name:ko') or p.get('name',key)))
 return m
if __name__=='__main__':
 cli=argparse.ArgumentParser();cli.add_argument('file',type=Path);cli.add_argument('--id');args=cli.parse_args()
 name=args.id or args.file.stem
 if not name.replace('-','').isalnum() or name in ('junggu','river','assets'):cli.error('Use a new alphanumeric identifier')
 out=root/(name+'.json')
 if out.resolve()==args.file.resolve():cli.error('Use --id to avoid overwriting input')
 m=convert(read(args.file),name)
 out.write_text(json.dumps(m,ensure_ascii=False,indent=2));draw(out)
