"""Small, unlabelled scenery tiles for the playable district. Origin is the entrance."""
import math

def draw_tile(d,place,kind,x,y,size):
    k=size/300
    def pt(a,b):return (round(x+a*k),round(y+b*k))
    def box(a,b,c,e):return (*pt(a,b),*pt(c,e))
    def poly(color,*p):d.polygon([pt(*v) for v in p],color)
    def rect(a,b,c,e,color,r=0):
        d.rounded_rectangle(box(a,b,c,e),round(r*k),color)
    def path(color,w,*p):d.line([pt(*v) for v in p],color,max(1,round(w*k)),joint='curve')
    d.ellipse(box(-143,-134,154,24),'#9a977b')
    d.ellipse(box(-148,-149,147,14),'#fff0c6')
    if kind in ('garden','lake','square','bell'):
        d.ellipse(box(-138,-142,137,5),'#8ec769')
        d.ellipse(box(-103,-120,103,-14),outline='#ffecb7',width=round(13*k))
        path('#ffecb7',14,(-126,-68),(126,-68))
        path('#ffecb7',16,(0,1),(0,-135))
        if kind in ('lake','square'):
            r=75 if kind=='lake' else 44
            d.ellipse(box(-r,-101,r,-34),'#f9f2d8')
            d.ellipse(box(5-r,-95,r-5,-39),'#43b9ca')
            for a in [-24,0,24]:
                path('#bcfbfa',5,(a-10,-64),(a+6,-64))
            if kind=='square':
                for a in [-24,24]:path('white',5,(a,-65),(a,-93),(0,-115),(0,-62))
        else:
            rect(-47,-108,47,-44,'#83462b')
            for a in [-42,-14,14,42]:rect(a,-105,a+6,-49,'#ffcb88')
            if kind=='bell':rect(-15,-96,15,-56,'#ffb434',10)
            for b in (0,-34):
                poly('#173a4c',(-69,-115+b),(-27,-136+b),(0,-154+b),(30,-136+b),(69,-115+b),(0,-94+b))
                path('#45a599',7,(-67,-116+b),(0,-98+b),(67,-116+b))
        for j in range(14):
            a=j*math.pi/7
            if abs(math.cos(a))<.52 and math.sin(a)>0:continue
            place('tree.'+str([0,1,2,4,1][j%5]),*pt(123*math.cos(a),-66+58*math.sin(a)),round(k*(54+j%3*9)))
    elif kind=='market':
        for row in [0,1]:
            for col in range(4):
                a=-122+col*62;b=-111+row*68
                color=['#e6533e','#ed9526','#148e8b','#dc4d35'][(col+row)%4]
                rect(a,b,a+57,b+40,'#703e34',4)
                rect(a+6,b+10,a+51,b+34,'#ffcc69')
                for t in range(6):
                    u=a+t*10
                    rect(u,b-19,u+10,b+14,color if t%2==0 else '#fff4db',3)
                path('#813a29',4,(a,b+15),(a+60,b+15))
    else:
        stone='#b45339' if kind=='church' else '#f6dbac'
        rect(-96,-151,96,-16,stone,5)
        poly('#283d52',(-106,-145),(-81,-189),(69,-189),(105,-145))
        for a in range(-80,81,32):
            rect(a-7,-119,a+7,-50,'#284758',7)
            rect(a-2,-108,a+2,-58,'#84cddb')
        for a in ([-63,63] if kind=='church' else [0]):
            rect(a-25,-189,a+25,-23,stone)
            rect(a-11,-160,a+11,-119,'#274861',8)
            poly('#244157',(a-32,-181),(a,-258),(a+31,-181))
            poly('#407484',(a-32,-181),(a,-258),(a,-181))
            path('#fff6c9',6,(a,-248),(a,-280))
            path('#fff6c9',6,(a-10,-270),(a+10,-270))
        rect(-18,-75,18,-16,'#653626',14)
        for a in [-107,107]:place('tree.1',*pt(a,-20),round(55*k))
