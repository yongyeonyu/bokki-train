-- Run with Lua from the output directory. These are mock APIs, not game tests.
script={}
dofile("DaeguRoads/roads.lua")
local name,dialog,roads,buildings,sandbox,water,width="other",nil,0,0,true,false,256
City={getName=function() return name end, isSandbox=function() return sandbox end,
 countBuildings=function() return buildings end,countRoads=function() return roads end,
 getWidth=function() return width end,getHeight=function() return width end}
GUI={createDialog=function(t) dialog=t end}
Draft={getDraft=function(id) assert(id=="$road01"); return id end}
Tile={isWater=function()return water end,getBuildingDraft=function()end,getZoneDraft=function()end}
Builder={buildRoad=function(d,x,y,u,v)
 assert(d=="$road01" and x>=0 and y>=0 and u<width and v<width)
 assert((x==u and y<v) or (y==v and x<u))
 roads=roads+1
 return true
end}
local function enter()
 dialog=nil
 script:enterCity()
 script:update()
end
enter();assert(not dialog)
for _,s in ipairs({"DaeguJung","DaeguCity"}) do
 name=s;roads=0
 sandbox=false;enter();assert(not dialog);sandbox=true
 buildings=1;enter();assert(not dialog);buildings=0
 width=128;enter();assert(#dialog.actions==1);width=256
 enter();assert(roads==0);script:leaveCity()
 water=true;enter();dialog.actions[2].onClick();script:update();assert(roads==0);water=false
 enter();dialog.actions[2].onClick()
 for i=1,3000 do script:update() end
 assert(roads>0 and #dialog.actions==1)
 print("PASS",name,roads)
 enter();assert(not dialog)
 script:leaveCity()
end
