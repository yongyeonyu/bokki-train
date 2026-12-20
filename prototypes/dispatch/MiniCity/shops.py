from PIL import Image as I, ImageDraw, ImageFont
import math
S=3
navy='#203e56'; cream='#fff7dc'
def font(n):return ImageFont.truetype('/System/Library/Fonts/AppleSDGothicNeo.ttc',int(n*S),index=6)
def label(x,y,t,n,c):g.text((x*S,y*S),t,font=font(n),anchor='mm',fill=c)
def rect(x,y,u,v,c,r=0):g.rounded_rectangle(tuple(round(k*S) for k in (x,y,u,v)),int(r*S),c)
def oval(x,y,u,v,c):g.ellipse(tuple(k*S for k in (x,y,u,v)),c)
def poly(c,*p):g.polygon([k*S for k in p],c)
def line(c,w,*p):g.line([k*S for k in p],c,w*S,joint='curve')
def block(x,y,u,v,c,roof,side,h=17):
 poly(side,u,y,u+h,y-h*.56,u+h,v-h*.56,u,v)
 poly(roof,x,y,x+h,y-h*.56,u+h,y-h*.56,u,y)
 rect(x,y,u,v,c)
def glass(x,y,w,h):
 rect(x,y,x+w,y+h,navy,1)
 rect(x+2,y+2,x+w-2,y+h-2,'#62b6cf')
 poly('#b3e6e5',x+2,y+2,x+w-2,y+2,x+2,y+h*.7)
def shrub(x,y):
 rect(x-6,y-7,x+6,y+2,'#c9714c',2);oval(x-9,y-22,x+9,y-5,'#298669');oval(x-8,y-23,x+5,y-10,'#9bd45e')
