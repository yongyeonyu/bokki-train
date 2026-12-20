-- Daegu roads. Data © OpenStreetMap contributors, ODbL 1.0.
-- New, empty sandbox only. No tile deletion or automatic city saving.
local maps = MAP_DATA
local pending, job
local function notice(msg)
  GUI.createDialog{title="대구 도로 지도",text=msg,closeable=true,
    actions={{text="닫기",autoClose=true}}}
end
local function empty(name)
  return City.getName()==name and City.isSandbox() and City.countBuildings()==0 and City.countRoads()==0
end
function script:enterCity()
  job=nil
  pending=maps[City.getName()]
end
function script:leaveCity()
  pending=nil
  job=nil
end
local function begin(m)
  if not empty(m.name) then return end
  local draft=Draft.getDraft('$road01')
  if not draft then notice("기본 도로를 찾지 못했습니다.") return end
  local x=math.floor((City.getWidth()-m.size)/2)
  local y=math.floor((City.getHeight()-m.size)/2)
  if x<0 or y<0 then notice("더 큰 지도가 필요합니다.") return end
  job={map=m,draft=draft,x=x,y=y,index=1,ok=0,miss=0,check=true}
end
function script:update()
  if pending then
    local m=pending
    pending=nil
    if not empty(m.name) then return end
    if City.getWidth()<m.size or City.getHeight()<m.size then
      notice(m.size.." × "..m.size.." 이상인 빈 평지에서 시작하세요.")
      return
    end
    GUI.createDialog{title=m.title,text="새 평지 전용입니다. 도로 "..#m.lines.."구간을 건설할까요? 기존 도시에서는 취소하세요.",
      pause=true,closeable=true,actions={{text="취소",autoClose=true},
      {text="도로 건설",autoClose=true,onClick=function() begin(m) end}}}
    return
  end
  local q=job
  if not q then return end
  if City.getName()~=q.map.name or not City.isSandbox() then job=nil return end
  for k=1,12 do
    local r=q.map.lines[q.index]
    if not r then
      if q.check then
        if not empty(q.map.name) then job=nil return end
        q.index=1
        q.check=false
        return
      end
      job=nil
      notice("도로 건설 성공 "..q.ok.."구간 · 실패 "..q.miss.."구간")
      return
    end
    local x,y,u,v=q.x+r[1],q.y+r[2],q.x+r[3],q.y+r[4]
    if q.check then
      for a=x,u do for b=y,v do
        if Tile.isWater(a,b) or Tile.getZoneDraft(a,b) or Tile.getBuildingDraft(a,b) then
          job=nil
          notice("경로에 물이나 기존 시설이 있어 건설을 시작하지 않았습니다.")
          return
        end
      end end
    else
      if Builder.buildRoad(q.draft,x,y,u,v) then q.ok=q.ok+1 else q.miss=q.miss+1 end
    end
    q.index=q.index+1
  end
end
