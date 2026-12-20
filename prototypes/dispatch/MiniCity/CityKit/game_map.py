"""Regenerate the iOS map with existing chapter entrances and gameplay distances."""
from render import root, read, draw

def build(wide=False):
    spec=root/'junggu.json'
    config=read(spec)
    assets=root.parent.parent/'Sources/Assets.xcassets'
    rows=read(assets/'Facilities.dataset/list.json')
    anchors={r['kind']:[250+(r['x']+r['dx'])/2,350+(r['y']+r['dy'])/2] for r in rows}
    assert len(rows)==len(anchors)==len(config['facilities'])==13
    assert config['bounds']==[50,350,2850,2010]
    assert {f['kind'] for f in config['facilities']}==set(anchors)
    image=assets/'FacilityMap.imageset/FacilityMap.png'
    if wide:
        image=assets/'FacilityWide.imageset/FacilityWide.png'
        image.parent.mkdir(exist_ok=True)
        image.with_name('Contents.json').write_text((assets/'FacilityMap.imageset/Contents.json').read_text().replace('FacilityMap.png','FacilityWide.png'))
    temp=image.with_suffix('.building')
    pois=draw(spec,game_anchors=anchors,game_image=temp,wide=wide)
    for f in pois:
        x,y=anchors[f['kind']]
        i,j=f['anchor']
        w,h,left=(7680,2880,768) if wide else (4608,2732,0)
        assert abs(left+(x-50)*w/2800-i)<1 and abs((y-350)*h/1660-j)<1
        a,b,A,B=f['hit']
        assert a<i<A and b<(y-350-52.5)*h/1660<B
    temp.replace(image)
    if wide:
        print('CityKit wide 9216x2880 / 13 anchors verified')
        return
    print('CityKit game map 4608x2732 / 13 anchors verified')
if __name__=='__main__':
    import sys
    build(wide="--wide" in sys.argv)
