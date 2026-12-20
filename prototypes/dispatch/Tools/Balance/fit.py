"""Estimate pursuit timing offsets from the exhaustive route and shutter grid."""
import sys
rows = [tuple(map(int, line.split())) for line in open(sys.argv[1])]
assert len(rows)==802 and all(t==0 for _,_,_,t in rows)
for police in (1,0):
    values = {x:wins/36 for role,x,wins,_ in rows if role==police}
    radius = 78 if police else 57
    lo = -200 if police else -10
    def expected(mid):
        return sum(values[max(lo,min(200,x))] for x in range(mid-radius,mid+radius+1))/(2*radius+1)
    curve = [(n,expected(n)) for n in range(-90 if police else -10,180)]
    print('police' if police else 'thief')
    for targets in ([.75,.625,.50,.375,.25],[.9,.8,.7,.6,.5]):
        print([min(curve,key=lambda row:abs(row[1]-target)) for target in targets])
