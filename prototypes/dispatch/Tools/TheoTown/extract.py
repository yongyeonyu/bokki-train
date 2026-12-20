# Usage: python extract.py korea.osm.pbf > Daegu.json
import osmium as o, shapely as sh, json, sys
src=sys.argv[1]
tag=o.filter.TagFilter(('ISO3166-2','KR-27'))
fac=o.geom.WKBFactory()
areas=o.FileProcessor(src).with_locations('flex_mem').with_areas(tag).with_filter(o.filter.EntityFilter(o.osm.AREA))
region=next(sh.from_wkb(bytes.fromhex(fac.create_multipolygon(a))) for a in areas if a.tags.get('ISO3166-2')=='KR-27')
print(region.bounds,file=sys.stderr)
region=sh.make_valid(region)
sh.prepare(region)
kinds=['motorway','trunk','primary','secondary','tertiary']
ways=o.FileProcessor(src).with_locations('flex_mem').with_filter(o.filter.EntityFilter(o.osm.WAY)).with_filter(o.filter.TagFilter(*[('highway',k) for k in kinds]))
data=[]
for way in ways:
 if len(way.nodes)<2 or not way.nodes[0].location.valid():continue
 x,y=way.nodes[0].lon,way.nodes[0].lat
 if not (128.1<x<129.2 and 35.4<y<36.5):continue
 line=sh.LineString([(n.lon,n.lat) for n in way.nodes if n.location.valid()])
 if not region.intersects(line):continue
 for part in sh.get_parts(region.intersection(line)):
  if part.geom_type=='LineString':
   data.append([way.tags['highway'],[[round((x-128.58)*90300),round((35.88-y)*111000)] for x,y in part.coords]])
assert data
json.dump(data,sys.stdout,separators=(',',':'))