def shop(k):
 global g
 a=I.new('RGBA',(240*S,220*S));g=ImageDraw.Draw(a)
 oval(14,177,237,213,(62,48,36,66))
 if k==0:
  block(21,108,193,194,cream,'#b1e9ea','#25898d',27)
  for x in (28,65,101,128,157):glass(x,132,34 if x<100 else 26,58 if x==101 else 48)
  for y,c in [(149,'#ffd34c'),(161,'#f58c69'),(173,'#96dc87')]:
   for x in [31,68,131,159]:rect(x,y,x+20,y+4,c)
  block(14,98,198,129,'#067f86','#abf3cc','#09596c',28)
  rect(14,122,198,128,'#ffcc45');label(92,110,'하루 마트',18,'white')
  rect(157,62,164,99,navy);rect(138,49,183,93,cream,10);rect(141,52,180,90,'#ffb62c',9);label(161,71,'24',26,navy)
  rect(8,160,28,194,'#ffcc51',3);label(18,172,'₩',13,navy)
 elif k==1:
  block(49,81,164,194,'#dc885a','#ffd99a','#9e503a',26)
  for x in (57,91,125):
   oval(x,86,x+26,116,navy);glass(x,100,26,20)
  poly('#663f38',35,82,106,36,179,82);poly('#a75636',106,36,133,24,202,69,179,82)
  line('#ffe3a3',5,36,82,106,36,179,82)
  oval(115,53,137,70,cream);oval(118,56,133,67,'#693932');rect(88,49,120,72,cream,9);oval(89,48,119,55,'#6f4439')
  for x in (98,108):line('white',3,x,43,x-3,37,x,30)
  glass(57,139,56,45);glass(123,139,31,55)
  for i in range(10):
   x=41+i*13;c=cream if i%2 else '#167761'
   rect(x,120,x+13,145,c,4)
  shrub(44,193);shrub(164,194)
  rect(188,168,193,196,navy);oval(170,160,211,174,'#ffcb7d')
  line(navy,2,190,166,190,128);poly('#f47c5c',154,141,190,121,225,141)
 elif k==2:
  block(32,121,190,193,'#a4442e','#df9054','#703639')
  for x in (42,78,113,149):
   glass(x,147,29,44)
   for j in range(3):rect(x+5+j*8,148,x+7+j*8,190,'#77402a')
  for y,w in [(122,104),(94,75)]:
   poly('#28445a',110-w,y-10,110-w*.7,y-8,110-w*.45,y-32,110+w*.45,y-32,110+w*.7,y-8,110+w,y-10,110+w-12,y+4,122-w,y+4)
   line('#61949b',4,110-w,y-10,110-w*.7,y-8,110-w*.45,y-32,110+w*.45,y-32,110+w*.7,y-8,110+w,y-10)
  rect(68,113,150,140,'#ffce72',4);label(109,127,'손국수',19,'#813426')
  for x in (30,188):
   rect(x-2,123,x+2,166,navy);oval(x-11,132,x+11,159,'#ef4239');rect(x-4,136,x,153,'#ff9464',2)
  oval(86,48,131,75,cream);rect(85,46,132,53,'#f8593b',2)
  for x in (98,108,118):line('white',4,x,41,x-4,33,x,26)
 elif k==3:
  block(36,92,183,190,'#3e668a','#ebdcaa','#214267',25)
  for y in (184,191,198):rect(25-(y-184),y,193+(y-184),y+6,cream)
  glass(91,133,35,50)
  for x in [41,72,137,168]:
   rect(x,101,x+12,183,'#ffe5ac');rect(x,104,x+6,180,'white');rect(x-4,175,x+16,184,cream);rect(x-4,101,x+16,110,cream)
  rect(21,84,200,104,'#184f87');label(110,95,'은   행',16,cream)
  poly(cream,13,85,110,29,206,85);poly('#25659c',33,79,110,38,185,79)
  oval(87,39,132,84,'#f6a42f');oval(91,43,128,80,'#ffe37b');label(110,62,'₩',27,'#a35b21')
  shrub(23,190);shrub(195,190)
 else:
  for x,y,u in [(13,96,82),(146,76,209),(64,35,157)]:
   block(x,y,u,191,'#fcffef','#cce9f1','#79adc1')
   for j in range(y+13,168,23):
    for i in range(x+6,u-12,17):glass(i,j,13,14)
  rect(89,41,131,84,'#129b99',9);rect(105,48,115,77,'white');rect(95,58,125,68,'white')
  glass(83,159,55,37);block(50,143,166,165,'#087784','#90d9ce','#165a74',12);label(108,154,'응급실',16,'white')
  rect(146,169,219,198,'white',7);rect(146,183,219,189,'#ec674e');glass(196,172,18,12)
  for x in (162,204):oval(x-7,190,x+7,204,navy)
  rect(174,165,189,170,'#f95745',2)
 return a
rows={r.split()[0]:r.split() for r in open('places.txt')}
keys=['convenience','cafe','restaurant','bank','hospital']
names=['편의점','카페','식당','은행','병원']
colors=['#057c83','#995738','#c9412d','#185794','#00796c']
def render(im):
 global g
 board=I.new('RGB',(1590,510),'#fff6df');g=ImageDraw.Draw(board)
 label(265,17,'대구 중구    /    거리에서 만나는 다섯 곳',19,navy)
 for k,key in enumerate(keys):
  r=rows[key];x,y=map(int,r[1:3]);a=shop(k)
  a.save(key+'.png')
  w=[286,270,298,292,355][k]
  b=a.resize((w,round(w*220/240)),I.Resampling.LANCZOS)
  im.paste(b,(x-w//2,y-round(w*197/240)),b)
  g=ImageDraw.Draw(im);u=x/3;v=y/3
  rect(u-32,v+2,u+32,v+24,cream,10);rect(u-31,v+3,u+31,v+23,colors[k],9);label(u,v+13,names[k],13,'white')
  thumb=a.resize((300,275),I.Resampling.LANCZOS)
  board.paste(thumb,(9+318*k,83),thumb)
  g=ImageDraw.Draw(board);u=53+106*k
  rect(u-22,123,u+22,136,colors[k],6);label(u,129.5,names[k],8,'white')
  label(u,146,['이마트24','베네인 카페','약전골목 원조국수','KB국민은행','경북대학교병원'][k],8,navy)
 label(265,163,'OpenStreetMap  ·  중구 등록 위치 기준     /     게임용 창작 외관',6,'#546d73')
 board.save('five.png')
