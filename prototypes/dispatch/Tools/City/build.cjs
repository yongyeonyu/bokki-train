// Generate an editable north-up staggered map. Never overwrite a hand-edited file.
const fs=require('fs'),path=require('path'),{Resvg}=require('@resvg/resvg-js')
const d=require('../../Sources/JungGu.json'),out=process.argv[2]||'draft'
if(fs.existsSync(path.join(out,'JungGu.tmj')))throw Error('Choose a new output directory')
fs.mkdirSync(out,{recursive:true})
const write=(name,data)=>fs.writeFileSync(path.join(out,name),data)
const w=31,h=67,n=w*h,origin=[280,340],names=['중부경찰서','대구역','교동','동성로','동인동','옥분이네','반월당']
const project=([x,y])=>[(x-origin[0])*1.2,(y-origin[1])*1.2]
const pos=i=>[96*(i%w)+48+48*(Math.floor(i/w)%2),24*Math.floor(i/w)+24]
const ids=Array.from({length:n},(_,i)=>i)
const nearest=([x,y])=>{
 let best=-1,dist=Infinity
 for(let row=Math.round(y/24)-2;row<=Math.round(y/24);row++){
  const col=Math.round((x-48-row%2*48)/96)
  if(row<0||row>=h||col<0||col>=w)continue
  const i=row*w+col,[a,b]=pos(i),e=Math.abs(a-x)+2*Math.abs(b-y)
  if(e<dist){dist=e;best=i}
 }
 return dist<80?best:-1
}
const road=ids.map(()=>0),rail=new Set(),centers=d.nodes.map(p=>nearest(project(p)))
const dirs=[[48,24],[-48,24],[-48,-24],[48,-24]]
function connect(a,b){
 if(a===b||a<0||b<0)return
 const [x,y]=pos(a),[u,v]=pos(b)
 const k=dirs.findIndex(([dx,dy])=>x+dx===u&&y+dy===v)
 if(k<0){const m=nearest([(x+u)/2+(x===u?10:0),(y+v)/2+(y===v?5:0)])
 if(m>=0&&m!==a&&m!==b){connect(a,m);connect(m,b)}
 return}
 road[a]|=1<<k;road[b]|=1<<((k+2)%4)
}
function paint(points,brush){
 let last=-1
 for(let j=1;j<points.length;j++){
  const [x,y]=project(points[j-1]),[u,v]=project(points[j]),steps=Math.ceil(Math.hypot(x-u,y-v)/7)
  for(let k=0;k<=steps;k++){
   let i=nearest([x+(u-x)*k/steps,y+(v-y)*k/steps])
   if(i>=0&&last!==i)brush(i,last)
   last=i
  }
 }
}
d.main.forEach(p=>paint(p,connect))
d.rail.forEach(p=>paint(p,i=>rail.add(i)))
d.segments.forEach(s=>paint(s.points,connect))
const density=ids.map(()=>0),green=new Set()
for(const b of d.blocks){const c=nearest(project(b.reduce(([x,y],[a,z])=>[x+a/b.length,y+z/b.length],[0,0])));if(c>=0)density[c]++}
for(const park of d.parks){const ps=park.map(project);for(const i of ids){
 const [x,y]=pos(i);let inside=false
 for(let j=0,k=ps.length-1;j<ps.length;k=j++){
 const [a,b]=ps[j],[u,v]=ps[k]
 if((b>y)!=(v>y)&&x<(u-a)*(y-b)/(v-b)+a)inside=!inside
 }if(inside)green.add(i)
}}
const tiles=[],poly=(pts,c)=>'<polygon points="'+pts+'" fill="'+c+'"/>'
const diamond=c=>poly('0,104 48,80 96,104 48,128',c)
function line(x,y,a,b,c,t){return '<path d="M'+x+' '+y+'L'+a+' '+b+'" stroke="'+c+'" stroke-width="'+t+'" stroke-linecap="round"/>'}
function box(x,y,r,h,top,left,right){
 return poly([[x-r,y],[x,y+r/2],[x,y+r/2-h],[x-r,y-h]].join(' '),left)+poly([[x+r,y],[x,y+r/2],[x,y+r/2-h],[x+r,y-h]].join(' '),right)+poly([[x-r,y-h],[x,y-r/2-h],[x+r,y-h],[x,y+r/2-h]].join(' '),top)
}
function tile(name,s){tiles.push({name,s});return tiles.length}
const ground=tile('보도',diamond('#d8d6c4')),grass=tile('녹지',diamond('#98c488'))
const tree=tile('가로수',[[46,96],[70,106],[29,109]].map(([x,y])=>box(x,y,3,9,'#705746','#705746','#654a39')+box(x,y-11,10,11,'#72b476','#529564','#337459')).join(''))
const roads=[0]
for(let m=1;m<16;m++){
 let s=diamond('#c7c9ba')
 for(const [c,t] of [['#f9f3df',31],['#667987',26],['#eadaab',1.2]])
 dirs.forEach(([x,y],k)=>{if(m&(1<<k))s+=line(48,104,48+x/2,104+y/2,c,t)})
 roads.push(tile('도로 '+m,s))
}
const tracks=tile('철도',diamond('#c0bba9')+[-4,4].map(t=>line(8,104+t,88,104+t,'#756f6c',3)).join(''))
const builds=[]
for(let i=0;i<8;i++){
 const r=26+(i%3)*3,H=13+Math.floor(i/2)*11
 let s=box(48,105,r,H,['#f6ead2','#cfdfdf','#ed9874','#a2b8c4'][i%4],i%2?'#d2dde0':'#f4ddbc',i%2?'#89a2b0':'#b49483')
 for(let j=6;j<H;j+=10)for(let k=5;k<r-2;k+=7)for(let sign of [-1,1])s+=line(48+sign*k,105+r/2-k/2-j,48+sign*k,102+r/2-k/2-j,'#52697a',3.5)
 s+=box(50,105-H,8,5,'#e2e7de','#aab8b6','#84999e')
 builds.push(tile('시가지 '+(i+1),s))
}
const markers=names.map((name,i)=>{
 const c=i===0?'#1556a4':i===2?'#c7384a':'#173e49'
 return tile(name,box(48,104,24,19,'#ffdb84','#d59244','#a65a39')+box(48,86,19,8,c,c,c))
})
const rows=Math.ceil(tiles.length/8)
const svg='<svg xmlns="http://www.w3.org/2000/svg" width="768" height="'+rows*128+'">'+tiles.map(({s},i)=>'<g transform="translate('+96*(i%8)+' '+128*Math.floor(i/8)+')">'+s+'</g>').join('')+'</svg>'
write('City.png',new Resvg(svg).render().asPng())
const layers=[]
function overlay(name,file,content){
 const art='<svg xmlns="http://www.w3.org/2000/svg" width="3024" height="1632">'+content+'</svg>'
 write(file,new Resvg(art).render().asPng())
 layers.push({type:'imagelayer',name,image:file,locked:true})
}
function streets(lines,color,width){
 return '<path d="'+lines.map(points=>'M'+points.map(p=>project(p).join(',')).join('L')).join(' ')+'" fill="none" stroke="'+color+'" stroke-width="'+width+'" stroke-linecap="round" stroke-linejoin="round"/>'
}
const links=d.segments.map(s=>s.points)
function layer(name,fn,locked=false){layers.push({type:'tilelayer',name,width:w,height:h,data:ids.map(fn),locked})}
function objects(name,color,objects,visible=true){layers.push({type:'objectgroup',name,color,objects,locked:true,visible,draworder:'index'})}
const hash=i=>(Math.imul(i+97,2654435761)>>>0)%977
overlay('00  바탕','Base.png','<rect width="3024" height="1632" fill="#d8d6c4"/>')
layer('01  지면' ,i=>green.has(i)?grass:ground)
overlay('02  실제 가로망','Streets.png',streets(d.local,'#f8f2df',6)+streets(d.rail,'#9d938c',4)+streets(d.main,'#fff6da',24)+streets(d.main,'#8b9c9f',18)+streets(d.main,'#fcf2ce',2)+streets(links,'#fff2bd',32)+streets(links,'#1b4959',24)+streets(links,'#6adcc9',5))
layer('03  대체 도로 타일',i=>roads[road[i]]||(rail.has(i)?tracks:0))
layers.at(-1).visible=false
layer('04  건물과 나무',i=>road[i]||rail.has(i)||centers.includes(i)?0:green.has(i)?tree:density[i]?builds[hash(i)%Math.min(density[i]+3,8)]:hash(i)%6===0?tree:0)
let id=1
objects('05  거점 건물','#163348',d.nodes.map((p,i)=>{let [x,y]=project(p);return {id:id++,name:names[i],gid:markers[i],x:x-48,y:y+24,width:96,height:128}}))
objects('06  실제 이동 경로','#00aaba',d.segments.map(({a,b,points})=>{
 const [x,y]=project(points[0]);return {id:id++,name:names[a]+' – '+names[b],x,y,polyline:points.map(p=>{const [u,v]=project(p);return {x:u-x,y:v-y}}),properties:[{name:'a',type:'int',value:a},{name:'b',type:'int',value:b}]}
}))
layers.at(-1).visible=false
objects('07  실제 거점 좌표','#d83c52',d.nodes.map((p,i)=>{let [x,y]=project(p);return {id:id++,name:names[i],point:true,x,y,properties:[{name:'node',type:'int',value:i}]}}),false)
objects('08  지명','#163348',centers.map((i,k)=>{let [x,y]=project(d.nodes[k]);return {id:id++,name:names[k],x:x-78,y:y-69,width:156,height:32,text:{text:names[k],pixelsize:22,bold:true,color:'#142e48',fontfamily:'Apple SD Gothic Neo',halign:'center'}}}))
layers.at(-1).visible=false
overlay('09  거점 간판','Labels.png',centers.map((i,k)=>{
 const [x,y]=project(d.nodes[k]),width=k===0?232:k===5?188:148,c=k===0?'#1254ab':k===2?'#bb3540':'#173e49'
 return '<g transform="translate('+x+','+y+')"><rect x="'+(-width/2)+'" y="-114" width="'+width+'" height="62" rx="17" fill="'+c+'" stroke="#fffced" stroke-width="4"/><path d="M-10 -54L0 -40L10 -54" fill="'+c+'"/><text x="0" y="-71" fill="white" font-family="Apple SD Gothic Neo" font-size="36" font-weight="bold" text-anchor="middle">'+names[k]+'</text></g>'
}).join(''))
const map={type:'map',version:'1.10',orientation:'staggered',staggeraxis:'y',staggerindex:'odd',renderorder:'right-down',width:w,height:h,tilewidth:96,tileheight:48,infinite:false,backgroundcolor:'#bcd0cb',nextlayerid:layers.length+1,nextobjectid:id,layers:layers.map((l,i)=>({id:i+1,visible:true,opacity:1,x:0,y:0,...l})),tilesets:[{firstgid:1,name:'중구',columns:8,tilewidth:96,tileheight:128,tilecount:tiles.length,image:'City.png',imagewidth:768,imageheight:rows*128,margin:0,spacing:0,tiles:tiles.map(({name},id)=>({id,type:name}))}],properties:[{name:'credit',type:'string',value:d.credit}]}
write('JungGu.tmj',JSON.stringify(map))
