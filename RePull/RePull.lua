local _,R=...
local function initialize()
R.loadLocale()
local L=R.L
-- Record independently of whether a replay has been exported yet.
if not R.liveWatcher and LoggingCombat and IsInInstance then
 R.liveWatcher=true
 local watcher=CreateFrame("Frame")
 local function advanced()
  local get=C_CVar and C_CVar.GetCVar or GetCVar
  local set=C_CVar and C_CVar.SetCVar or SetCVar
  if not get then return false end
  if get("advancedCombatLogging")~="1" and set then set("advancedCombatLogging","1") end
  return get("advancedCombatLogging")=="1"
 end
 local function update(_,event)
  local loaded=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
  if loaded and (loaded("RePull") or loaded("!ArchonLogger") or loaded("ArchonLogger")) then
   RePullStartedLog=nil
   return
  end
  local inside,kind=IsInInstance()
  local raid=inside and kind=="raid"
  if raid or event=="PLAYER_ENTERING_WORLD" then
   local ok,enabled=pcall(advanced)
   if not ok or not enabled then print(L.ADVANCED_FAILED) end
  end
  if raid then
   if not LoggingCombat() then
    LoggingCombat(true)
    RePullStartedLog=LoggingCombat() and true or nil
    print(RePullStartedLog and L.LOG_STARTED or L.LOG_FAILED)
   end
  elseif RePullStartedLog then
   if LoggingCombat() then LoggingCombat(false) end
   RePullStartedLog=nil
  end
 end
 watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
 watcher:RegisterEvent("ZONE_CHANGED_NEW_AREA")
 watcher:SetScript("OnEvent",update)
end

local eventText=R.eventText
local D=R.data
if not D then
 SLASH_REPULL1="/RR"
 SLASH_REPULL2="/repull"
 SlashCmdList.REPULL=function(msg)
  if R.languageCommand(msg) then return end
  if R.openFirst and R.openFirst(msg) then return end
  print("|cff51ecd0RePull|r  "..L.SYNC_EMPTY)
 end
 return
end
local F=CreateFrame("Frame","RePullWindow",UIParent)
F:SetSize(982,676) F:SetPoint("CENTER") F:SetFrameStrata("DIALOG")
F:SetScale(math.min(1,UIParent:GetWidth()/1010,UIParent:GetHeight()/704))
F:SetClampedToScreen(true) F:SetMovable(true) F:EnableMouse(true) F:RegisterForDrag("LeftButton")
F:SetScript("OnDragStart",F.StartMoving) F:SetScript("OnDragStop",F.StopMovingOrSizing)
table.insert(UISpecialFrames,"RePullWindow")
local function place(o,x,y,w,h)
 o:ClearAllPoints() o:SetPoint("TOPLEFT",x,-y) o:SetSize(w,h) return o
end
local function box(p,x,y,w,h,r,g,b,a)
 local o=place(p:CreateTexture(nil,"BACKGROUND"),x,y,w,h) o:SetColorTexture(r,g,b,a or 1) return o
end
R.fonts={items={},size=100,index=1,choices={{"기본 글꼴",false}}}
function R.fonts.style(o,a)
 local cfg=R.fonts
 local path=cfg.choices[cfg.index][2] or a[1]
 local size=math.max(8,math.floor(a[2]*cfg.size/100+.5))
 if not o:SetFont(path,size,a[3]) then o:SetFont(a[1],size,a[3]) end
 o.rtWidth=nil
end
function R.fonts.track(o)
 local path,size,flags=o:GetFont()
 if path and size then
  local a={path,size,flags or ""}
  R.fonts.items[o]=a
  if R.fonts.index~=1 or R.fonts.size~=100 then R.fonts.style(o,a) end
 end
end
local function label(p,x,y,w,h,text,font)
 local o=place(p:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight"),x,y,w,h)
 o:SetJustifyH("LEFT") o:SetWordWrap(false) o:SetText(text or "") R.fonts.track(o) return o
end
-- Use the client icon set and the same circular rim as the encounter pins.
local skin={icons={"Ability_Tracking","INV_Misc_PocketWatch_01","Ability_Rogue_FeignDeath","INV_Scroll_03","INV_Misc_Head_Dragon_01","Ability_DualWield"}}
skin.callbacks={}
function skin.watch(fn)
 skin.callbacks[#skin.callbacks+1]=fn
 fn(skin.modern)
end
function skin.classicOnly(o)
 skin.watch(function(modern) o:SetShown(not modern) end)
 return o
end
function skin.tint(o,r,g,b,x,y,z)
 skin.watch(function(modern)
  if modern then o:SetColorTexture(x,y,z,1) else o:SetColorTexture(r,g,b,1) end
 end)
 return o
end
function skin.apply(modern)
 skin.modern=modern==true
 for _,fn in ipairs(skin.callbacks) do fn(skin.modern) end

end
skin.logo="Interface\\AddOns\\RePull\\RePullIcon"
function skin.icon(p,key,x,y,size)
 local o=place(p:CreateTexture(nil,"ARTWORK"),x,y,size,size)
 if key==skin.logo then o:SetTexture(key) return o end
 o:SetTexture("Interface\\Icons\\"..key)
 o:SetTexCoord(.07,.93,.07,.93)
 return o
end
function skin.round(p,x,y,w,h,r,red,green,blue,level)
 local xs,ys,uv={0,r,w-r,w},{0,r,h-r,h},{0,.375,.625,1}
 for i=1,3 do for j=1,3 do
  local o=place(p:CreateTexture(nil,"BORDER"),x+xs[i],y+ys[j],xs[i+1]-xs[i],ys[j+1]-ys[j])
  o:SetTexture("Interface\\AddOns\\RePull\\RPSoft")
  o:SetTexCoord(uv[i],uv[i+1],uv[j],uv[j+1])
  o:SetVertexColor(red,green,blue)
  o:SetDrawLayer("BORDER",level or 0)
  skin.classicOnly(o)
 end end
end
function skin.panel(p,x,y,w,h)
 skin.round(p,x,y,w,h,10,.19,.165,.125,-6)
 skin.round(p,x+1,y+1,w-2,h-2,9,.052,.048,.042,-5)
end
function skin.decorate(b,w,h,key,tabButton)
 b.rtStyled=true b.isNav=tabButton==true b.rtActive=false
 b.glint=box(b,3,h-2,w-6,2,.2,.93,.8)
 b.glint:SetDrawLayer("ARTWORK") b.glint:Hide()
 b.rtGlow=box(b,20,h-2,math.max(1,w-40),2,.87,.68,.34)
 b.rtGlow:SetDrawLayer("ARTWORK") b.rtGlow:Hide()
 if not tabButton then skin.round(b,1,1,w-2,h-2,6,.125,.111,.092,0) end
 if key then
  local art=skin.icon(b,key,7,(h-20)/2,20)
  skin.watch(function(m)
   art:SetShown(m)
   place(b.txt,m and 29 or 3,0,m and w-32 or w-6,h)
  end)
 end
 skin.watch(function(m)
  b.bg:SetShown(m==true)
  b.txt:SetTextColor(.93,.9,.84)
  b.txt:SetShadowOffset(0,0)
  b.glint:SetShown(m and b.rtActive)
  b.rtGlow:SetShown(not m and b.rtActive)
  if m then b.bg:SetColorTexture(.09,.147,.205,1) end
 end)
end
function skin.header()
 local bg=box(F,0,0,982,676,.024,.044,.072)
 local top=box(F,0,0,982,32,.044,.079,.114)
 skin.watch(function(m) bg:SetShown(m==true) top:SetShown(m==true) end)
 skin.panel(F,0,0,982,676)
 skin.round(F,1,1,980,33,9,.115,.098,.075,-4)
 local band=box(F,1,29,980,46,.073,.066,.057)
 band:SetDrawLayer("BORDER",-3) skin.classicOnly(band)
 local line=skin.tint(box(F,1,75,980,1,.17,.15,.12),.17,.15,.12,.12,.22,.28)
 line:SetDrawLayer("BORDER",1)
 local foot=skin.tint(box(F,18,622,946,1,.17,.15,.12),.17,.15,.12,.12,.22,.28)
 foot:SetDrawLayer("BORDER",1) skin.footer={foot}
 skin.title=place(CreateFrame("Frame",nil,F),0,0,982,30)
 skin.title:SetFrameLevel(F:GetFrameLevel()+4) skin.title:EnableMouse(false)
 skin.icon(skin.title,skin.logo,14,4,24)
 local brand=label(skin.title,44,4,80,24,"RePull","GameFontNormalLarge")
 local v=label(skin.title,128,4,82,24,"v0.9.13","GameFontHighlightSmall")
 v:SetTextColor(.64,.59,.51)
 skin.watch(function(m) brand:SetText(m and "|cff51ecd0RePull|r" or "|cfff1e9d9RePull|r") end)
end
local function button(p,x,y,w,h,s,fn)
 local b=place(CreateFrame("Button",nil,p),x,y,w,h)
 b.bg=box(b,0,0,w,h,.107,.112,.123)

 b.txt=label(b,3,0,w-6,h,s) b.txt:SetJustifyH("CENTER")
 if p==F and y==628 then skin.decorate(b,w,h) table.insert(skin.footer,b) end
 b:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
 b:SetScript("OnClick",fn) return b
end
local function active(b,on)
 if b.rtStyled==true then
  b.rtActive=not not on

  b.rtGlow:SetShown(not skin.modern and b.rtActive)
  b.glint:SetShown(skin.modern and b.rtActive)
  if skin.modern then
   if on then b.bg:SetColorTexture(.035,.285,.292,1) b.txt:SetTextColor(.76,1,.96)
   else b.bg:SetColorTexture(.09,.147,.205,1) b.txt:SetTextColor(.84,.91,.97) end
  elseif on then b.bg:SetColorTexture(.16,.135,.09,.8) b.txt:SetTextColor(1,.84,.42)
  else b.bg:SetColorTexture(.1,.1,.1,0) b.txt:SetTextColor(.73,.69,.61) end
 elseif skin.modern then
  if on then b.bg:SetColorTexture(.035,.28,.29,1)
  elseif b.altRow==true then b.bg:SetColorTexture(.055,.099,.147,1)
  else b.bg:SetColorTexture(.077,.13,.185,1) end
 elseif on then b.bg:SetColorTexture(.19,.154,.096,1)
 elseif b.altRow==true then b.bg:SetColorTexture(.075,.068,.057,1)
 else b.bg:SetColorTexture(.096,.086,.071,1) end
end
local function short(p)
 if p.boss then return p.name end
 if not p.displayName then
  local name=p.name
  local group,mode,region=name:match("^(.-)%-([%a]+)%-([%a][%a])$")
  if group and ({pvp=true,pve=true,rp=true,rppvp=true})[mode:lower()] and ({KR=true,US=true,EU=true,TW=true,CN=true,AU=true})[region:upper()] then name=group end
  p.displayName=name:gsub("%-"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
 end
 return p.displayName
end
local function fitName(font,name,width,picked)
 local color=picked and "|cffffdb78" or "|cffffffff"
 if font.rtName==name and font.rtWidth==width and font.rtColor==color and font:GetText()==font.rtText then return end
 local str=name
 font:SetWidth(0) font:SetText(str)
 local len=font:GetStringWidth()
 if len and len>width-3 then
  repeat
   str=str:gsub("[%z\1-\127\194-\244][\128-\191]*$","")
   font:SetText(str.."...")
  until #str==0 or font:GetStringWidth()<=width-3
  str=str.."..."
 end
 font:SetWidth(width) font:SetText(color..str.."|r")
 font.rtName=name font.rtWidth=width font.rtColor=color font.rtText=color..str.."|r"
end
local function cleanNames(data)
 if data.cleaned then return end
 data.cleaned=true
 data.columns={}
 for _,lines in ipairs({data.summary,data.deaths}) do
  for i,line in ipairs(lines) do
   for _,p in ipairs(data.people) do
    if not p.boss and p.name~=short(p) then
     local pat=p.name:gsub("([^%w])","%%%1")
     line=line:gsub(pat,function() return short(p) end)
    end
   end
   lines[i]=line
  end
 end
 local started=false
 for i,line in ipairs(data.summary) do
  if line:find("^캐릭터%s+/") then
   started=true data.columns[i]={L.PLAYER,L.DPS,L.EFFECTIVE_HPS,L.TAKEN,L.INTERRUPT,L.DISPEL,L.LOG_DEATHS,header=true}
  elseif started then
   local row={line:match("^%s*(.-)%s+([%d,]+)%s+([%d,]+)%s+([%d,]+)%s+([%d,]+)%s+([%d,]+)%s*$")}
   if row[6] then
    data.columns[i]=row
    row.head={L.PLAYER,L.DPS,L.EFFECTIVE_HPS,L.TAKEN,L.INTERRUPT,L.DISPEL,L.LOG_DEATHS}
    row.falls={}
    for _,p in ipairs(data.people) do
     if not p.boss and short(p)==row[1] then
      row.player=p
      for _,d in ipairs(data.falls or {}) do if d[2]==p.name then table.insert(row.falls,d) end end
      break
     end
    end
    row[7]=row.player and tostring(#row.falls) or "-"
   end
  end
 end
end
local function showColumns(b,cells)
 if b.cells then for _,f in ipairs(b.cells) do f:SetShown(cells~=nil) end end
 b.txt:SetShown(cells==nil)
 b.fullName=nil
 if b.cells and not cells then for _,v in pairs(b.metricFrames) do v:Hide() end end
 if not cells then return end
 if not b.cells then
  b.cells={}
  b.metricFrames={} local edges={10,280,383,510,653,746,833,920}
  for k=1,7 do
   local o=label(b,edges[k],0,edges[k+1]-edges[k]-10,23,"")
   if k>1 then o:SetJustifyH("RIGHT") end
   b.cells[k]=o
   if k>1 then
    local v=place(CreateFrame("Frame",nil,b),edges[k],0,edges[k+1]-edges[k],23)
    v.col=k v:EnableMouse(true)
    v:SetScript("OnEnter",R.metricTip)
    v:SetScript("OnLeave",function() GameTooltip:Hide() end)
    v:SetScript("OnHide",function(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    b.metricFrames[k]=v
   end
  end
 end
 for k=1,7 do
  local f=b.cells[k]
  if k>1 then
   local v=b.metricFrames[k]
   v.row=cells v:SetShown(cells.player~=nil)
  end
  if k==1 then fitName(f,cells[k],260,cells.header)
  else f:SetText((cells.header and "|cffffdb78" or "|cffffffff")..cells[k].."|r") end
 end
 b.fullName=not cells.header and cells[1] or nil
end

local function clock(t) return string.format("%02d:%04.1f",math.floor(t/60),t%60) end
local function index(a,t)
 local i,j=0,#a+1
 while j-i>1 do local m=math.floor((i+j)/2) if a[m][1]<=t then i=m else j=m end end
 return i
end
local function deathAt(p,time)
 if not p.died then return end
 local d=p.died[index(p.died,time)]
 if d and time<d.untilTime then return d end
end
local function pos(p,t)
 local death=deathAt(p,t)
 if death then
  local hold=death.anchor
  if hold then return hold[2],hold[3],0,hold[5],hold[6] end
  return
 end
 local a=p.points local i=index(a,t) local u,v=a[i],a[i+1]
 if not u then
  if v then return v[2],v[3],nil,nil,v[6],L.BEFORE_FIRST end
  return
 end
 local gap=v and v[1]-u[1] or 0
 local k=0
 -- Pull movement may be sampled only at the first ranged hit and first melee hit.
 -- Evaluate from replay time so scrubbing and playback follow the same path.
 local pull=p.boss and gap>2 and gap<=8 and v[1]<=12
 if pull then
  local dx,dy=v[2]-u[2],v[3]-u[3]
  pull=dx*dx+dy*dy<=(16*gap)^2 and (not p.ended or v[1]<=p.ended)
   and (u[2]~=0 or u[3]~=0) and (v[2]~=0 or v[3]~=0)
 end
 if gap>0 and (gap<=2 or pull) then
  k=(t-u[1])/gap
  if pull then
   -- Short ease at the endpoints only when starting or coming to rest.
   local prev,nextPoint=a[i-1],a[i+2]
   local function resting(q,r)
    return not q or (q[2]-r[2])^2+(q[3]-r[3])^2<.04
   end
   local ramp=.35/gap
   local left=resting(prev,u) and ramp or 0
   local right=resting(nextPoint,v) and ramp or 0
   local distance=1-(left+right)/2
   if k<left then k=k*k/(2*left*distance)
   elseif k>1-right then k=1-(1-k)^2/(2*right*distance)
   else k=(k-left/2)/distance end
  end
 elseif t-u[1]>4 then return u[2],u[3],u[4],u[5],u[6],L.LAST_POSITION end
 v=v or u
 return u[2]+(v[2]-u[2])*k,u[3]+(v[3]-u[3])*k,u[4],u[5],u[6]+((v[6]-u[6]+math.pi)%(2*math.pi)-math.pi)*k
end
local t,playing,rate,tab,sel,offset=0,false,1,1,1,0
-- Encounter-specific actor identities. Keep the exported unit numbers for DPS.
local function splitBosses(data)
 R.cleanSampleSwings(data)
 local idsByEvent=(R.extraIDs or {})[string.format("%d/%.2f",data.encounter or 0,data.duration)]
 if idsByEvent and not data.sample then
  for k,a in ipairs(data.other or {}) do
   local record=idsByEvent[k]
   local u=record and data.units and data.units[record[3]]
   if not a[5] and u and a[1]==record[1] and a[2]==record[2] and a[4]:match("^(.-) → ")==u.name then a[5]=record[3] end
  end
 end
 if data.splitDone then return end
 data.splitDone=true
 -- The Wild King is the encounter title. Combat events identify Valdrus by NPC ID.
 local wild=data.zone==2981 and data.encounter==3349
 if wild then
  for _,boss in ipairs(data.people) do
   if boss.boss then
    boss.portrait=boss.portrait or 136172
    if #boss.points>0 then return end
   end
  end
 end
 local ids=({
  [3349]={[250079]=136172},
  [3339]={[250081]=136165,[250080]=136166,[261790]=148997},
  [3340]={[257638]=140306,[250071]=140324},
  [3347]={[250082]=136168,[250083]=136169,[250084]=136171,[250085]=136170}
 })[data.encounter]
 if data.zone==3052 then
  if data.encounter==3485 then ids={[259905]=105317,[259906]=2834}
  elseif data.encounter==3489 then ids={[259902]=144154,[271308]=146609} end
 end
 if not ids or (data.zone~=2981 and data.zone~=3052) then return end
 local byName,byUnit,group,byNPC={},{},{},{}
 for k,u in ipairs(data.units or {}) do
  if ids[u.npc] then
   local p=byNPC[u.npc]
   if not p then
    p={name=u.name,boss=true,npc=u.npc,portrait=ids[u.npc],born=u.born,points={},hits={},casts={},auras={},guid="",unit=k}
    group[#group+1]=p byName[u.name]=p byNPC[u.npc]=p
   end
   byUnit[k]=p
   if #u.points>#p.points then p.points=u.points p.unit=k end
   for _,v in ipairs(p.points) do
    if not v[6] then p.noFacing=true v[6]=0 end
   end
  end
 end
 if #group==0 or (#group<2 and not wild) then return end
 local old
 for i=#data.people,1,-1 do
  if data.people[i].boss then old=table.remove(data.people,i) end
 end
 if wild and old then group[1].name=old.name end
 table.sort(group,function(a,b) return a.npc<b.npc end)
 for _,p in ipairs(group) do
  data.people[#data.people+1]=p p.number=#data.people
  if old and old.npc==p.npc and #old.points>0 then p.points=old.points p.noFacing=false end
 end
 local combined,other={},{}
 for _,a in ipairs(data.actions or {}) do
  local p=byUnit[a[5]] or old and (byNPC[old.npc] or byName[old.name]) or group[1]
  a.actor=p.number combined[#combined+1]=a
 end
 for _,a in ipairs(data.other or {}) do
  local src,detail=a[4]:match("^(.-) → (.*)$")
  local p=byUnit[a[5]] or byName[src]
  if p then a.actor=p.number a[4]=detail or a[4] combined[#combined+1]=a
  else other[#other+1]=a end
 end
 for k,a in ipairs(combined) do a.order=k end
 table.sort(combined,function(a,b) return a[1]<b[1] or a[1]==b[1] and a.order<b.order end)
 for _,a in ipairs(combined) do
  if a[3]:find("^시전 성공") then
   local list=data.people[a.actor].casts
   list[#list+1]={a[1],a[2],a[3]:gsub("^시전 성공%s+",""),a[4]}
  end
 end
 data.actions=combined data.other=other
end
-- In older exports the spirit buff itself is absent. Require a short, damage-free
-- second death with post-death activity and no resurrection between the two.
do
 local function spiritEnd(p,first,last,players)
  local a,b=first[1],last[1]
  if math.abs(b-a-15)>.5 or last[3]~="미확인" then return false end
  for _,v in ipairs(p.revives or {}) do
   if v[1]>=a-.01 and v[1]<b then return false end
  end
  for _,q in ipairs(players) do
   if not q.boss and q~=p then
    for _,v in ipairs(q.casts or {}) do
     if v[1]>=a-.01 and v[1]<b and (v[4]==p.name or v[4]==short(p)) and
        (v[2]==20748 or v[2]==20484 or v[3]=="환생" or v[3]=="Rebirth") then return false end
    end
   end
  end
  for _,v in ipairs(p.hits or {}) do
   if v[1]>a+.05 and v[1]<=b+.01 and v[2]>0 then return false end
  end
  for _,v in ipairs(p.casts or {}) do
   if v[1]>a+.1 and v[1]<b then return true end
  end
  local prior
  for _,v in ipairs(p.points or {}) do
   if v[1]<=a then prior=v[5]
   elseif v[1]>=b then break
   elseif prior and v[5]>0 and v[5]~=prior and v[4]==v[5] then return true end
  end
  return false
 end
 function R.mergeSpiritDeaths(data)
  if data.spiritChecked then return end
  data.spiritChecked=true
  local priests,prev,skip,kept={},{},{},{}
  for _,p in ipairs(data.people) do
   if not p.boss and p.class=="PRIEST" then priests[p.name]=p end
  end
  for i,d in ipairs(data.falls) do
   local p=priests[d[2]]
   if p and prev[p] and spiritEnd(p,prev[p],d,data.people) then
    prev[p].spiritUntil=d[1] prev[p]=nil skip[i]=true
   else
    if p then prev[p]=d end
    kept[#kept+1]=d
   end
  end
  if not next(skip) then return end
  data.falls=kept
  local lines,n={},0
  for _,line in ipairs(data.deaths or {}) do
   if line:find("^▶") then n=n+1 end
   if not skip[n] then lines[#lines+1]=line end
  end
  data.deaths=lines
  local summary=data.summary
  summary[1]=summary[1]:gsub("사망 %d+회","사망 "..#kept.."회")
  for i,line in ipairs(summary) do
   if line:find("^집중 사망") then
    local at,count=0,0
    for j,d in ipairs(kept) do
     local k=j+1
     while kept[k] and kept[k][1]<=d[1]+5 do k=k+1 end
     if k-j>count then at,count=d[1],k-j end
    end
    if count<2 then table.remove(summary,i)
    else summary[i]=string.format("집중 사망   %.1f초부터 5초간 %d회",at,count)..(line:match("회(.*)$") or "") end
    break
   end
  end
 end
end

R.mergeSpiritDeaths(D)
R.localizeFight(D)
splitBosses(D)

local people=D.people
local refresh,seek
local selected=false
local logIndex=R.initial or 1
local logs=R.logs or {}
function R.sortLive()
 local current=logs[logIndex]
 local order={}
 for i,item in ipairs(logs) do
  order[item]=i
  local m,d,y,start=(item.file or ""):match("WoWCombatLog%-(%d%d)(%d%d)(%d%d)_(%d%d%d%d%d%d)")
  local at=item.title:match("^(%d%d:%d%d:%d%d)")
  if y and at then
   y,m,d=2000+tonumber(y),tonumber(m),tonumber(d)
   if at:gsub(":","")<start then
    local days=({31,y%4==0 and 29 or 28,31,30,31,30,31,31,30,31,30,31})[m]
    d=d+1
    if days and d>days then d=1 m=m+1 end
    if m>12 then m=1 y=y+1 end
   end
   item.listTime=string.format("%04d-%02d-%02d  %s",y,m,d,at)
  end
 end
 table.sort(logs,function(a,b)
  if a.listTime==b.listTime then return order[a]<order[b] end
  return (a.listTime or "")>(b.listTime or "")
 end)
 for i,item in ipairs(logs) do
  if item==current then logIndex=i end
 end
end

R.sortLive()
local chooseLog
local function selectPerson(i) selected=not (selected and sel==i) sel=i refresh() end
skin.header()
function R.setDesign(modern)
 RePullDesign=modern and "modern" or "classic"
 skin.apply(modern)
 if refresh then refresh() end
end
R.design=button(F,550,39,68,30,"",function()
 GameTooltip:Hide() R.setDesign(not skin.modern)
end)
skin.decorate(R.design,68,30)
skin.watch(function(modern)
 R.design.txt:SetText(modern and L.MODERN or L.CLASSIC)
 if modern then
  R.design.bg:SetColorTexture(.04,.24,.26,1)
  R.design.txt:SetTextColor(.43,1,.9)
 else
  R.design.txt:SetTextColor(1,.84,.45)
 end
end)
R.design:SetScript("OnEnter",function(b)
 GameTooltip:SetOwner(b,"ANCHOR_BOTTOM")
 GameTooltip:SetText(L.DESIGN)
 GameTooltip:AddLine(string.format(L.SWITCH_DESIGN,skin.modern and L.CLASSIC or L.MODERN),1,1,1)
 GameTooltip:Show()
end)
R.design:SetScript("OnLeave",function() GameTooltip:Hide() end)
local headline=label(skin.title,279,4,424,23,R.encounterTitle(D.summary[1]:match("^(.-)  /")) or "RePull")
do
 local cfg=R.fonts
 local panel=place(CreateFrame("Frame",nil,F),424,73,270,253)
 panel:SetFrameLevel(F:GetFrameLevel()+70) panel:EnableMouse(true) panel:Hide()
 cfg.panel=panel
 box(panel,0,0,270,253,.055,.062,.073,1)
 skin.panel(panel,0,0,270,253)
 local function ctl(x,y,w,title,fn)
  local b=button(panel,x,y,w,26,title,fn)
  skin.decorate(b,w,26)
  return b
 end
 label(panel,12,6,210,25,L.SETTINGS or "설정")
 ctl(233,6,27,"X",function() panel:Hide() end)
 label(panel,12,40,75,26,L.FONT_SIZE or "글자 크기")
 label(panel,12,76,62,26,L.FONT_FACE or "글꼴")
 local size=label(panel,127,40,84,26,"100%")
 size:SetJustifyH("CENTER")
 function cfg.change(n,i)
  cfg.size=math.min(130,math.max(80,n))
  cfg.index=(i-1)%#cfg.choices+1
  RePullTextScale=cfg.size
  RePullFont=cfg.choices[cfg.index][2] or nil
  for o,a in pairs(cfg.items) do cfg.style(o,a) end
  fitName(cfg.selector.txt,cfg.choices[cfg.index][1],150,false)
  size:SetText(cfg.size.."%")
  if refresh and F:IsShown() then refresh() end
 end
 ctl(88,40,38,"-",function() cfg.change(cfg.size-5,cfg.index) end)
 ctl(218,40,40,"+",function() cfg.change(cfg.size+5,cfg.index) end)
 cfg.selector=ctl(78,76,180,"",function() end)
 label(cfg.selector,159,0,18,26,"▼")
 ctl(12,117,246,L.FONT_RESET or "글자 설정 초기화",function() cfg.change(100,1) end)
 label(panel,12,183,246,20,L.LANGUAGE)
 local function option(x,w,text,cmd,code)
  local selected=(RePullLanguage or "auto")==code
  local b=ctl(x,204,w,selected and "|cffffcf70"..text.."|r" or text,function() R.languageCommand(cmd) end)
  b:SetScript("OnEnter",function(self) GameTooltip:SetOwner(self,"ANCHOR_RIGHT") GameTooltip:SetText(L.RELOAD_HINT) GameTooltip:Show() end)
  b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  return b
 end
 cfg.auto=option(12,70,L.AUTO,"auto","auto")
 cfg.ko=option(86,76,R.activeLocale=="koKR" and "한국어" or "Korean","ko","koKR")
 cfg.en=option(166,92,"English","en","enUS")
 local open=button(F,624,39,70,30,L.SETTINGS or "설정",function()
  if not panel:IsShown() then cfg.load() R.groupLabel() end
  panel:SetShown(not panel:IsShown())
 end)
 skin.decorate(open,70,30)
 panel:SetFrameLevel(F:GetFrameLevel()+70)
 local list=place(CreateFrame("Frame",nil,panel),0,105,270,250)
 list:SetFrameLevel(panel:GetFrameLevel()+8)
 list:EnableMouse(true) list:EnableMouseWheel(true) list:Hide()
 box(list,0,0,270,250,.025,.028,.034)
 local rows,offset={},0
 local track=box(list,263,5,3,240,.16,.17,.18)
 local thumb=box(list,263,5,3,36,.88,.69,.34)
 thumb:SetDrawLayer("ARTWORK")
 local probe=panel:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 local function draw()
  local n=#cfg.choices
  offset=math.max(0,math.min(offset,n-10))
  for j,b in ipairs(rows) do
   local i=offset+j
   local entry=cfg.choices[i]
   b:SetShown(entry~=nil)
   if entry then
    b.choice=i
    fitName(b.txt,entry[1],150,i==cfg.index)
    local path=entry[2] or STANDARD_TEXT_FONT
    local ok,valid=pcall(b.sample.SetFont,b.sample,path,13,"")
    b.sample:SetText(ok and valid and L.FONT_SAMPLE or "-")
    active(b,i==cfg.index)
   end
  end
  track:SetShown(n>10) thumb:SetShown(n>10)
  local h=math.max(14,2400/math.max(n,10))
  place(thumb,263,5+(240-h)*offset/math.max(1,n-10),3,h)
 end
 for j=1,10 do
  local b=button(list,4,5+(j-1)*24,256,24,"",function(self)
   local path=cfg.choices[self.choice][2]
   if path then
    local ok,valid=pcall(probe.SetFont,probe,path,13,"")
    if not ok or not valid then return end
   end
   list:Hide() cfg.change(cfg.size,self.choice)
  end)
  place(b.txt,6,0,150,24) b.txt:SetJustifyH("LEFT")
  b.sample=label(b,159,0,94,24,"")
  cfg.items[b.sample]=nil
  rows[j]=b
 end
 list:SetScript("OnMouseWheel",function(_,delta) offset=offset-3*delta draw() end)
 panel:SetScript("OnHide",function() list:Hide() end)
 cfg.list=list cfg.rows=rows
 function cfg.load()
  local seen={}
  local chosen=1
  cfg.choices={{L.FONT_DEFAULT or "기본 글꼴",false}}
  local function add(title,path)
   if type(path)~="string" or path=="" then return end
   local key=path:lower():gsub("\\","/")
   if seen[key] then return end
   seen[key]=true
   table.insert(cfg.choices,{title,path})
   if RePullFont and RePullFont:lower():gsub("\\","/")==key then chosen=#cfg.choices end
  end
  local media=LibStub and LibStub("LibSharedMedia-3.0",true)
  if media then
   for _,name in ipairs(media:List("font")) do add(name,media:Fetch("font",name,true)) end
  end
  add(L.WOW_FONT,STANDARD_TEXT_FONT)
  add(L.QUEST_FONT,QUEST_FONT)
  add(L.NAME_FONT,UNIT_NAME_FONT)
  add(L.DMG_FONT,DAMAGE_TEXT_FONT)
  for _,key in ipairs({"GameFontNormal","GameFontHighlight","QuestFont","ChatFontNormal","SystemFont_Shadow_Large","NumberFontNormal"}) do
   local font=_G[key]
   if font and font.GetFont then add(key,font:GetFont()) end
  end
  if chosen==1 and RePullFont then
   local ok,valid=pcall(probe.SetFont,probe,RePullFont,13,"")
   if ok and valid then add(RePullFont:match("[^/\\]+$") or RePullFont,RePullFont) end
  end
  cfg.change(tonumber(RePullTextScale) or 100,chosen)
 end
 cfg.selector:SetScript("OnClick",function()
  if list:IsShown() then list:Hide() return end
  cfg.load() offset=cfg.index-5 draw() list:Show()
 end)
end
R.logButton=button(F,700,39,108,30,L.LOG_SELECT,function() playing=false tab=6 offset=0 refresh() end)
skin.decorate(R.logButton,108,30,"INV_Misc_Book_09")

skin.watch(function(m)
 headline:SetJustifyH("CENTER")
 if m then headline:SetTextColor(1,1,1) else headline:SetTextColor(.95,.92,.85) end
end)
do
 local close=button(F,951,2,27,27,"X",function() F:Hide() end)
 skin.decorate(close,27,27)

 skin.watch(function(m)
  if m then close.bg:SetColorTexture(.19,.105,.14,1) close.txt:SetTextColor(1,.63,.63)
  else close.bg:SetColorTexture(.43,.045,.035,1) close.txt:SetTextColor(.71,.66,.57) end
 end)
end
local tabs={}
for n,s in ipairs({L.REPLAY,L.SUMMARY}) do
 local i=n==1 and 1 or 4
 tabs[i]=button(F,54+(n-1)*161,39,157,30,s,function() R.manual=false tab=i if i==4 then playing=false end offset=0 refresh() end)
 skin.decorate(tabs[i],157,30,skin.icons[i],true)
end
do
 local width,scale=982,1
 local preferred=tonumber(RePullScale)
 local display
 local function apply(value,right,x,y)
  local limit=math.min(2,UIParent:GetWidth()/(width+28),UIParent:GetHeight()/704)
  scale=math.max(math.min(.5,limit),math.min(value or 1,limit))
  F:SetScale(scale)
  if x and y then
   F:ClearAllPoints()
   F:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale-(right and 982 or 0),y/scale)
  end
  display.txt:SetText("UI "..math.floor(scale*100+.5).."%")
 end
 function R.resizeWindow(w)
  width=w F:SetWidth(w) apply(preferred)
 end
 local function change(step)
  preferred=step and (scale+step) or nil
  apply(preferred)
  preferred=step and scale or nil
  RePullScale=preferred
 end
 R.smaller=button(F,816,39,31,30,"-",function() change(-.05) end)
 display=button(F,850,39,80,30,"UI 100%",function() change(nil) end)
 R.larger=button(F,933,39,31,30,"+",function() change(.05) end)
 skin.decorate(R.smaller,31,30) skin.decorate(display,80,30) skin.decorate(R.larger,31,30)
 R.scaleDisplay=display
 local function grip(left)
  local b=place(CreateFrame("Button",nil,F),left and 0 or 964,658,18,18)
  b:SetFrameLevel(F:GetFrameLevel()+6)
  for i=0,2 do
   local w=4+i*4
   skin.tint(box(b,left and 3 or 15-w,6+i*4,w,2,.81,.6,.28),.81,.6,.28,.36,.82,.8)
  end
  local function finish() b:SetScript("OnUpdate",nil) end
  b:SetScript("OnMouseUp",finish)
  b:SetScript("OnHide",finish)
  b:SetScript("OnMouseDown",function(_,key)
   if key~="LeftButton" then return end
   local sx,sy=GetCursorPosition()
   local base=scale
   local ratio=F:GetEffectiveScale()/base
   local x=(F:GetLeft()+(left and 982 or 0))*base
   local y=F:GetTop()*base
   b:SetScript("OnUpdate",function()
    if not IsMouseButtonDown("LeftButton") then finish() return end
    local mx,my=GetCursorPosition()
    local dx,dy=(mx-sx)*(left and -1 or 1),sy-my
    apply(base+(dx*982+dy*676)/(ratio*(982*982+676*676)),left,x,y)
    preferred=scale RePullScale=scale
   end)
  end)
  return b
 end
 R.leftGrip=grip(true) R.rightGrip=grip(false)
 
 F:RegisterEvent("UI_SCALE_CHANGED")
 F:RegisterEvent("DISPLAY_SIZE_CHANGED")
 F:SetScript("OnEvent",function(self,event,name)
  if event=="ADDON_LOADED" then
   if name~="RePull" then return end
   self:UnregisterEvent("ADDON_LOADED")
   preferred=tonumber(RePullScale)
   R.groupLabel()
   R.fonts.load()
   skin.apply(RePullDesign=="modern")
  end
  apply(preferred)
 end)
 apply(preferred)
end

local status=label(skin.title,713,4,228,23,"")
status:SetJustifyH("RIGHT") status:SetTextColor(.78,.76,.69)
local area=place(CreateFrame("Frame",nil,F),18,82,946,370)
area:SetClipsChildren(true)
skin.listBG=skin.tint(box(area,0,0,946,370,.051,.046,.039),.051,.046,.039,.035,.065,.10)
local map=place(CreateFrame("Frame",nil,area),0,0,946,370)
map:SetClipsChildren(true)
local panX,panY=0,0
local cx,cy,scale=0,0,4
local function bounds()
 panX,panY=0,0
cx,cy,scale=0,0,4
local xmin,xmax,ymin,ymax=1e9,-1e9,1e9,-1e9
for _,p in ipairs(people) do
 for _,a in ipairs(p.points) do
  xmin=math.min(xmin,a[2]) xmax=math.max(xmax,a[2]) ymin=math.min(ymin,a[3]) ymax=math.max(ymax,a[3])
 end
end
if xmin<=xmax then cx=(xmin+xmax)/2 cy=(ymin+ymax)/2 scale=math.min(12,300/math.max(1,xmax-xmin),805/math.max(1,ymax-ymin)) end
end
bounds()
local function xy(x,y) return 473+panX-(y-cy)*scale,(selected and 185 or 239)+panY-(x-cx)*scale end
local tiles,grid={},{}
for i=-20,20 do
 grid[#grid+1]=box(map,0,0,1,370,.12,.21,.26,.6)
 grid[#grid+1]=box(map,0,0,946,1,.12,.21,.26,.6)
end
for _,g in ipairs(grid) do g:Hide() end
local mapID,hasMap
local mode="auto"
local raidTiles={}
-- Barrow Deeps has overlapping rooms on the same level. Use the
-- encounter anchor, independent of the replay camera and player movement.
local function encounterRoom(nav,level,boss)
 if not boss or not boss.x or not boss.y or not level then return end
 local best,dist,area=nil,math.huge,0
 for _,g in ipairs(nav.groups) do
  for _,z in ipairs(g.levels or {}) do
   if z==level and g.box and g.tiles and #g.tiles>0 then
    local b=g.box
    local dx,dy=boss.x-b[1]-b[3]/2,boss.y-b[2]-b[4]/2
    local a=math.rad(g.r or 0)
    local c,s=math.cos(a),math.sin(a)
    local x=math.max(0,math.abs(dx*c+dy*s)-b[3]/2)
    local y=math.max(0,math.abs(dy*c-dx*s)-b[4]/2)
    local d=x*x+y*y
    if d<dist or (d==dist and b[3]*b[4]>area) then
     best,dist,area=g,d,b[3]*b[4]
    end
   end
  end
 end
 if dist<=64*64 then return best end
end
local function raidMap()
 local id=D.zone
 if not DungeonNavData or not DungeonNavEncounters then return false end
 local nav,enc=DungeonNavData[id],DungeonNavEncounters[id]
 if not nav or not enc or not nav.groups then return false end
 local level,anchor
 for _,boss in ipairs(enc.list or {}) do
  local match=false
  for _,fight in ipairs(boss.fight or {}) do if fight==D.encounter then match=true end end
  for _,q in ipairs(people) do if q.boss and q.npc==boss.id then match=true end end
  if match then anchor=boss level=(boss.levels or {})[1] break end
 end
 if not level and #nav.groups==0 and not nav.terrain then return false end
 local transform=nav.w2p
 if not transform or transform[1]~=0 or transform[5]~=0 or transform[2]~=-2 or transform[4]~=-2 then return false end
 local px=transform[2]*cy+transform[3]
 local py=transform[4]*cx+transform[6]
 for _,part in ipairs(nav.parts or {}) do
  if px>=part[1] and px<part[1]+part[3] and py>=part[2] and py<part[2]+part[4] then
   px,py=px+part[5],py+part[6]
   break
  end
 end
 local zoom=scale/2
 local n=0
 -- Both Hyjal encounters share the Emerald Antechamber below the outdoor map.
 local underground=id==2981 and (D.encounter==3347 or D.encounter==3348)
 local room=(id==3052 or underground) and encounterRoom(nav,level,anchor)
 for _,a in ipairs(not room and nav.terrain or {}) do
  local x=473+panX+(a[2]-px)*zoom local y=(selected and 185 or 239)+panY+(a[3]-py)*zoom local size=a[4]*zoom
  if x<946 and y<478 and x+size>0 and y+size>0 then
   n=n+1 local o=raidTiles[n] or map:CreateTexture(nil,"ARTWORK",nil,2) raidTiles[n]=o
   place(o,x,y,size+.4,size+.4) o:SetTexture(a[1]) o:SetTexCoord(a[5] or 0,a[6] or 1,a[7] or 0,a[8] or 1) o:Show()
  end
 end
 for _,g in ipairs(nav.groups) do
  local visible=not level and not nav.terrain
  for _,z in ipairs(g.levels or {}) do if z==level then visible=true end end
  if visible and (not room or room==g) then
   for _,a in ipairs(g.tiles) do
    local x=473+panX+(a[2]+a[4]/2-px)*zoom
    local y=(selected and 185 or 239)+panY+(a[3]+a[5]/2-py)*zoom
    local q=math.floor((g.r or 0)/90+.5)%4
    local w=(q%2==1 and a[5] or a[4])*zoom
    local h=(q%2==1 and a[4] or a[5])*zoom
    if x+w/2>0 and x-w/2<946 and y+h/2>0 and y-h/2<478 then
     n=n+1
     local o=raidTiles[n] or map:CreateTexture(nil,"ARTWORK",nil,2)
     raidTiles[n]=o
     place(o,x-w/2,y-h/2,w+.35,h+.35)
     o:SetTexture(a[1])
     q=(q+(nav.q or 0))%4
     if q==1 then o:SetTexCoord(0,1,1,1,0,0,1,0)
     elseif q==2 then o:SetTexCoord(1,0,1,0)
     elseif q==3 then o:SetTexCoord(1,0,0,0,1,1,0,1)
     else o:SetTexCoord(0,1,0,1) end
     o:Show()
    end
   end
  end
 end
 return n>0 or (underground and room~=nil)
end
local function drawMap()
 for _,v in ipairs(tiles) do v:Hide() end
 for _,v in ipairs(raidTiles) do v:Hide() end
 hasMap=false
 for i=-20,20 do
  place(grid[2*(i+20)+1],473+i*scale*10,0,1,370)
  place(grid[2*(i+20)+2],0,185+i*scale*10,946,1)
 end
 if mode=="auto" and raidMap() then hasMap=true return end
 if not mapID then return end
 local a=C_Map.GetMapArtLayers(mapID)[1]
 local ids=C_Map.GetMapArtLayerTextures(mapID,1)
 local _,tl=C_Map.GetWorldPosFromMapPos(mapID,CreateVector2D(0,0))
 local _,br=C_Map.GetWorldPosFromMapPos(mapID,CreateVector2D(1,1))
 if not tl or not br or not a or not ids then return end
 local x,y=xy(tl:GetXY()) local r,b=xy(br:GetXY())
 if x>946 or y>478 or r<0 or b<0 or r<=x or b<=y then return end
 local cols=math.ceil(a.layerWidth/a.tileWidth)
 local w,h=(r-x)*a.tileWidth/a.layerWidth,(b-y)*a.tileHeight/a.layerHeight
 for i,id in ipairs(ids) do
  local l,u=x+((i-1)%cols)*w,y+math.floor((i-1)/cols)*h
  if l<946 and u<478 and l+w>0 and u+h>0 then
   local o=tiles[i] or map:CreateTexture(nil,"ARTWORK") tiles[i]=o
   place(o,l,u,w,h) o:SetTexture(id) o:SetAlpha(.65) o:Show() hasMap=true
  end
 end
end
local markers={}
local base="Interface\\AddOns\\RePull\\"
local floorTex=map:CreateTexture(nil,"ARTWORK",nil,1)
floorTex:SetTexture(base.."Vault")
local radius=1
local function setRadius()
radius=1
for _,p in ipairs(people) do for _,v in ipairs(p.points) do
 radius=math.max(radius,math.sqrt((v[2]-cx)^2+(v[3]-cy)^2))
end end
end
setRadius()
local function ground()
 local size=radius*scale*3.1
 place(floorTex,473+panX-size/2,(selected and 185 or 239)+panY-size/2,size,size)
 floorTex:SetShown(not hasMap)
end
local coords={WARRIOR={0,0},MAGE={1,0},ROGUE={2,0},DRUID={3,0},HUNTER={0,1},SHAMAN={1,1},PRIEST={2,1},WARLOCK={3,1},PALADIN={0,2},DEATHKNIGHT={1,2},MONK={2,2}}
local units={}
local bossIndex
local leader=button(F,990,8,220,66,"",function()
 if bossIndex then tab=1 selectPerson(bossIndex) end
end)
leader.face=place(leader:CreateTexture(nil,"ARTWORK"),9,9,48,48)
local leaderRim=place(leader:CreateTexture(nil,"OVERLAY"),1,1,64,64)
leaderRim:SetTexture(base.."Bezel")
place(leader.txt,65,4,148,28) leader.txt:SetJustifyH("LEFT")
local bossHP=label(leader,65,32,146,24,"")
local function paintFace(tex,id)
 tex:SetTexture(nil)
 local ok=false
 if id and type(SetPortraitTextureFromCreatureDisplayID)=="function" then
  ok=pcall(SetPortraitTextureFromCreatureDisplayID,tex,id)
 end
 if not ok then tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8") end
 tex:SetTexCoord(0,1,0,1) tex:Show()
end
local function portraits()
 if not bossIndex then return end
 for j,i in ipairs(R.bosses) do
  local id=markers[i].display
  paintFace(markers[i].face,id)
  if #R.bosses>1 and R.bars and R.bars[j] then
   paintFace(R.bars[j].face,id)
  end
 end
 paintFace(leader.face,markers[bossIndex].display)
end
local function zoomAt(x,y,delta)
 local old=scale
 scale=math.min(30,math.max(.3,old*1.2^delta))
 local ratio=scale/old
 panX=panX+(1-ratio)*(x-473-panX)
 panY=panY+(1-ratio)*(y-(selected and 185 or 239)-panY)
 pcall(drawMap) refresh()
end
local function zoomWheel(_,delta)
 local x,y=GetCursorPosition()
 local scaleUI=map:GetEffectiveScale()
 zoomAt(x/scaleUI-map:GetLeft(),map:GetTop()-y/scaleUI,delta)
end
local function bindMarkers()
 bossIndex=nil R.bosses={} R.pins=R.pins or {}
 for _,b in pairs(markers) do b:Hide() end
 local count=0
 for i,p in ipairs(people) do
  if p.boss then
   R.bosses[#R.bosses+1]=i
   local bossPin=R.pins[#R.bosses]
   if not bossPin then
    local b=CreateFrame("Button",nil,map) bossPin=b R.pins[#R.bosses]=b b:SetSize(76,76)
    b.heading=b:CreateTexture(nil,"BACKGROUND") b.heading:SetAllPoints() b.heading:SetTexture(base.."Heading")
    b.face=place(b:CreateTexture(nil,"ARTWORK"),17,17,42,42)
    b:SetFrameLevel(map:GetFrameLevel()+3)
    local rim=place(b:CreateTexture(nil,"OVERLAY"),10,10,56,56) rim:SetTexture(base.."Bezel")
   end
   local b=bossPin markers[i]=b
   local displays=DungeonNavEncounters and DungeonNavEncounters[D.zone]
   local display
   for _,e in ipairs(displays and displays.list or {}) do
    if p.npc==e.id then display=e.display break end
    for _,id in ipairs(e.fight or {}) do if id==D.encounter then display=e.display end end
   end
   display=display or ({[259907]=144670,[259867]=141938,[259866]=144287,[259902]=144154,[259904]=145087,[259905]=105317,[259911]=142070,[259912]=142071,[259913]=144614,[10184]=8570})[p.npc]
   b.display=p.portrait or display b.actor=i
   if not bossIndex then bossIndex=i leader.txt:SetText(p.name) end
   paintFace(b.face,b.display)
  else
   count=count+1
   local b=units[count]
   if not b then
    b=CreateFrame("Button",nil,map) units[count]=b b:SetSize(31,31) b:SetFrameLevel(map:GetFrameLevel()+1)
    b.tex=place(b:CreateTexture(nil,"ARTWORK"),4,4,23,23)
    local mask=b:CreateMaskTexture() mask:SetAllPoints(b.tex) mask:SetTexture(base.."Mask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE") b.tex:AddMaskTexture(mask)
    b.bezel=b:CreateTexture(nil,"OVERLAY") b.bezel:SetAllPoints() b.bezel:SetTexture(base.."Bezel")
    b.death=CreateFrame("Frame",nil,b) b.death:SetAllPoints(b) b.death:EnableMouse(false) b.death:SetFrameLevel(map:GetFrameLevel()+2)
    b.mark=label(b.death,-4,-6,39,43,"X","GameFontNormalLarge") b.mark:SetJustifyH("CENTER")
    if STANDARD_TEXT_FONT then b.mark:SetFont(STANDARD_TEXT_FONT,33,"THICKOUTLINE") R.fonts.items[b.mark]=nil end
    b.mark:SetTextColor(1,.08,.04,1) b.mark:SetShadowOffset(1,-1) b.mark:SetShadowColor(0,0,0,1)
    b.death:Hide()
    b.pick=place(b:CreateTexture(nil,"BACKGROUND"),-4,-4,39,39) b.pick:SetTexture(base.."Bezel")
   end
   markers[i]=b
   local cls=p.class
   if GetPlayerInfoByGUID and p.guid and p.guid~="" then
    local ok,_,token=pcall(GetPlayerInfoByGUID,p.guid)
    if ok and token and coords[token] then cls=token end
   end
   p.token=cls
   R.resolveSpec(D,p)
   local uv=coords[cls]
   if p.specIcon then
    b.tex:SetTexture(p.specIcon) b.tex:SetTexCoord(.06,.94,.06,.94)
   elseif uv then
    b.tex:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    b.tex:SetTexCoord(.25*uv[1]+.009,.25*(uv[1]+1)-.009,.25*uv[2]+.009,.25*(uv[2]+1)-.009)
   else b.tex:SetTexCoord(0,1,0,1) b.tex:SetTexture(134400) end
  end
  markers[i]:EnableMouseWheel(true) markers[i]:SetScript("OnMouseWheel",zoomWheel)
  markers[i]:SetScript("OnEnter",function(self)
   GameTooltip:SetOwner(self,"ANCHOR_TOP")
   GameTooltip:SetText(short(p))
   if p.specLabel then GameTooltip:AddLine(p.specLabel,1,.84,.52) end
   if self.uncertain then GameTooltip:AddLine(self.uncertain,.95,.76,.44) end
   GameTooltip:Show()
  end)
  markers[i]:SetScript("OnLeave",function() GameTooltip:Hide() end)
  markers[i]:EnableMouse(true)
  markers[i]:RegisterForClicks("LeftButtonUp")
  markers[i]:SetScript("OnClick",function() selectPerson(i) end)
 end
 for k=#people+1,#markers do markers[k]=nil end
 portraits()
end
bindMarkers()
map:EnableMouseWheel(true)
map:SetScript("OnMouseWheel",zoomWheel)
map:EnableMouse(true)
local dragX,dragY
local function endPan()
 dragX,dragY=nil,nil
 map:SetScript("OnUpdate",nil)
end
local function movePan()
 if not dragX then return end
 local x,y=GetCursorPosition()
 if x==dragX and y==dragY then return end
 local factor=map:GetEffectiveScale()
 panX=panX+(x-dragX)/factor
 panY=panY+(dragY-y)/factor
 dragX,dragY=x,y
 pcall(drawMap)
 refresh()
end
map:SetScript("OnMouseDown",function(_,key)
 endPan()
 if key=="RightButton" then bounds() pcall(drawMap) refresh()
 elseif key=="LeftButton" then
  dragX,dragY=GetCursorPosition()
  map:SetScript("OnUpdate",function()
   if not IsMouseButtonDown("LeftButton") then endPan() return end
   movePan()
  end)
 end
end)
map:SetScript("OnMouseUp",function(_,key)
 if key=="LeftButton" then movePan() endPan() end
end)
map:SetScript("OnHide",endPan)
F:SetScript("OnShow",function()
 portraits()
 if C_Timer then C_Timer.After(.6,function() if F:IsShown() then portraits() end end) end
end)

local roster=place(CreateFrame("Frame",nil,F),990,82,220,358)
roster:SetClipsChildren(true)
local rosterBG=skin.tint(box(roster,0,0,220,358,.073,.065,.055),.073,.065,.055,.035,.065,.10)
local title=label(roster,10,2,200,25,L.ROSTER)
local team,healthRows,scroll={}, {},0
local function countRevives(p)
 p.returns={}
 local events=p.revives
 if not events then
  -- Legacy reports store the caster's successful casts only.
  events={}
  for _,caster in ipairs(people) do
   if caster~=p and not caster.boss then
    for _,cast in ipairs(caster.casts or {}) do
     if (cast[3]=="환생" or cast[3]=="Rebirth" or cast[2]==20748) and (cast[4]==short(p) or cast[4]==p.name) then
      events[#events+1]={cast[1],cast[2],cast[3],short(caster)}
     end
    end
   end
  end
 end
 for n,d in ipairs(p.died) do
  local nextDeath=p.died[n+1]
  if d.untilTime<=D.duration and (not nextDeath or d.untilTime<nextDeath[1]) then
   local best
   for _,a in ipairs(events) do
    if a[1]>=d[1]-.01 and a[1]<=d.untilTime+.01 and (not best or a[1]>best[1]) then best=a end
   end
   if best then p.returns[#p.returns+1]={d.untilTime,best[3],best[4]} end
  end
 end
end
do
 local roles={TANK=1,HEALER=2,DAMAGER=3}
 local watcher=CreateFrame("Frame")
 watcher:RegisterEvent("ENCOUNTER_START")
 watcher:SetScript("OnEvent",function(_,_,id)
  if not IsInRaid or not IsInRaid() then return end
  local snap={id=id,day=date("%m%d%y"),at=date("%H:%M:%S"),players={}}
  for i=1,GetNumGroupMembers() do
   local guid=UnitGUID("raid"..i)
   local _,_,group=GetRaidRosterInfo(i)
   if guid and group then snap.players[guid]={group,UnitGroupRolesAssigned and UnitGroupRolesAssigned("raid"..i) or "NONE"} end
  end
  RePullRosters=RePullRosters or {}
  table.insert(RePullRosters,1,snap)
  RePullRosters[101]=nil
 end)
 local function seconds(s)
  local h,m,v=s:match("^(%d%d):(%d%d):(%d%d)")
  return h and (h*60+m)*60+v
 end
 local function findRoster()
  if D.sample then return end
  local at=seconds(D.summary[1])
  if not at then return end
  local day=logs[logIndex] and logs[logIndex].file:match("WoWCombatLog%-(%d%d%d%d%d%d)")
  for _,snap in ipairs(RePullRosters or {}) do
   if (not day or day==snap.day) and snap.id==D.encounter and math.abs(seconds(snap.at)-at)<=4 and snap.players[people[team[1]].guid] then return snap.players end
  end
 end
 function R.orderRaid()
  table.sort(team)
  local snapshot=#team>0 and findRoster() or nil
  local metric=(R.metrics or {})[string.format("%d/%.2f",D.encounter or 0,D.duration)]
  local tank=R.tankEvidence(D,short)
  R.estimated=false
  for n,i in ipairs(team) do
   local p=people[i]
   local info=snapshot and snapshot[p.guid]
   p.groupIndex=tonumber(p.subgroup or p.party or (info and info[1]))
   p.roleIndex=roles[p.role] or roles[info and info[2]]
   p.healing=0 p.output=0
   local ev=tank[p]
   if ev and not p.roleIndex then p.tankReason=string.format(ev.boss and L.TANK_BOSS or L.TANK_ADD,ev.name,ev.n) end
   for _,a in ipairs(metric and metric[p.name] or {}) do
    if a[1]==3 then p.healing=p.healing+a[4] elseif a[1]==2 then p.output=p.output+a[4] end
   end
  end
  local party=RePullGrouping=="party"
  for n,i in ipairs(team) do
   local p=people[i]
   if party then
    if not p.groupIndex then R.estimated=true end
    p.orderKey=p.groupIndex or math.ceil(n/5)
    p.groupNote=(p.groupIndex and L.PARTY or L.TEMP_PARTY).." "..p.orderKey
   else
    if not p.roleIndex then R.estimated=true end
    p.orderKey=p.roleIndex or (tank[p] and 1 or p.healing>p.output and 2 or 3)
    p.groupNote=({L.TANK_LABEL,L.HEAL_LABEL,L.DPS_LABEL})[p.orderKey]..(p.roleIndex and "" or " ("..L.ESTIMATED..")")
   end
  end
  table.sort(team,function(a,b)
   if people[a].orderKey==people[b].orderKey then return a<b end
   return people[a].orderKey<people[b].orderKey
  end)
  R.ordered=D R.groupMode=RePullGrouping or "role"
 end
 function R.setGroup(mode)
  RePullGrouping=mode scroll=0 R.orderRaid() R.groupLabel() refresh()
 end
 R.groupToggle=button(roster,114,2,100,24,"",function() R.setGroup(RePullGrouping=="party" and "role" or "party") end)
 R.groupToggle:SetScript("OnEnter",function(b)
  GameTooltip:SetOwner(b,"ANCHOR_LEFT") GameTooltip:SetText(L.GROUP_CHOICE)
  if R.estimated then GameTooltip:AddLine(RePullGrouping=="party" and L.TEMP_HELP or L.ROLE_HELP,1,.82,.5,true) end
  GameTooltip:Show()
 end)
 R.groupToggle:SetScript("OnLeave",function() GameTooltip:Hide() end)
 local setting=button(R.fonts.panel,12,151,246,26,"",function() R.setGroup(RePullGrouping=="party" and "role" or "party") end)
 skin.decorate(setting,246,26)
 function R.groupLabel()
  local text=RePullGrouping=="party" and L.PARTY or L.ROLE
  setting.txt:SetText(L.GROUP_CHOICE.."   "..text)
  return text..(R.estimated and (" · "..(RePullGrouping=="party" and L.TEMP or L.ESTIMATED)) or "")
 end
 R.groupLabel()
end

local function bindTeam()
team={} scroll=0
for i,p in ipairs(people) do
 if not p.boss then
  team[#team+1]=i
  p.died={}
  for _,d in ipairs(D.falls) do
   if d[2]==p.name then
    local at=index(p.points,d[1])
    local entry={d[1],anchor=p.points[at],untilTime=math.huge}
    for k=at+1,#p.points do
     local sample=p.points[k]
     if sample[1]>(d.spiritUntil or d[1]) and sample[4]>0 and sample[5]>0 then entry.untilTime=sample[1] break end
    end
    p.died[#p.died+1]=entry
   end
  end
  countRevives(p)
 end
end
end
bindTeam()
local function hpAt(p)
 local point=p.points[index(p.points,t)]
 if deathAt(p,t) then return 0,L.DEAD end
 if not point or point[5]<=0 then return nil,"-" end
 local v=math.min(1,math.max(0,point[4]/point[5]))
 return v,(t-point[1]>4 and "~" or "")..math.floor(v*100+.5).."%"
end
local function wheel(_,delta)
 scroll=math.max(0,scroll-delta*2) refresh()
end
roster:EnableMouseWheel(true) roster:SetScript("OnMouseWheel",wheel)
for k=1,40 do
 local b=button(roster,5,0,210,30,"",function(self) selectPerson(self.person) end)
 b:EnableMouseWheel(true) b:SetScript("OnMouseWheel",wheel)
 healthRows[k]=b
 b.role=label(b,4,0,13,30,"","GameFontHighlightSmall")
 b.rez=label(b,0,15,56,14,"","GameFontHighlightSmall") b.rez:SetJustifyH("RIGHT") b.rez:SetTextColor(.55,1,.88)
 b.fill=box(b,0,0,210,30,.1,.45,.3) b.fill:SetDrawLayer("BORDER")
 b.edge=skin.tint(box(b,0,0,3,30,1,.81,.38),1,.81,.38,.3,.96,.85) b.edge:SetDrawLayer("OVERLAY")
 b.icon=place(b:CreateTexture(nil,"ARTWORK"),7,5,20,20)
 b.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
 place(b.txt,33,0,111,30) b.txt:SetJustifyH("LEFT")
 b.value=label(b,144,0,60,30,"") b.value:SetJustifyH("RIGHT")
 b:SetScript("OnEnter",function(self)
  local q=people[self.person]
  local a=q.points[index(q.points,t)]
  GameTooltip:SetOwner(self,"ANCHOR_LEFT") GameTooltip:SetText(short(q))
  if a then GameTooltip:AddLine(clock(a[1]).."   "..a[4].." / "..a[5]) end
  for _,v in ipairs(q.returns) do
   if v[1]<=t then GameTooltip:AddLine(clock(v[1]).."  "..v[2].."  ·  "..v[3],.55,1,.88) end
  end
  if q.specLabel then GameTooltip:AddLine(q.specLabel,1,.84,.52) end
  GameTooltip:AddLine(q.groupNote or "")
  if q.tankReason then GameTooltip:AddLine(q.tankReason,.95,.76,.44,true) end
  GameTooltip:AddLine(L.ROSTER_HELP)
  GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function renderTeam(height)
 local limit=math.min(#team,40)
 if R.ordered~=D or R.groupMode~=(RePullGrouping or "role") then R.orderRaid() end
 local compact=limit>20
 local cols=limit>10 and 2 or 1
 local rows=compact and 20 or 10
 local rowH=compact and 20 or 30
 local w=compact and 177 or 210
 local total=cols*(w+5)+5
 if roster.columns~=cols or R.rosterWidth~=total then
  roster:SetHeight(36+rows*(rowH+2)) rosterBG:SetHeight(36+rows*(rowH+2))
  place(R.groupToggle,total-108,2,103,24)
  roster.columns=cols R.rosterWidth=total
  leader:SetWidth(total) leader.bg:SetWidth(total) leader.txt:SetWidth(total-70) bossHP:SetWidth(total-70)
  roster:SetWidth(total) rosterBG:SetWidth(total)
  R.resizeWindow(990+total)
 end
 scroll=math.min(scroll,math.max(0,#team-limit))
 R.groupToggle.txt:SetText(R.groupLabel())
 title:SetText(((skin.modern and "|cff8eead8" or "|cffdbab56")..L.ROSTER.."|r     ")..(limit<#team and (scroll+1).."-"..(scroll+limit).." / " or "")..#team..L.COUNT)
 for k,b in ipairs(healthRows) do
  b:SetShown(k<=limit)
  if k<=limit then
   local i=team[k+scroll] local q=people[i] b.person=i
   local left=compact and 35 or 46
   local nameW=w-left-57
   place(b,5+math.floor((k-1)/rows)*(w+5),30+((k-1)%rows)*(rowH+2),w,rowH)
   b.bg:SetSize(w,rowH) b.fill:SetHeight(rowH) b.edge:SetHeight(rowH)
   local iconSize=compact and 14 or 20
   place(b.icon,left-iconSize-4,(rowH-iconSize)/2,iconSize,iconSize)
   place(b.txt,left,0,nameW,rowH)
   local rez=index(q.returns,t)
   place(b.value,w-57,0,53,not compact and rez>0 and 16 or rowH)
   b.rez:SetShown(rez>0 and not compact)
   if rez>0 then place(b.rez,w-61,15,57,14) b.rez:SetText(string.format(L.REVIVE_COUNT,rez)) end
   b.role:SetHeight(rowH)
   b.role:SetText(RePullGrouping=="party" and tostring(q.orderKey) or ({"|cff89bcffT|r","|cff66e5a6H|r","|cffffa07dD|r"})[q.orderKey])
   if b.boundPerson~=q then
    b.boundPerson=q
    local uv=coords[q.token]
    b.icon:SetShown(q.specIcon~=nil or uv~=nil)
    if q.specIcon then
     b.icon:SetTexture(q.specIcon) b.icon:SetTexCoord(.06,.94,.06,.94)
    elseif uv then
     b.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
     b.icon:SetTexCoord(uv[1]/4+.01,(uv[1]+1)/4-.01,uv[2]/4+.01,(uv[2]+1)/4-.01)
    end
   end
   local picked=selected and i==sel
   b.edge:SetShown(picked) R.targetState(b,q,0,7)
   fitName(b.txt,short(q),nameW,picked)
   local fraction,txt=hpAt(q)
   if compact and rez>0 then txt="|cff68e0ab+"..rez.."|r "..txt end
   b.value:SetText(txt==L.DEAD and "|cffff837a"..L.DEAD.."|r" or txt)
   b.fill:SetShown(fraction~=nil and fraction>0)
   if fraction then
    b.fill:SetWidth(math.max(.01,w*fraction))
    if fraction<=.30 then b.fill:SetColorTexture(.66,.14,.17,1)
    elseif fraction<=.55 then b.fill:SetColorTexture(.58,.35,.08,1)
    else b.fill:SetColorTexture(.05,.38,.28,1) end
   end
  end
 end
end
local actions,spells,swings={},{casts={}},{casts={}}
function R.buildCasts(p)
 local spans={}
 p.castSpans=spans
 local start
 for _,a in ipairs(p.spells.casts) do
  if a[3]:find("^시전 시작") then
   start=a
  elseif start and a[2]==start[2] and (a[3]:find("^시전 성공") or a[3]:find("^시전 실패") or a[3]:find("^차단")) then
   if a[1]>start[1] then
    spans[#spans+1]={start[1],a[1],start[3]:gsub("^시전 시작%s+",""),start[2]}
   end
   start=nil
  end
 end
end
function R.castMeter(pin,p)
 local span=p.castSpans[index(p.castSpans,t)]
 if not span or t>=span[2] then
  if pin.rtCast then pin.rtCast:Hide() end
  return
 end
 local meter=pin.rtCast
 if not meter then
  meter=CreateFrame("Frame",nil,pin)
  pin.rtCast=meter
  meter:SetFrameLevel(map:GetFrameLevel()+5)
  meter:EnableMouse(false)
  box(meter,0,0,90,17,.035,.025,.018,.96)
  meter.fill=box(meter,1,1,88,15,.68,.36,.04,.95)
  meter.fill:SetDrawLayer("BORDER")
  meter.name=label(meter,3,0,57,17,"","GameFontHighlightSmall")
  meter.timer=label(meter,61,0,26,17,"","GameFontHighlightSmall")
  meter.timer:SetJustifyH("RIGHT")
  meter.name:SetShadowOffset(1,-1) meter.timer:SetShadowOffset(1,-1)
 end
 local remaining=span[2]-t
 meter.fill:SetWidth(math.max(.01,88*(t-span[1])/(span[2]-span[1])))
 fitName(meter.name,span[3],57,false)
 meter.timer:SetText(string.format("%.1f",math.ceil(remaining*10)/10))
 return meter
end
local function bindActions()

 cleanNames(D)
 actions=D.actions or {} spells.casts={} swings.casts={}
 for _,i in ipairs(R.bosses) do
  local p=people[i]
  p.actions={} p.spells={casts={}} p.swings={casts={}} p.targets={}
 end
 for _,a in ipairs(actions) do
  local p=people[a.actor or bossIndex]
  if p then
   table.insert(p.actions,a)
   if a[3]=="평타" then table.insert(p.swings.casts,a)
   elseif not a[3]:find("^피해") then table.insert(p.spells.casts,a) end
  end
  if a[3]=="평타" then table.insert(swings.casts,a)
  elseif not a[3]:find("^피해") then table.insert(spells.casts,a) end
 end
 for _,i in ipairs(R.bosses) do R.buildCasts(people[i]) end
end
bindActions()
local ranges={events={},pool={}}
local function closest(p,at,maxGap)
 if not p then return end
 local n=index(p.points,at)
 local u,v=p.points[n],p.points[n+1]
 if v and (not u or v[1]-at<at-u[1]) then u=v end
 if u and math.abs(u[1]-at)<=maxGap then return u end
end
local function prepareRanges()
 ranges.events={}
 local boss=people[bossIndex]
 if not boss then return end
 local function add(name,from,hit,finish,radius,point,estimate,kind,follow)
  if not point and not follow then return end
  local e={name=name,from=from,hit=hit,finish=finish,r=radius,point=point,estimate=estimate,kind=kind,follow=follow}
  ranges.events[#ranges.events+1]=e
 end
 local starts={}
 local rules={
  [1304936]={20,.65},[1304518]={8,.6},[1305127]={8,.6},
  [1292395]={13,4},[1293180]={30,.65},[1293569]={200,.65}
 }
 local hitsByName={}
 for _,p in ipairs(people) do
  if not p.boss then
   for _,hit in ipairs(p.hits or {}) do
    local name=hit[3]:gsub(" %(지속%)$","")
    hitsByName[name]=hitsByName[name] or {}
    table.insert(hitsByName[name],{hit[1],p,hit[2]})
   end
   for _,a in ipairs(p.auras or {}) do
    if D.encounter==3337 and a[3]==1250387 and a[2]>a[1] then add(a[4],a[1],a[1],a[2],10,nil,true,"pool",p) end
    if D.encounter==3485 and a[3]==1292397 and a[2]>a[1] then add(a[4],a[1],a[1],a[2],15,nil,true,"pool",p) end
    local radius=({[1293537]=8,[1295651]=5})[a[3]]
    if radius then add(a[4],a[1],a[1],a[2],radius,nil,false,"pool",p) end
   end
  end
 end
 for _,a in ipairs(actions) do
  local boss=people[a.actor or bossIndex]
  local at,id=a[1],a[2]
  local key=(a.actor or 0)..":"..id
  if a[3]:find("^시전 시작") then starts[key]=at end
  if a[3]:find("^시전 성공") then
   local name=a[3]:gsub("^시전 성공%s+","")
   local start=starts[key] or at
   if at-start>10 then start=at end
   starts[key]=nil
   local rule=rules[id]
   if D.encounter==3338 and id==1271848 then rule={30,.65} end
   if rule then
    local point=closest(boss,at,1.5)
    local estimated=not point or math.abs(point[1]-at)>.12 or id==1304518 or id==1305127
    add(name,start,at,at+rule[2],rule[1],point,estimated,"impact")
    if id==1304936 or id==1304518 or id==1305127 then
     add(id==1304936 and L.SNOW or L.CRYSTAL,at+rule[2],at,D.duration+.01,id==1304936 and 15 or 8,point,true,"pool")
    end
   elseif id==1302987 or id==1302770 then
    local clusters={}
    for _,h in ipairs(hitsByName[name] or {}) do
     if h[1]>=at-.05 and h[1]<=at+3.5 then
      local v=closest(h[2],h[1],.5)
      if v then
       local group
       for _,g in ipairs(clusters) do
        if math.abs(h[1]-g.time)<.45 and (v[2]-g.x)^2+(v[3]-g.y)^2<=64 then group=g break end
       end
       if not group then
        group={x=v[2],y=v[3],time=h[1],count=0}
        clusters[#clusters+1]=group
       end
       group.time=math.min(group.time,h[1])
       group.count=group.count+1
       group.x=group.x+(v[2]-group.x)/group.count
       group.y=group.y+(v[3]-group.y)/group.count
      end
     end
    end
    for _,g in ipairs(clusters) do
     add(name,math.max(start,g.time-3.5),g.time,g.time+.65,5,{g.time,g.x,g.y},true,"impact")
    end
   end
  end
 end
 R.onyxia.ranges(D,add,closest,short)
 for _,e in ipairs(ranges.events) do
  local names,amount={},0
  if e.kind=="impact" then
   for _,h in ipairs(hitsByName[e.name] or {}) do
    if h[1]>=e.hit-.08 and h[1]<=e.finish then
     local v=closest(h[2],h[1],.6)
     if not e.estimate or (v and (v[2]-e.point[2])^2+(v[3]-e.point[3])^2<=(e.r+1)^2) then
      names[short(h[2])]=true amount=amount+h[3]
     end
    end
   end
  end
  local list={}
  for k in pairs(names) do list[#list+1]=k end
  table.sort(list)
  e.details=#list>0 and ((L.HIT_RECORD.."  ")..table.concat(list,", ").."   ·   "..amount) or nil
 end
end
local function drawRanges()
 local n=0
 do
  for _,e in ipairs(ranges.events) do
   if t>=e.from and t<e.finish then
    local point=e.point
    if e.follow then point=closest(e.follow,t,2) end
    if point then
     local x,y=xy(point[2],point[3])
     local r=scale*e.r
     if x+r>=0 and x-r<=946 and y+r>=0 and y-r<=478 then
      n=n+1
      local v=ranges.pool[n]
      if not v then
       v={tex=map:CreateTexture(nil,"OVERLAY",nil,1)}
       ranges.pool[n]=v
      end
      v.e=e v.x=x v.y=y v.radius=r
      local phase=e.kind=="pool" and 3 or t<e.hit and 1 or 2
      if v.prev~=e or v.phase~=phase then
       v.prev=e v.phase=phase
       v.tex:SetTexture(base..(e.estimate and "AreaDash" or "AreaRing"))
       if phase==1 then v.tex:SetVertexColor(1,.8,.08,.95)
       elseif phase==2 then v.tex:SetVertexColor(1,.13,.08,1)
       else v.tex:SetVertexColor(.74,.34,1,.8) end
      end
      place(v.tex,x-r,y-r,2*r,2*r) v.tex:Show()
     end
    end
   end
  end
 end
 ranges.n=n
 for k=n+1,#ranges.pool do ranges.pool[k].tex:Hide() end
end
local function hoverRange()
 local found
 if tab==1 and not dragX and map:IsMouseOver() and (not GameTooltip:IsShown() or GameTooltip:IsOwned(map)) then
  local mx,my=GetCursorPosition()
  mx=mx/map:GetEffectiveScale()-map:GetLeft()
  my=map:GetTop()-my/map:GetEffectiveScale()
  local best=math.huge
  for i=1,ranges.n or 0 do
   local v=ranges.pool[i]
   local dist=math.sqrt((mx-v.x)^2+(my-v.y)^2)
   local score=math.abs(dist-v.radius)+(v.phase==3 and 6 or 0)
   if dist<=v.radius+3 and score<best then found=v best=score end
  end
 end
 if not found then
  if GameTooltip:IsOwned(map) then GameTooltip:Hide() end
  ranges.hover=nil return
 end
 local e=found.e
 if ranges.hover==e and ranges.phase==found.phase and GameTooltip:IsOwned(map) then return end
 ranges.hover=e ranges.phase=found.phase
 GameTooltip:SetOwner(map,"ANCHOR_CURSOR")
 GameTooltip:SetText(e.name.."   ·   "..e.r..L.YARDS..(e.estimate and L.ESTIMATE or ""))
 GameTooltip:AddLine(({L.WARNING,L.IMPACT,L.PERSISTENT})[found.phase].."   "..clock(e.hit),1,.83,.55)
 if e.follow then GameTooltip:AddLine(short(e.follow)) end
 if e.details and found.phase==2 then GameTooltip:AddLine(e.details,1,.75,.68,true) end
 GameTooltip:Show()
end
local dpsBtn=button(F,376,39,157,30,L.DPS_TAB,function() tab=8 playing=false refresh() end)
skin.decorate(dpsBtn,157,30,skin.icons[6],true)

prepareRanges()

local targets={}
local nonplayers={}
local function glyph(id)
 if id==6603 or id==1 then return "Interface\\Icons\\INV_Sword_04" end
 if not id or id<=0 then return 134400 end
 return (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)) or 134400
end
local function crossMark(b)
 local overlay=CreateFrame("Frame",nil,b)
 overlay:SetAllPoints(b) overlay:EnableMouse(false) overlay:SetFrameLevel(map:GetFrameLevel()+36)
 local x=label(overlay,0,0,76,76,"X","GameFontNormalLarge")
 x:SetJustifyH("CENTER")
 if STANDARD_TEXT_FONT then x:SetFont(STANDARD_TEXT_FONT,46,"THICKOUTLINE") R.fonts.items[x]=nil end
 x:SetTextColor(1,.15,.08) overlay:Hide()
 return overlay
end
local function showHit(b,p)
 if not b.hitNumber then
  local overlay=CreateFrame("Frame",nil,b)
  overlay:SetAllPoints(b) overlay:EnableMouse(false) overlay:SetFrameLevel(map:GetFrameLevel()+24)
  b.hitNumber=label(overlay,-21,-18,73,18,"","GameFontHighlightSmall")
  b.hitNumber:SetJustifyH("CENTER")
  if STANDARD_TEXT_FONT then b.hitNumber:SetFont(STANDARD_TEXT_FONT,12,"THICKOUTLINE") R.fonts.items[b.hitNumber]=nil end
  b.hitPic=place(overlay:CreateTexture(nil,"ARTWORK"),32,8,15,15)
 end
 local hits=p.hits or {}
 local best
 for j=index(hits,t),1,-1 do
  local a=hits[j]
  if t-a[1]>1.15 then break end
  if not best or a[2]>best[2] then best=a end
 end
 local significant=best and best[2]>=math.max(1,math.min(800,(p.maxHP or 8000)*.1))
 b.hitNumber:SetShown(not not significant) b.hitPic:SetShown(not not significant)
 if significant then
  b.hitNumber:SetText("|cffff6e54-"..best[2].."|r")
  b.hitPic:SetTexture(glyph(best[5]))
 end
end
-- Creature display IDs used by the encounter guides. Unknown NPCs keep a skull.
R.addFaces={
 [250079]=136172,[256654]=125159,
 [11262]=397,[267197]=12891,[271308]=146609,[259902]=144154,
 [267629]=171,[265728]=144612,[259911]=142070,[259905]=105317,
 [259906]=2834,[259912]=142071,[272553]=146674,[272552]=146674,
 [261108]=142783,[264530]=144208,[249823]=864,[275929]=864,
 [250082]=136168,[250083]=136169,[250085]=136170,[250084]=136171,
 [265113]=148230,[257495]=140148,[254472]=136184,[250077]=136184,
 [256819]=143315,[274411]=147737,[250081]=136165,[250080]=136166,
 [261790]=148997,[264138]=144015,[250071]=140324,[265464]=136065,
 [250073]=136173,[254161]=138056,[254160]=138055,[270731]=139672,
 [257210]=141876,[256746]=16213,[260433]=147737
}
function R.addBadge(b)
 local badge=CreateFrame("Frame",nil,b)
 badge:SetAllPoints(b) badge:EnableMouse(false)
 b.badge=badge
 local corners={{0,16},{16,0},{0,-16},{-16,0},{0,16}}
 for pass=1,2 do
  for i=1,4 do
   local edge=badge:CreateLine(pass==1 and "BACKGROUND" or "BORDER")
   edge:SetStartPoint("CENTER",badge,corners[i][1],corners[i][2])
   edge:SetEndPoint("CENTER",badge,corners[i+1][1],corners[i+1][2])
   if pass==1 then edge:SetThickness(7) edge:SetColorTexture(.12,.015,.01,1)
   else edge:SetThickness(3) edge:SetColorTexture(1,.19,.08,1) end
  end
 end
 b.face=place(badge:CreateTexture(nil,"ARTWORK"),.5,.5,20,20)
 local mask=badge:CreateMaskTexture()
 mask:SetAllPoints(b.face)
 mask:SetTexture(base.."Mask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
 b.face:AddMaskTexture(mask)
 b.faceID=-1
end
function R.selectExtra(unit)
 selected=false
 if R.extra and R.extra.unit==unit then R.extra=nil refresh() return end
 local id
 for j,u in ipairs(D.units) do if unit==u then id=j break end end
 if not id then return end
 local p={name=unit.name.." #"..id,boss=true,unit=unit,spells={casts={}},swings={casts={}}}
 for _,a in ipairs(D.other or {}) do
  local src,target=a[4]:match("^(.-) → (.*)$")
  local match=a[5]==id
  if not a[5] and src==unit.name and a[1]>=unit.born and a[1]<=unit.last+.01 then
   match=true
   for _,u in ipairs(D.units) do
    if u~=unit and u.name==src and a[1]>=u.born and a[1]<=u.last+.01 then match=false break end
   end
  end
  if match and a[2]~=1 then
   local dest=a[3]=="평타" and p.swings.casts or p.spells.casts
   dest[#dest+1]={a[1],a[2],a[3],target or a[4]}
  end
 end
 R.extra=p
 refresh()
end
local function renderExtras()
 local n=0
 for _,u in ipairs(D.units or {}) do
  if not u.main and t>=u.born and (u.dead<0 and t<=u.last+3 or u.dead>=0 and t<u.dead) then
   local a=u.points[index(u.points,t)]
   if (not a or a[2]==0 and a[3]==0) and u.totem then a=u.ownerPoint end
   if a and (a[2]~=0 or a[3]~=0) then
    n=n+1
    local b=nonplayers[n]
    if not b then
     b=CreateFrame("Button",nil,map) nonplayers[n]=b R.addBadge(b)
     b:SetScript("OnClick",function(self) R.selectExtra(self.unit) end)
     b.chosen=label(b,-7,-28,35,16,"|cffffd453▼|r")
     b.chosen:SetJustifyH("CENTER")
     b.bg=box(b,0,0,21,21,.7,.16,.12)
     b.icon=place(b:CreateTexture(nil,"ARTWORK"),2,2,17,17)
     b:EnableMouseWheel(true) b:SetScript("OnMouseWheel",zoomWheel)
     b:SetScript("OnEnter",function(self)
      GameTooltip:SetOwner(self,"ANCHOR_TOP") GameTooltip:SetText(self.unit.name)
      GameTooltip:AddLine(self.unit.totem and L.TOTEM or L.ADD)
      if self.approx then GameTooltip:AddLine(L.SUMMON_ESTIMATE) end
      GameTooltip:Show()
     end)
     b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    b.chosen:SetShown(R.extra~=nil and R.extra.unit==u)
    b.unit=u b.approx=a==u.ownerPoint
    local x,y=xy(a[2],a[3])
    place(b,x-10,y-10,21,21)
    b.bg:SetShown(u.totem) b.icon:SetShown(u.totem) b.badge:SetShown(not u.totem)
    if u.totem then
     b.bg:SetColorTexture(.2,.7,.9,1) b.icon:SetTexture(u.icon>0 and glyph(u.icon) or 136114)
    else
     local id=u.portrait or R.addFaces[u.npc]
     if b.faceID~=(id or 0) then paintFace(b.face,id) b.faceID=id or 0 end
    end
    b:SetAlpha(b.approx and .65 or .95) b:Show()
   end
  end
 end
 for j=n+1,#nonplayers do nonplayers[j]:Hide() end
end
local function prepareUnits()
 for _,p in ipairs(people) do
  p.maxHP=0
  for _,pt in ipairs(p.points) do p.maxHP=math.max(p.maxHP,pt[5]) end
 end
 for _,i in ipairs(R.bosses) do people[i].ended=D.killed and math.max(0,D.duration-.005) or nil end
 for k,u in ipairs(D.units or {}) do
  u.main=false
  for _,i in ipairs(R.bosses) do
   local p=people[i]
   if p.unit==k or (p.unit and p.npc==u.npc) or (not p.unit and u.name==p.name) then
    u.main=true
    if u.dead>=0 and (not p.unit or p.unit==k) then p.ended=u.dead end
   end
  end
  if u.totem and u.owner~="" then
   for _,p in ipairs(people) do if p.guid==u.owner then u.ownerPoint=closest(p,u.born,3) end end
  end
 end
end
prepareUnits()

local function recentTarget(person)
 local list=person.attackTargets
 local a=list[index(list,t)]
 if a and t-a[1]<=5 then return a[2] end
 return ""
end
local function actorTargets(person,targets)
 local recent={}
 person.attackTargets=recent
 local actions,casts=person.actions,person.casts
 for i,a in ipairs(actions) do
  local who
  if a[3]=="평타" then
   who=a[4]:match("^(.-)%s%s") or a[4]
  elseif a[3]:find("^시전 성공") or a[3]:find("^시전 시작") then
   who=a[4]
  end
  if who and who~="" and who~="nil" and who~=person.name then
   recent[#recent+1]={a[1],who}
  end
  if a[3]:find("^시전 성공") then
   local name=a[3]:gsub("^시전 성공%s+","")
   local names,seen={},{}
   for k=i+1,#actions do
    local h=actions[k]
    if h[1]-a[1]>3.5 then break end
    if h[3]==a[3] then break end
    if h[3]:find("^피해") and h[3]:gsub("^피해%s+","")==name then
     local who=h[4]:match("^(.-)%s%s") or h[4]
     if who~="" and not seen[who] then names[#names+1]=who seen[who]=true end
    end
   end
   local direct=a[4]~="" and a[4] or nil
   local text=direct and (L.TARGET.."  ")..direct or #names>0 and (L.VICTIM.."  ")..table.concat(names,", ") or L.NO_TARGET
   local compact=direct or (#names==1 and (L.VICTIM.." ")..names[1] or #names>1 and (L.VICTIM.." ")..#names..L.COUNT or "-")
   a.targetText=text
   for k=index(casts,a[1]),1,-1 do
    local c=casts[k] if c[1]<a[1]-.02 then break end
    if c[2]==a[2] then c.targetText=text break end
   end
   targets[#targets+1]={a[1],a[2],name,text,caption=compact,targetText=text}
  end
 end
end
local function prepareTargets()
 for k=#targets,1,-1 do targets[k]=nil end
 for _,i in ipairs(R.bosses) do
  local p=people[i]
  if i==bossIndex then p.targets=targets end
  actorTargets(p,p.targets)
 end
 R.buildBossRows()
end
function R.buildBossRows()
 R.bars=R.bars or {}
 for _,b in ipairs(R.bars) do b:Hide() end
 local count=#R.bosses
 roster:ClearAllPoints()
 roster:SetPoint("TOPLEFT",F,"TOPLEFT",990,count>1 and -(12+count*40) or -82)
 if count<2 then return end
 for j,i in ipairs(R.bosses) do
  local b=R.bars[j]
  if not b then
   b=button(F,990,8+(j-1)*40,220,38,"",function(self) selectPerson(self.person) end)
   b.hp=box(b,0,0,220,38,.1,.37,.31,1) b.hp:SetDrawLayer("BORDER")
   b.face=place(b:CreateTexture(nil,"ARTWORK"),5,5,28,28)
   b.rim=place(b:CreateTexture(nil,"OVERLAY"),0,0,38,38)
   b.rim:SetTexture(base.."Bezel")
   b.txt:SetJustifyH("LEFT")
   b.detail=label(b,40,19,175,17,"","GameFontHighlightSmall")
   R.bars[j]=b
  end
  b.person=i paintFace(b.face,people[i].portrait or markers[i].display)
 end
end
function R.drawBossRows()
 for j,b in ipairs(R.bars) do
  local visible=tab==1 and #R.bosses>1 and j<=#R.bosses
  b:SetShown(visible)
  if visible then
   local p=people[b.person]
   local v=p.points[index(p.points,t)]
   local dead=p.ended and t>=p.ended
   local frac=not dead and v and v[5]>0 and math.min(1,math.max(0,v[4]/v[5])) or 0
   local w=R.rosterWidth or 220
   b:SetWidth(w) b.bg:SetWidth(w) b.hp:SetWidth(math.max(.01,w*frac)) b.hp:SetShown(frac>0)
   place(b.txt,40,1,w-46,18) fitName(b.txt,p.name,w-46,selected and sel==b.person)
   b.detail:SetWidth(w-46)
   local tag=recentTarget(p)
   b.detail:SetText(dead and "|cffff6054X  "..L.KILL.."|r" or (v and string.format("%.1f%%  ",frac*100) or "- ")..tag)
   b.face:SetDesaturated(not not dead)
  end
 end
end

prepareTargets()

local hovered
local function tipClose(b)
 if hovered==b then
  hovered=nil
  if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
 end
end
local function describe(id)
 local get=C_Spell and C_Spell.GetSpellDescription or GetSpellDescription
 if not get or not id or id<=0 or id==6603 then return end
 local ok,text=pcall(get,id)
 if not ok or type(text)~="string" or (issecretvalue and issecretvalue(text)) then return end
 text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|T.-|t",""):gsub("%s+"," ")
 if not text:find("%S") then return end
 local n=0
 for i in text:gmatch("()[%z\1-\127\194-\244]") do
  n=n+1
  if n>110 then return text:sub(1,i-1).."…" end
 end
 return text
end
local function tipOpen(b,retry)
 local a=b.tipData
 if not a and b.fullName then hovered=b GameTooltip:SetOwner(b,"ANCHOR_TOP") GameTooltip:SetText(b.fullName) GameTooltip:Show() return end
 if not a then return end
 hovered=b
 local aura=b.tipKind=="aura"
 local id=aura and a[3] or a[2]
 local title=aura and (a[4].."  ×"..a[5]) or eventText(a[3])
 local desc=describe(id)
 GameTooltip:SetOwner(b,"ANCHOR_TOP")
 GameTooltip:SetText(title,1,.83,.46)
 if desc then GameTooltip:AddLine(desc,.95,.95,.95,true) end
 if R.activeLocale=="koKR" and R.barrow[D.encounter] and R.barrow[D.encounter][id] then
  local note=R.barrowNotes[id]
  GameTooltip:AddLine(L.BARROW_SKILL.."   ·   ID "..id,1,.78,.42,true)
  if note then GameTooltip:AddLine(note,1,.87,.66,true) end
 end
 if R.onyxia.active(D) and R.onyxia.notes[id] and (not GetLocale or GetLocale()=="koKR") then GameTooltip:AddLine(R.onyxia.notes[id],1,.78,.42,true) end
 if a.details then
  for _,hit in ipairs(a.details) do
   GameTooltip:AddLine(clock(hit[1]).."  "..eventText(hit[4]),.5,.88,1,true)
  end
 elseif aura then
  GameTooltip:AddLine(a[6].." → "..short(people[b.tipPerson]),.5,.88,1,true)
  GameTooltip:AddLine(string.format(L.AURA_TIME,eventText(a[7]),a[1],a[2]),1,.75,.59)
 else
  GameTooltip:AddLine(clock(a[1]).."  "..(a.targetText or eventText(a[4])),.5,.88,1,true)
 end
 GameTooltip:Show()
 if not desc and id and id>0 and id~=6603 and not retry and C_Timer and C_Spell and C_Spell.RequestLoadSpellData then
  pcall(C_Spell.RequestLoadSpellData,id)
  C_Timer.After(.35,function()
   if hovered==b and b.tipData==a and GameTooltip:IsOwned(b) then tipOpen(b,true) end
  end)
 end
end
local function attachTip(b)
 b:SetScript("OnEnter",function(self) tipOpen(self,false) end)
 b:SetScript("OnLeave",tipClose)
 b:SetScript("OnHide",tipClose)
end
local function tipSet(b,kind,a,person)
 if b.tipData==a and b.tipKind==kind and b.tipPerson==person then return end
 b.tipKind=kind b.tipData=a b.tipPerson=person
 if hovered==b then
  if a then tipOpen(b,false) else tipClose(b) end
 end
end

local function auraLane(b,lane)
 local n=0
 for _,a in ipairs(lane.segments) do
  if a[1]>t+10 then break end
  if a[2]>=t-10 then
   n=n+1
   local v=b.bars[n]
   if not v then
    v=button(b,0,0,10,19,"",function(self) playing=false seek(self.seg[1]) end)
    attachTip(v)
    b.bars[n]=v
   end
   local x=535+39*math.max(-10,a[1]-t)
   local w=math.max(2,535+39*math.min(10,a[2]-t)-x-1)
   v.seg=a v.person=lane.person tipSet(v,"aura",a,lane.person)
   place(v,x,2,w,19) v.bg:SetSize(w,19) v.txt:SetWidth(math.max(1,w-6))
   local live=a[1]<=t and t<a[2]
   v.bg:SetColorTexture(.84,live and .33 or .18,.31,live and 1 or .66)
   v.txt:SetText(w>115 and a[4].." ×"..a[5] or w>24 and "×"..a[5] or "")
   v:Show()
  end
 end
 for k=n+1,#b.bars do b.bars[k]:Hide() end
end
local stats={page=0}
local function grouped(x)
 local s=tostring(math.floor(x+.5))
 return (s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function calculate()
 local start,stop=stats.lo*D.duration,stats.hi*D.duration
 local full=stats.low<=0 and stats.high>=1
 local windows,merged={},{}
 local seconds=full and stop-start or 0
 if not full then
  for id,on in pairs(stats.checked) do
   if on then
    local u=D.units[id]
    local ranges={}
    windows[id]=ranges
    for j,a in ipairs(u.points) do
     local hp=a[5]>0 and a[4]/a[5] or -1
     local l=math.max(start,a[1])
     local r=math.min(stop,u.points[j+1] and u.points[j+1][1] or (u.dead>=0 and u.dead or u.last))
     if hp>0 and hp>=stats.low-.000001 and hp<=stats.high+.000001 and r>l then
      if #ranges>0 and ranges[#ranges][2]==l then ranges[#ranges][2]=r
      else
       local v={l,r}
       ranges[#ranges+1]=v merged[#merged+1]=v
      end
     end
    end
   end
  end
  -- Count overlapping target windows only once.
  table.sort(merged,function(a,b) return a[1]<b[1] end)
  local edge=start
  for _,v in ipairs(merged) do
   if v[2]>edge then seconds=seconds+(v[2]-math.max(edge,v[1])) edge=v[2] end
  end
 end
 local scores,total={},0
 for _,p in ipairs(people) do
  if not p.boss then
   local amount,cursors=0,{}
   for _,hit in ipairs(p.dealt or {}) do
    local at,id=hit[1],hit[3]
    if at>=start and at<=stop and (stats.all or stats.checked[id]) then
     if full then amount=amount+hit[2]
     elseif windows[id] then
      local ranges,k=windows[id],cursors[id] or 1
      while ranges[k] and at>=ranges[k][2] and ranges[k][2]<D.duration do k=k+1 end
      cursors[id]=k
      if ranges[k] and at>=ranges[k][1] then amount=amount+hit[2] end
     end
    end
   end
   total=total+amount
   scores[#scores+1]={name=short(p),amount=amount,dps=seconds>0 and amount/seconds or 0}
  end
 end
 table.sort(scores,function(a,b) if a.amount==b.amount then return a.name<b.name end return a.amount>b.amount end)
 stats.seconds=seconds stats.scores=scores stats.total=total stats.dirty=false
end
local function resetStats()
 stats.page=0 stats.lo=0 stats.hi=1 stats.low=0 stats.high=1 stats.checked={} stats.all=true stats.count=0
 stats.names={[0]=L.ALL_ENEMIES} stats.options={0} stats.dirty=true
 local totals={}
 for _,p in ipairs(people) do for _,h in ipairs(p.dealt or {}) do totals[h[3]]=(totals[h[3]] or 0)+h[2] end end
 for i,u in ipairs(D.units or {}) do
  if u.enemy then
   local hp=0 for _,a in ipairs(u.points) do hp=math.max(hp,a[5]) end
   u.peak=hp
   stats.names[i]=u.name.." #"..i
   if totals[i] then stats.options[#stats.options+1]=i end
  end
 end
 local function rank(a,b)
  local x,y=D.units[a],D.units[b]
  local ax=x and (x.main and 1e12 or x.peak) or 1e14
  local ay=y and (y.main and 1e12 or y.peak) or 1e14
  if ax==ay then return a<b end
  return ax>ay
 end
 table.sort(stats.options,rank)
 stats.count=#stats.options-1
 for i=2,#stats.options do stats.checked[stats.options[i]]=true end
 if stats.close then stats.close() end
end
resetStats()
local dpsView=place(CreateFrame("Frame",nil,F),18,82,946,582)
skin.tint(box(dpsView,0,0,946,582,.066,.059,.05),.066,.059,.05,.035,.065,.10)
do
 local menu=CreateFrame("Frame",nil,dpsView)
 menu:SetFrameLevel(dpsView:GetFrameLevel()+20)
 menu:EnableMouse(true) menu:EnableMouseWheel(true)
 local rows,mode,offset={},nil,0
 local cover=place(CreateFrame("Button",nil,dpsView),0,0,946,582)
 cover:SetFrameLevel(dpsView:GetFrameLevel()+18)
 local function close() mode=nil menu:Hide() cover:Hide() end
 stats.close=close
 cover:SetScript("OnClick",close)
 dpsView:SetScript("OnHide",close)
 close()
 local function list() return stats.options end
 local function paint()
  if not mode then return end
  local items=list()
  place(menu,12,37,730,26*math.min(#items,11)+22)
  for i,b in ipairs(rows) do
   local id=items[i+offset]
   b.id=id
   if id then
    local on=(id==0 and stats.all) or stats.checked[id]
    active(b,on)
    b.mark:SetShown(on or false)
    fitName(b.txt,stats.names[id],692,false)
    b:Show()
   else b:Hide() end
  end
  menu.footer:SetText((offset+1).." - "..math.min(offset+11,#items).." / "..#items)
 end
 local function pick(b)
  local id=b.id
  if id==0 then
   stats.all=not stats.all
   stats.count=stats.all and #stats.options-1 or 0
   for i=2,#stats.options do stats.checked[stats.options[i]]=stats.all end
  else
   stats.checked[id]=not stats.checked[id]
   stats.count=stats.count+(stats.checked[id] and 1 or -1)
   stats.all=stats.count==#stats.options-1
  end
  stats.page=0 stats.dirty=true paint() refresh()
 end
 local bg=menu:CreateTexture(nil,"BACKGROUND") bg:SetAllPoints() bg:SetColorTexture(.03,.06,.09,1)
 menu.footer=menu:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 menu.footer:SetPoint("BOTTOM",0,5)
 for i=1,11 do
  local b=button(menu,0,(i-1)*26,730,25,"",pick)
  place(b.txt,31,0,692,25) b.txt:SetJustifyH("LEFT")
  local edge=place(b:CreateTexture(nil,"ARTWORK"),8,5,15,15)
  edge:SetColorTexture(.7,.8,.85,1)
  local inner=place(b:CreateTexture(nil,"ARTWORK",nil,1),9,6,13,13)
  inner:SetColorTexture(.04,.09,.13,1)
  b.mark=place(b:CreateTexture(nil,"OVERLAY"),5,2,21,21)
  b.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  rows[i]=b
 end
 menu:SetScript("OnMouseWheel",function(_,delta)
  offset=math.max(0,math.min(#list()-11,offset-delta*3)) paint()
 end)
 local function toggle(key)
  if key==mode then close() return end
  mode=key offset=0
  if #list()==0 then close() return end
  cover:Show() menu:Show() paint()
 end
 stats.rows=rows
 stats.destButton=button(dpsView,12,8,730,28,"",function() toggle("dest") end)
 do local b=stats.destButton
  b:SetFrameLevel(dpsView:GetFrameLevel()+19)
  place(b.txt,8,0,690,28)
  label(b,704,0,24,28,"▼")
 end
 button(dpsView,752,8,182,28,L.RESET,function() resetStats() refresh() end):SetFrameLevel(dpsView:GetFrameLevel()+19)
end
local function createRange(y,name,low,high,reverse)
 local title=label(dpsView,12,y,252,30,name)
 local b=place(CreateFrame("Button",nil,dpsView),275,y,650,30)
 box(b,0,12,650,6,.17,.26,.33)
 local span=skin.tint(box(b,0,11,650,8,.86,.59,.2),.86,.59,.2,.11,.68,.63)
 local left=skin.tint(box(b,0,5,8,20,1,.82,.38),1,.82,.38,.5,1,.9)
 local right=skin.tint(box(b,642,5,8,20,1,.82,.38),1,.82,.38,.5,1,.9)
 local function drag()
  local x=GetCursorPosition()/b:GetEffectiveScale()
  local v=math.min(1,math.max(0,(x-b:GetLeft())/650))
  if reverse then v=math.floor((1-v)*100+.5)/100 end
  if not b.side then b.side=math.abs(v-stats[low])<math.abs(v-stats[high]) and low or high end
  if b.side==low then stats[low]=math.min(v,stats[high]-.001) else stats[high]=math.max(v,stats[low]+.001) end
  stats.dirty=true refresh()
 end
 b:SetScript("OnMouseDown",function(self) self.side=nil drag() self:SetScript("OnUpdate",function() if IsMouseButtonDown("LeftButton") then drag() else self:SetScript("OnUpdate",nil) end end) end)
 b:SetScript("OnMouseUp",function(self) self:SetScript("OnUpdate",nil) self.side=nil end)
 b:SetScript("OnHide",function(self) self:SetScript("OnUpdate",nil) self.side=nil end)
 return function()
  local lo,hi=stats[low],stats[high]
  local a=reverse and 1-hi or lo local z=reverse and 1-lo or hi
  place(span,a*650,11,math.max(1,(z-a)*650),8)
  place(left,a*650-4,5,8,20) place(right,z*650-4,5,8,20)
  title:SetText(name.."   "..(reverse and string.format("%.0f%% → %.0f%%",hi*100,lo*100) or clock(lo*D.duration).." ~ "..clock(hi*D.duration)))
 end
end
local timeRange=createRange(42,L.TIME_RANGE,"lo","hi",false)
local hpRange=createRange(74,L.HP_RANGE,"low","high",true)
local dpsInfo=label(dpsView,12,108,924,26,"")
local scoreRows={}
local function scoreCell(y)
 local f=place(CreateFrame("Frame",nil,dpsView),10,y,914,24)
 local bar=box(f,0,0,1,23,.06,.29,.32,.8)
 local name=label(f,8,0,300,24,"")
 local dmg=label(f,320,0,225,24,"") dmg:SetJustifyH("RIGHT")
 local rate=label(f,560,0,185,24,"") rate:SetJustifyH("RIGHT")
 local share=label(f,765,0,145,24,"") share:SetJustifyH("RIGHT")
 return function(s)
  f:SetShown(s~=nil) if not s then return end
  local header=s==true
  if header then name:SetText(L.PLAYER) dmg:SetText(L.DAMAGE_AMOUNT) rate:SetText(L.DPS) share:SetText(L.SHARE) bar:Hide() return end
  fitName(name,s.name,300,false)
  dmg:SetText(grouped(s.amount)) rate:SetText("|cff76ead7"..grouped(s.dps).."|r")
  share:SetText(string.format("%.1f%%",100*s.amount/math.max(1,stats.total)))
  bar:SetWidth(math.max(.01,914*s.amount/math.max(1,stats.scores[1].amount))) bar:SetShown(s.amount>0)
 end
end
scoreCell(136)(true)
for j=1,17 do scoreRows[j]=scoreCell(161+math.floor(24.7*(j-1))) end
dpsView:EnableMouseWheel(true)
dpsView:SetScript("OnMouseWheel",function(_,v) stats.page=math.max(0,math.min(#stats.scores-#scoreRows,stats.page-3*v)) refresh() end)
local function showStats()
 if stats.dirty then calculate() end
 stats.page=math.max(0,math.min(stats.page,#stats.scores-#scoreRows))
 R.syncDpsScroll(#stats.scores,#scoreRows)
 local caption=stats.all and L.ALL_ENEMIES or string.format(L.SELECTED_COUNT,stats.count,#stats.options-1)
 if stats.count==1 and not stats.all then
  for id,on in pairs(stats.checked) do if on then caption=stats.names[id] break end end
 end
 fitName(stats.destButton.txt,L.DAMAGE_TARGET.."   "..caption,690,false)
 timeRange() hpRange()
 dpsInfo:SetText(not D.units and L.EXPORT_AGAIN or stats.seconds<=0 and L.MISSING_HP or string.format(L.DPS_RESULT,stats.seconds,grouped(stats.total),grouped(stats.total/stats.seconds)))
 for j,row in ipairs(scoreRows) do row(stats.scores[j+stats.page]) end
end

local rows={}
for i=1,24 do
 local b=button(area,4,(i-1)*24+3,938,23,"",function(self) if self.fn then self.fn() end end)
 b.altRow=i%2==0
 attachTip(b)
 b.txt:SetJustifyH("LEFT") b.icons={} b.bars={} b.damage={}
 b.mid=box(b,534,0,2,23,.3,.92,.8) rows[i]=b
end
area:EnableMouseWheel(true)
area:SetScript("OnMouseWheel",function(_,v) if tab~=1 then R.manual=true offset=math.max(0,offset-v*3) refresh() end end)
do
 local function makeScroll(parent,yPos,dps)
 local track=place(CreateFrame("Button",nil,parent),928,yPos,16,576)
 if dps then R.dpsScroll=track else R.logScroll=track end
 track:SetFrameLevel(parent:GetFrameLevel()+5)
 track:EnableMouseWheel(true)
 track:SetScript("OnMouseWheel",parent:GetScript("OnMouseWheel"))
 local rail=box(track,2,0,12,576,.025,.03,.04)
 local thumb=skin.tint(box(track,3,0,10,30,.71,.48,.21),.71,.48,.21,.17,.73,.65)
 thumb:SetDrawLayer("ARTWORK")
 local grip={}
 for i=1,3 do
  grip[i]=box(track,5,0,6,1,.09,.08,.07)
  grip[i]:SetDrawLayer("OVERLAY")
 end
 local top,size,grab=0,0,nil
 local length,maximum=576,0
 local function cursor()
  local _,y=GetCursorPosition()
  return track:GetTop()-y/track:GetEffectiveScale()
 end
 local function stop()
  grab=nil track:SetScript("OnUpdate",nil)
 end
 local function move()
  if not grab or not IsMouseButtonDown("LeftButton") then stop() return end
  local f=math.max(0,math.min(1,(cursor()-grab)/(length-size)))
  local target=math.floor(f*maximum+.5)
  if dps then
   if target~=stats.page then stats.page=target refresh() end
  elseif target~=offset then R.manual=true offset=target refresh() end
 end
 track:SetScript("OnMouseDown",function(_,key)
  if key~="LeftButton" then return end
  local y=cursor()
  grab=y>=top and y<=top+size and y-top or size/2
  track:SetScript("OnUpdate",move) move()
 end)
 track:SetScript("OnMouseUp",stop)
 track:SetScript("OnHide",stop)
 return function(count,limit)
  length=dps and 420 or 576 maximum=count-limit
  local visible=(dps and tab==8 or not dps and (tab==6 or tab==4)) and maximum>0
  track:SetShown(visible)
  if not visible then stop() return end
  track:SetHeight(length) rail:SetHeight(length)
  size=math.max(30,length*limit/count)
  top=(length-size)*(dps and stats.page or offset)/maximum
  place(thumb,3,top,10,size)
  for i,o in ipairs(grip) do place(o,5,top+size/2+(i-2)*4,6,1) end
 end
 end
 R.syncLogScroll=makeScroll(area,3,false)
 R.syncDpsScroll=makeScroll(dpsView,161,true)
end

R.selectHint=label(F,18,563,946,30,L.SELECT_TIMELINE)
R.selectHint:SetJustifyH("CENTER")
skin.watch(function(modern)
 if modern then R.selectHint:SetTextColor(.52,.89,.85) else R.selectHint:SetTextColor(1,.83,.45) end
end)
local caption=label(skin.title,18,456,946,24,"")
local strip=place(CreateFrame("Frame",nil,F),18,482,946,114)
strip:SetFrameLevel(F:GetFrameLevel()+12)
strip:SetClipsChildren(true) skin.tint(box(strip,0,0,946,114,.088,.079,.066),.088,.079,.066,.05,.093,.141)
local now=box(strip,472,0,2,38,.35,1,.84) now:SetDrawLayer("OVERLAY")
do
 local ruler=place(CreateFrame("Frame",nil,strip),0,80,946,34)
 ruler:EnableMouse(false)
 box(ruler,109,0,728,1,.34,.36,.38)
 local ticks={}
 for j=-6,6 do
  local x=473+j*54
  local tick=box(ruler,x,0,1,5,.6,.6,.6)
  local text=label(ruler,x-41,6,82,22,"","GameFontHighlightSmall")
  text:SetJustifyH("CENTER")
  if j==0 then text:SetTextColor(1,.81,.34) else text:SetTextColor(.68,.7,.75) end
  ticks[j]={tick,text}
 end
 R.bossRuler=ruler
 function R.updateRuler(boss)
  ruler:SetShown(boss)
  now:SetHeight(boss and 80 or 38)
  if not boss then return end
  for j=-6,6 do
   local at=t+j
   local visible=at>=0 and at<=D.duration
   local pair=ticks[j]
   pair[1]:SetShown(visible)
   pair[2]:SetShown(visible and j%2==0)
   if visible and j%2==0 then pair[2]:SetText(clock(at)) end
  end
 end
end
local function icon(parent,pool,n,a,x,y,size)
 local b=pool[n]
 if not b then
  b=CreateFrame("Button",nil,parent) pool[n]=b
  b.tex=b:CreateTexture(nil,"ARTWORK") b.tex:SetAllPoints()
  attachTip(b)
  b:SetScript("OnClick",function(self) playing=false seek(self.a[1]) end)
 end
 tipSet(b,"spell",a) b.a=a b.x=x place(b,x,y,size,size)
 b.tex:SetTexture(glyph(a[2])) b:Show()
end
local bossIcons={}
local function showBossSpells(pin,left,top,height)
 local p=people[pin.actor]
 local list=p.spells.casts
 if #list==0 then list=p.casts end
 p.icons=pin.actor==bossIndex and bossIcons or pin.extraIcons
 if type(p.icons)~="table" then pin.extraIcons={} p.icons=pin.extraIcons end
 local bossIcons=p.icons
 local meter=R.castMeter(pin,p)
 local rowY=math.max(38-top,math.min(24,height-top+10-(meter and 19 or 0)))
 local seen,shown={},0
 for j=index(list,t),1,-1 do
  local a=list[j]
  if t-a[1]>12 and not meter or shown>=3 then break end
  local key=a[3]:gsub("^%S+%s+%S+%s+","")
  if a[3]:find("^차단") then key=a[3]:gsub("^차단%s+","") end
  if not seen[key] then
   seen[key]=true
   if not a[3]:find("^시전 실패") and not a[3]:find("^차단") then
    shown=shown+1
    local b=bossIcons[shown]
    if not b then
     b=CreateFrame("Button",nil,pin) bossIcons[shown]=b b:SetFrameLevel(map:GetFrameLevel()+4)
     b.bg=box(b,0,0,28,28,.1,.1,.1)
     b.pic=place(b:CreateTexture(nil,"ARTWORK"),2,2,24,24)
     b.pic:SetTexCoord(.06,.94,.06,.94)
     b:EnableMouseWheel(true) b:SetScript("OnMouseWheel",zoomWheel)
     attachTip(b)
     b:SetScript("OnClick",function(self)
      playing=false sel=pin.actor selected=true seek(self.tipData[1])
     end)
    end
    if b.tipData~=a then
     tipSet(b,"spell",a)
     b.pic:SetTexture(glyph(a[2]))
    end
    local dx=left>817 and -31*shown or 79+31*(shown-1)
    place(b,dx,rowY,28,28)
    if a[3]:find("^시전 시작") then b.bg:SetColorTexture(1,.68,.13,1)
    else b.bg:SetColorTexture(.13,.1,.07,1) end
    b:SetAlpha(shown==1 and 1 or .83)
    b:Show()
   end
  end
 end
 for i=shown+1,#bossIcons do bossIcons[i]:Hide() end
 if meter then
  place(meter,left>817 and -93 or 79,rowY+30,90,17)
  meter:Show()
 end
end
local pool,effects,melee={},{},{}
local none=label(strip,112,42,240,36,L.NO_DEBUFF)
local auraTitle=label(strip,12,42,86,36,("|cffff9b86"..L.DEBUFF.."|r"))
local castTitle=label(strip,12,0,86,36,L.ABILITY)
local hitPool={}
local hitTitle=label(strip,12,81,88,28,("|cffff8779"..L.TAKEN.."|r"))
local hitLine=box(strip,472,81,2,30,1,.74,.55)
local function incoming(parent,pool,person,center,spacing,range,y,h,pinned)
 local t=pinned or t
 local hits=people[person].hits or {}
 local shown=0
 local i=index(hits,t-range)+1
 local stop=index(hits,pinned and t+.005 or t+range)
 local final=pinned and stop>0 and t-hits[stop][1]<=3.005 and stop or nil
 while i<=stop do
  local first=i local time=hits[i][1] local sum=0
  while i<=stop and (i==first or i~=final) and hits[i][1]-time<1 do
   sum=sum+hits[i][2] i=i+1
  end
  shown=shown+1
  local v=pool[shown]
  if not v then
   v=button(parent,0,y,spacing-1,h,"",function(self)
    playing=false selected=true sel=self.person seek(self.hits[self.first][1])
   end)
   v.txt:SetFontObject("GameFontHighlightSmall")
   v.pic=place(v:CreateTexture(nil,"ARTWORK"),1,1,h-2,h-2)
   v:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_TOP")
    GameTooltip:SetText(short(people[self.person])..("   ·   "..L.TAKEN.." ")..self.total)
    for n=self.first,self.last do
     local a=self.hits[n]
     GameTooltip:AddLine("|T"..glyph(a[5])..":15|t "..string.format(L.HIT_TIME,a[1],a[4],eventText(a[3]),a[2]),1,.75,.63)
     local desc=describe(a[5])
     if desc and n==self.first then GameTooltip:AddLine(desc,.85,.9,1,true) end
    end
    GameTooltip:Show()
   end)
   v:SetScript("OnLeave",function() GameTooltip:Hide() end)
   pool[shown]=v
  end
  v.first=first v.last=i-1 v.hits=hits v.person=person v.total=sum
  local last=first==final
  local x=center+(time-t)*spacing-spacing/2
  if final and not last then x=math.min(x,center+(hits[final][1]-t)*spacing-spacing*1.5) end
  place(v,x,y,spacing-1,h)
  if not v.rtBorder or type(v.rtBorder)~="table" then
   v.rtBorder={}
   for _,edge in ipairs({{0,0,spacing-1,2},{0,h-2,spacing-1,2},{0,0,2,h},{spacing-3,0,2,h}}) do
    local line=box(v,edge[1],edge[2],edge[3],edge[4],1,.1,.08,1)
    line:SetDrawLayer("OVERLAY",3)
    table.insert(v.rtBorder,line)
   end
  end
  for _,line in ipairs(v.rtBorder) do line:SetShown(last) end
  v.bg:SetColorTexture(sum>=3000 and .79 or .53,.13,.11,1)
  local top=first
  for k=first+1,i-1 do if hits[k][2]>hits[top][2] then top=k end end
  v.pic:SetTexture(glyph(hits[top][5]))
  place(v.pic,1,1,h-2,h-2)
  v.pic:SetAlpha(.77)
  place(v.txt,1,0,spacing-3,h)
  v.txt:SetJustifyH("RIGHT")
  if STANDARD_TEXT_FONT then v.txt:SetFont(STANDARD_TEXT_FONT,11,"THICKOUTLINE") R.fonts.items[v.txt]=nil end
  v.txt:SetText(last and ("-"..grouped(sum)) or tostring(sum))
  v:Show()
 end
 for j=shown+1,#pool do pool[j]:Hide() end
end
local function drawTargets(b,targets)
 b.targets=b.targets or {}
 local n=0
 for j=index(targets,t-10)+1,#targets do
  local a=targets[j] if a[1]>t+10 then break end
  local future=targets[j+1]
  local width=math.min(108,math.max(18,(future and (future[1]-a[1])*39 or 108)-2))
  if not future or future[1]-a[1]>.15 then
   local x=math.max(145,535+(a[1]-t)*39-8)
   width=math.min(width,936-x)
   n=n+1
   local v=b.targets[n]
   if not v then
    v=button(b,0,1,80,21,"",function(self) playing=false seek(self.tipData[1]) end)
    b.targets[n]=v attachTip(v) v.txt:SetFontObject("GameFontHighlightSmall")
    v.bg:SetColorTexture(.08,.29,.34,1)
   end
   place(v,x,1,width,21) v.bg:SetWidth(width)
   fitName(v.txt,a.caption,width-6,false)
   tipSet(v,"spell",a) v:Show()
  end
 end
end

local function sequence(parent,pool,p,center,spacing,size,range,lanes,pinned)
 local t=pinned or t
 local n=0 local last={}
 for i=index(p.casts,t-range)+1,#p.casts do
  local a=p.casts[i] if a[1]>(pinned and t+.005 or t+range) then break end
  local x=center+(a[1]-t)*spacing-size/2
  local lane=1
  while lane<lanes and last[lane] and x-last[lane]<size do lane=lane+1 end
  last[lane]=x n=n+1 icon(parent,pool,n,a,x,2+(lane-1)*(size+1),size)
 end
 for i=n+1,#pool do pool[i]:Hide() end
end
local play=button(F,18,628,84,31,L.PLAY,function() if t>=D.duration then t=0 end R.manual=false playing=not playing refresh() end)
button(F,108,628,58,31,L.BACK,function() seek(t-5) end)
button(F,172,628,58,31,L.FORWARD,function() seek(t+5) end)
local speed=button(F,236,628,58,31,"1x",function(self) rate=rate==2 and .5 or rate*2 self.txt:SetText(rate.."x") end)
local stamp=label(F,310,628,180,31,"")
table.insert(skin.footer,stamp)
local lastDeath=0
local function deathStart(at) return math.max(0,at-3) end
local function jumpDeath(n)
 local fall=D.falls[n] if not fall then return end
 for k,p in ipairs(people) do
  if p.name==fall[2] then
   sel=k selected=true tab=1 playing=false
   offset=0
   seek(deathStart(fall[1])) lastDeath=n return
  end
 end
end
button(F,500,628,130,31,L.FIRST_DEATH,function() jumpDeath(1) end)
button(F,636,628,105,31,L.NEXT_DEATH,function()
 local prev=D.falls[lastDeath]
 local n=prev and t>=deathStart(prev[1]) and t<=prev[1] and lastDeath+1 or index(D.falls,t)+1
 if n>#D.falls then n=1 end
 jumpDeath(n)
end)
button(F,747,628,105,31,L.PREV_UNIT,function() selectPerson((sel-2)%#people+1) end)
button(F,858,628,106,31,L.NEXT_UNIT,function() selectPerson(sel%#people+1) end)
local bar=place(CreateFrame("Button",nil,F),18,600,946,22)
bar:SetFrameLevel(F:GetFrameLevel()+13)
skin.tint(box(bar,0,8,946,6,.21,.2,.18),.21,.2,.18,.16,.24,.31)
table.insert(skin.footer,bar)
local fill=skin.tint(box(bar,0,8,1,6,.855,.67,.328),.855,.67,.328,.2,.82,.72)
fill:SetDrawLayer("BORDER")
local deathPins={}
function R.metricTip(frame)
 local row,k=frame.row,frame.col
 if not row then return end
 local p=row.player
 local tip=GameTooltip
 tip:SetOwner(frame,"ANCHOR_RIGHT")
 tip:SetText(row[1].."   "..row.head[k].."   "..row[k])
 local function icon(id)
  return "|T"..glyph(id)..":16:16|t "
 end
 if k==7 then
  for _,death in ipairs(row.falls) do
   local at=death[1]
   tip:AddLine(clock(at).."   "..(L.PRE_DEATH or "사망 직전 3초"),1,.55,.3)
   local hits={}
   for _,h in ipairs(p.hits or {}) do
    if h[1]>=at-3 and h[1]<=at+.005 then hits[#hits+1]=h end
   end
   for i,h in ipairs(hits) do
    local last=i==#hits
    tip:AddDoubleLine(string.format("%.2fs   ",math.min(0,h[1]-at))..icon(h[5])..h[3].." · "..h[4],(last and (L.LAST_HIT or "마지막 피해").."  " or "").."-"..grouped(h[2]),1,last and .45 or 1,last and .3 or 1,1,.45,.3)
   end
   if #hits==0 then tip:AddLine(death[3] or "-",1,1,1) end
  end
  if #row.falls==0 then tip:AddLine("-") end
 else
  local items,lookup,total={},{},0
  local function add(id,name,value)
   local key=tostring(id)..name
   local a=lookup[key]
   if not a then a={id,name,0} lookup[key]=a items[#items+1]=a end
   a[3]=a[3]+value total=total+value
  end
  if k==4 then
   for _,h in ipairs(p.hits or {}) do add(h[5],h[3],h[2]) end
  else
   local data=(R.metrics or {})[string.format("%d/%.2f",D.encounter or 0,D.duration)]
   for _,v in ipairs(data and data[p.name] or {}) do if v[1]==k then add(v[2],R.spellName(v[2],v[3]),v[4]) end end
  end
  local expected=tonumber((row[k]:gsub(",","")))
  local actual=total/((k==2 or k==3) and math.max(1,D.duration) or 1)
  if math.abs(expected-actual)>.501+((k==2 or k==3) and actual*.005/math.max(1,D.duration) or 0) then
   tip:AddLine(L.NO_DETAIL or "스킬별 기록 없음")
  elseif total==0 then tip:AddLine("-")
  else
   table.sort(items,function(a,b) return a[3]>b[3] end)
   for _,a in ipairs(items) do
    tip:AddDoubleLine(icon(a[1])..a[2],grouped(a[3])..string.format("   %.1f%%",100*a[3]/total),1,1,1,1,.83,.45)
   end
  end
 end
 tip:Show()
end

local function summarySkills()
 local groups={}
 D.summaryTips={}
 for n,d in ipairs(D.falls or {}) do
  for _,p in ipairs(people) do
   if p.name==d[2] and p.hits then
    for k=index(p.hits,d[1]+.005),1,-1 do
     local h=p.hits[k]
     if d[1]-h[1]>3.01 then break end
     local name=h[5]==6603 and "근접 공격" or h[3]:gsub(" %(지속%)$","")
     if name.." · "..h[4]==d[3] then
      local line={h[1],h[5] or 0,name,h[4].." → "..short(p).."   "..grouped(h[2]).." "..L.DAMAGE}
      local group=groups[d[3]] or {}
      groups[d[3]]=group group[#group+1]=line
      if n==1 then groups.first={line} end
      break
     end
    end
    break
   end
  end
 end
 for j,text in ipairs(D.summary) do
  local key=text:match("^마지막 피해%s+(.-)%s+×")
  local hits=key and groups[key] or text:find("^첫 사망%s") and groups.first
  if hits then
   local hit=hits[1]
   D.summaryTips[j]={hit[1],hit[2],hit[3],hit[4],details=hits}
  end
 end
end

local function bindDeaths()
 summarySkills()
 R.raidSkillSummary(D)
 for _,o in ipairs(deathPins) do o:Hide() end
 for k,d in ipairs(D.falls) do
  local o=deathPins[k] or box(bar,0,3,2,16,1,.3,.28) deathPins[k]=o o:SetDrawLayer("ARTWORK")
  place(o,944*d[1]/math.max(.01,D.duration),3,2,16) o:Show()
 end
end
bindDeaths()
chooseLog=function(k)
 if not logs[k] then return end
 local nextData=logs[k].load()
 if nextData and logs[k].live then logs[k].comparison=nil end
 if not nextData or #nextData.people==0 then return end
 R.mergeSpiritDeaths(nextData)
 R.localizeFight(nextData)
 splitBosses(nextData)
 D=nextData R.data=D people=D.people logIndex=k
 R.extra=nil R.otherActions=false selected=false sel=1 t=0 playing=false tab=1 offset=0
 headline:SetText(R.encounterTitle(logs[k].title)) mode="auto" mapID=nil map.lastHeight=nil
 bounds() setRadius() bindMarkers() bindTeam() bindActions() prepareRanges() prepareTargets() bindDeaths() prepareUnits() resetStats() lastDeath=0
 pcall(drawMap) refresh()
end
local function scrub() local x=GetCursorPosition() seek((x/bar:GetEffectiveScale()-bar:GetLeft())/946*D.duration) end
bar:SetScript("OnMouseDown",function() playing=false scrub() bar:SetScript("OnUpdate",scrub) end)
bar:SetScript("OnMouseUp",function() bar:SetScript("OnUpdate",nil) end)
R.manual=false
seek=function(v)
 lastDeath=0
 t=math.max(0,math.min(v,D.duration))
 R.manual=false
 refresh()
end
R.deadLabel=label(skin.title,800,456,164,24,"")
R.deadLabel:SetJustifyH("RIGHT")
R.deadLabel:SetTextColor(1,.42,.36)
local function refreshSelection(p,open)
 local dead=open and not p.boss and deathAt(p,t) or nil
 local center=473
 R.deadLabel:SetShown(dead~=nil)
 if dead then R.deadLabel:SetText(clock(dead[1]).."  "..L.DEAD) end
 caption:SetWidth(dead and 772 or 946)
 R.selectHint:SetShown(tab==1 and not open)
 strip:SetShown(open)
 caption:SetShown(open)
 if open then
  R.updateRuler(not not p.boss)
  caption:SetText(short(p)..(p==R.extra and #p.spells.casts+#p.swings.casts==0 and ("   "..L.NO_ACTOR_EVENTS) or ""))
  hitTitle:SetShown(not p.boss) hitLine:SetShown(not p.boss)
  for _,v in ipairs(hitPool) do v:Hide() end
  if not p.boss then incoming(strip,hitPool,sel,center,54,6.3,83,26) end
  for _,v in ipairs(melee) do v:Hide() end
  if p.boss then
   local spells,swings=p.spells,p.swings
   castTitle:SetText(p==R.extra and L.ABILITY or L.BOSS_CAST) auraTitle:SetText(L.BASIC)
   for _,v in ipairs(effects) do v:Hide() end none:Hide()
   sequence(strip,pool,spells,473,54,33,6.65,1)
   sequence(strip,melee,swings,473,54,33,6.65,1)
   for _,v in ipairs(melee) do if v.x then place(v,v.x,43,33,33) end end
  else
  castTitle:SetText(L.ABILITY) auraTitle:SetText(("|cffff9b86"..L.DEBUFF.."|r"))
  sequence(strip,pool,p,center,54,33,6.65,1)
  local n=0
  for _,v in ipairs(p.auras or {}) do
   if v[1]<=t and t<v[2] then
    n=n+1
    local btn=effects[n]
    if not btn then
     btn=button(strip,105+(n-1)*167,42,163,36,"",function() end)
     btn.pic=place(btn:CreateTexture(nil,"ARTWORK"),3,2,32,32)
     place(btn.txt,40,0,120,36) btn.txt:SetJustifyH("LEFT")
     btn.bg:SetColorTexture(.31,.105,.14,1)
     attachTip(btn)
     effects[n]=btn
    end
    tipSet(btn,"aura",v,sel) btn.a=v btn.pic:SetTexture((C_Spell and C_Spell.GetSpellTexture(v[3])) or 134400)
    btn.txt:SetText("×"..v[5].."  "..v[4]) btn:Show()
   end
  end
  for k=n+1,#effects do effects[k]:Hide() end
  none:SetShown(n==0)
  end
 end
end

function R.targetCorners(b,pad,length)
 local frame=CreateFrame("Frame",nil,b)
 frame:EnableMouse(false)
 frame:SetPoint("TOPLEFT",b,"TOPLEFT",-pad,pad)
 frame:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",pad,-pad)
 for _,corner in ipairs({"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}) do
  for _,horizontal in ipairs({true,false}) do
   for layer=0,1 do
    local tex=frame:CreateTexture(nil,"OVERLAY",nil,layer)
    local thick=4-2*layer
    tex:SetSize(horizontal and length-layer or thick,horizontal and thick or length-layer)
    tex:SetPoint(corner,frame,corner,corner:find("LEFT") and layer or -layer,corner:find("TOP") and -layer or layer)
    if layer==0 then tex:SetColorTexture(.12,.04,.01,.96)
    else tex:SetColorTexture(1,.39,.06,1) end
   end
  end
 end
 frame:Hide()
 return frame
end
function R.targetState(b,q,pad,len)
 local on=q.focusedByBoss and not deathAt(q,t)
 if on and not b.targetCorners then b.targetCorners=R.targetCorners(b,pad,len) end
 if b.targetCorners then b.targetCorners:SetShown(not not on) end
end
local function refreshRoster(height)
 if tab==1 then
  for _,q in ipairs(people) do q.focusedByBoss=nil end
  for _,i in ipairs(R.bosses) do
   local boss=people[i]
   local who=recentTarget(boss)
   if who~="" and not (boss.ended and t>=boss.ended) then
    for _,q in ipairs(people) do
     if not q.boss and (q.name==who or short(q)==who) then q.focusedByBoss=true break end
    end
   end
  end
 end

 leader:SetShown(#R.bosses==1 and tab==1)
 if bossIndex and tab==1 then
  local unit=people[bossIndex]
  local point=unit.points[index(unit.points,t)]
  local hp=point and point[5]>0 and string.format("%.1f%%",100*point[4]/point[5]) or "-"
  local tag=recentTarget(unit)
  bossHP:SetText(unit.ended and t>=unit.ended and ("|cffff6054X  "..L.KILL.."|r") or "|cffffcf78"..hp.."|r  "..tag)
 end
 roster:SetShown(tab==1)
 if tab==1 then renderTeam(height) end
 R.drawBossRows()
end

local function refreshMap(height)
 map:SetShown(tab==1)
 if tab==1 then
  status:SetText(L.MAP_CONTROLS)
  if hasMap and map.lastHeight~=height then pcall(drawMap) end
  map.lastHeight=height
  ground()
  drawRanges()
  renderExtras()
  for i,q in ipairs(people) do
   local b=markers[i] local x,y,h,m,angle,uncertain=pos(q,q.ended and math.min(t,q.ended) or t)
   b.uncertain=uncertain
   if q.boss then
    b:SetAlpha(uncertain and .58 or 1)
    if not x then
     local lastPoint=q.points[index(q.points,t)]
     if lastPoint then x,y,angle=lastPoint[2],lastPoint[3],lastPoint[6] end
    end
   end
   if q.born and t<q.born then x=nil end
   if x then
    local l,u=xy(x,y)
    b:ClearAllPoints() b:SetPoint("CENTER",map,"TOPLEFT",l,-u)
    if q.boss then
     if not b.bossX then b.bossX=crossMark(b) end
     local finished=q.ended and t>=q.ended
     b.bossX:SetShown(not not finished)
     if finished then b:SetAlpha(1) end
     b.heading:SetShown(not q.noFacing and not finished) -- WCL sample angles start at the horizontal axis. Native combat logs already face north at zero.
     b.heading:SetRotation((angle or 0)-(D.sample and math.pi/2 or 0))
     if finished then
      if b.rtCast then b.rtCast:Hide() end
      for _,icon in ipairs(q.icons or {}) do icon:Hide() end
     else showBossSpells(b,l,u,height) end
    else
     b.pick:SetShown(selected and sel==i) R.targetState(b,q,2,10)
     showHit(b,q)
     local dead=deathAt(q,t)~=nil
     b:SetAlpha(uncertain and .64 or 1)
     b.tex:SetAlpha(dead and .72 or 1)
     b.death:SetShown(dead)
    end
    b:Show()
   else b:Hide() end
  end

 else
  status:SetText("")
 end
end

do
 local titles={L.LOG_DATE,L.LOG_RAID,L.LOG_BOSS,L.LOG_RESULT,L.LOG_REMAIN,L.LOG_LENGTH,L.FIRST_DEATH,L.LOG_DEATHS}
 local edges={10,177,298,527,590,682,769,857,922}
 local zones={[249]=L.ONY_ZONE,[2981]=L.HYJAL_ZONE,[3052]=L.BARROW_ZONE}
 local function info(item)
  local d=item==logs[logIndex] and D or item.load()
  R.mergeSpiritDeaths(d)
  if d~=D then splitBosses(d) end
  local hp,first,total,maximum,count,known="-",nil,0,0,0,0
  for _,p in ipairs(d.people) do
   if p.boss then
    count=count+1
    for n=#p.points,1,-1 do
     local pt=p.points[n]
     if pt[5] and pt[5]>0 and pt[4] and pt[4]>=0 then
      total=total+math.min(pt[4],pt[5]) maximum=maximum+pt[5] known=known+1 break
     end
    end
   end
  end
  if d.killed or item.title:match("처치$") then hp="0%"
  elseif count==known and maximum>0 then hp=string.format("%.1f%%",100*total/maximum) end
  for _,v in ipairs(d.falls) do if not first or v[1]<first then first=v[1] end end
  return {hp,first and clock(first) or "-",tostring(#d.falls)}
 end
 function R.paintLog(b,item)
  if not b.logFields then
   b.logFields={}
   for k=1,8 do
    local f=label(b,edges[k],0,edges[k+1]-edges[k]-8,23,"")
    f:SetJustifyH(k>=5 and "RIGHT" or k==4 and "CENTER" or "LEFT")
    b.logFields[k]=f
   end
  end
  b.txt:Hide()
  local cells=titles
  if item then
   local z=DungeonNavData and DungeonNavData[item.zone]
   local title=item.title:gsub("^%d%d:%d%d:%d%d%s*","")
   local result=title:match("처치$") or title:match("실패$")
   if result then title=title:sub(1,-#result-1):gsub("%s+$","") end
   local m=item.comparison or {"...","...","..."}
   cells={item.listTime or item.file,zones[item.zone] or z and z.name or tostring(item.zone),title,
    result=="처치" and L.KILL or result and L.LOG_WIPE or "-",m[1],clock(item.duration),m[2],m[3]}
  end
  for k,f in ipairs(b.logFields) do
   f:Show()
   if k<=3 then fitName(f,cells[k],edges[k+1]-edges[k]-8,not item)
   else
    local color=not item and "|cffffdb78" or k==4 and (cells[k]==L.KILL and "|cff73dbad" or "|cffff8876") or "|cfff3eee5"
    f:SetText(color..cells[k].."|r")
   end
  end
 end
 function R.fillLog()
  for i=2,24 do
   local item=logs[offset+i-1]
   if not item then break end
   if not item.comparison then
    local ok,v=pcall(info,item)
    item.comparison=ok and v or {"-","-","-"}
    R.paintLog(rows[i],item)
    return
   end
  end
 end
end

local function refreshRows()
 if tab==6 then status:SetText(string.format(L.LOG_COUNT,#logs)) end
 if tab==8 then status:SetText(L.INTERVAL_HINT) end
 local list=tab==8 and {} or tab==6 and logs or D.summary
 local limit=tab==6 and 23 or 24
 offset=math.min(offset,math.max(0,#list-limit))
 R.syncLogScroll(#list,limit)
 local width=(tab==6 or tab==4) and #list>limit and 922 or 938
 for i,b in ipairs(rows) do
  local j=i+offset-(tab==6 and 1 or 0)
  local header=tab==6 and i==1
  local item=header and true or list[j]
  if b.logFields and tab~=6 then for _,f in ipairs(b.logFields) do f:Hide() end end
  if b.listWidth~=width then b:SetWidth(width) b.bg:SetWidth(width) b.listWidth=width end
  b:SetShown(tab~=1 and item~=nil)
  if tab~=1 and item then
   showColumns(b,tab==4 and D.columns[j] or nil)
   b.mid:Hide() active(b,tab==6 and not header and j==logIndex) b.fn=nil
   b.txt:SetWidth(width-6)
   if tab==6 then
    tipSet(b,nil,nil)
    if header then R.paintLog(b,nil) else
     R.paintLog(b,item) b.fn=function() chooseLog(j) end
    end
   else
    if D.summaryTips[j] then tipSet(b,"spell",D.summaryTips[j]) else tipSet(b,nil,nil) end
    local isAura=item:find("디버프") or item:find("직전 제거") or item:find("사망 시 유지")
    item=R.reportText(item)
    local tip=tab==4 and D.summaryTips[j]
    if tip then
     local tex=glyph(tip[2])
     local at=item:find(eventText(tip[3]),1,true) or 1
     item=item:sub(1,at-1).."|T"..tex..":18:18:0:0|t "..item:sub(at)
    end
    b.txt:SetText(isAura and "|cffffac87  "..item.."|r" or "  "..item)
   end
  end
 end
end

refresh=function()
 for i,b in pairs(tabs) do active(b,i==tab) end
 active(dpsBtn,tab==8) active(R.logButton,tab==6)
 stamp:SetText(clock(t).." / "..clock(D.duration)) play.txt:SetText(playing and L.PAUSE or L.PLAY)
 fill:SetWidth(math.max(.01,946*t/math.max(D.duration,.01)))
 local p=people[sel] if not p then return end
 dpsView:SetShown(tab==8)
 if tab==8 then showStats() else R.dpsScroll:Hide() end
 local fullList=tab==4 or tab==6 or tab==8
 if selected or tab~=1 then R.extra=nil end
 local open=R.extra~=nil or selected and tab==1
 local height=open and 370 or 478
 if tab==1 then
  area:SetHeight(height) map:SetHeight(height)
 else area:SetHeight(fullList and 582 or 370) end
 skin.listBG:SetHeight(fullList and 582 or 370)
 for _,o in ipairs(skin.footer) do o:SetShown(not fullList) end
 refreshSelection(R.extra or p,open)
 refreshRoster(height)
 refreshMap(height)
 refreshRows()
end
local dt,hoverTime=0,0
F:SetScript("OnUpdate",function(_,elapsed)
 if tab==6 then R.fillLog() end
 hoverTime=hoverTime+elapsed if hoverTime>.08 then hoverTime=0 hoverRange() end
 if playing then dt=dt+elapsed if dt>=.033 then t=math.min(t+dt*rate,D.duration) dt=0 if t>=D.duration then playing=false end refresh() end end
end)
F:SetScript("OnHide",function() R.fonts.panel:Hide() playing=false bar:SetScript("OnUpdate",nil) end)
F:Hide()
SLASH_REPULL1="/RR"
SLASH_REPULL2="/repull"
SlashCmdList.REPULL=function(msg)
 if R.languageCommand(msg) then return end
 msg=(msg or ""):lower():match("^%s*(.-)%s*$")
 if msg=="modern" or msg=="classic" then R.setDesign(msg=="modern") return end
 if msg=="minimap" then R.toggleMini() return end
 if msg=="logs" or msg=="test" then tab=6 offset=msg=="test" and (R.sampleOffset or 0) or 0 playing=false F:Show() refresh() return end
 if F:IsShown() and msg=="" then F:Hide() return end
 mode=msg=="room" and "room" or (msg=="map" or tonumber(msg)) and "map" or "auto"
 mapID=tonumber(msg) or (msg=="map" and C_Map.GetBestMapForUnit("player")) or nil
 pcall(drawMap) F:Show() refresh()
end
R.check={dpsBtn=dpsBtn,stats=stats,calculate=calculate,jumpDeath=jumpDeath,extras=nonplayers,ranges=ranges,targets=targets,bossIcons=bossIcons,map=map,leader=leader,zoomAt=zoomAt,xy=xy,hits=hitPool,chooseLog=chooseLog,melee=melee,healthRows=healthRows,roster=roster,raidTiles=raidTiles,effects=effects,strip=strip,seek=seek,pos=pos,choose=selectPerson,tabs=tabs,markers=markers,pool=pool,rows=rows}
-- Launcher uses the shared broker when available and also works standalone.
do
 local name="RePull"
 local texture=skin.logo
 local db,library,mini
 local function launch(_,key)
  SlashCmdList.REPULL(key=="RightButton" and "logs" or "")
 end
 local function tooltip(tip)
  tip:AddLine(name,1,.83,.4)
  tip:AddLine(L.MINI_LEFT,1,1,1)
  tip:AddLine(L.MINI_RIGHT,1,1,1)
  tip:AddLine(L.MINI_DRAG,.65,.85,1)
 end
 local function enter(b)
  GameTooltip:SetOwner(b,"ANCHOR_LEFT")
  tooltip(GameTooltip) GameTooltip:Show()
 end
 local function leave() GameTooltip:Hide() end
 local function standalone()
  mini=CreateFrame("Button","RePullMinimapButton",Minimap)
  mini:SetSize(34,34) mini:SetFrameLevel(Minimap:GetFrameLevel()+8)
  skin.icon(mini,skin.logo,1,1,32)
  local function position()
   local a=math.rad(db.minimapPos)
   local x,y=math.cos(a),math.sin(a)
   if GetMinimapShape and GetMinimapShape()=="SQUARE" then
    local m=math.max(math.abs(x),math.abs(y)) x=x/m y=y/m
   end
   mini:ClearAllPoints()
   mini:SetPoint("CENTER",Minimap,"CENTER",x*(Minimap:GetWidth()/2+4),y*(Minimap:GetHeight()/2+4))
  end
  mini:RegisterForClicks("LeftButtonUp","RightButtonUp") mini:RegisterForDrag("LeftButton")
  mini:SetScript("OnClick",launch) mini:SetScript("OnEnter",enter) mini:SetScript("OnLeave",leave)
  mini:SetScript("OnDragStart",function(b)
   leave()
   b:SetScript("OnUpdate",function()
    local x,y=GetCursorPosition()
    local cx,cy=Minimap:GetCenter()
    local scale=Minimap:GetEffectiveScale()
    if not cx then return end
    db.minimapPos=math.deg(math.atan2(y/scale-cy,x/scale-cx))%360
    position()
   end)
  end)
  local function stop(b) b:SetScript("OnUpdate",nil) end
  mini:SetScript("OnDragStop",stop) mini:SetScript("OnHide",stop)
  Minimap:HookScript("OnSizeChanged",position)
  position() mini:SetShown(not db.hide)
 end
 function R.toggleMini()
  if not db then return end
  db.hide=not db.hide
  if library then
   if db.hide then library:Hide(name) else library:Show(name) end
  elseif mini then mini:SetShown(not db.hide) end
 end
 local function init(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  if type(RePullMini)~="table" then RePullMini={} end
  db=RePullMini
  db.minimapPos=tonumber(db.minimapPos) or 250
  db.showInCompartment=true
  local broker=LibStub and LibStub("LibDataBroker-1.1",true)
  local lib=LibStub and LibStub("LibDBIcon-1.0",true)
  if broker and lib and not lib:IsRegistered(name) then
   local obj=broker:NewDataObject(name,{type="launcher",label=name,icon=texture,OnClick=launch,OnTooltipShow=tooltip})
   if obj then lib:Register(name,obj,db) library=lib end
  end
  if not library and Minimap then standalone() end
  if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon and not (library and library.AddButtonToCompartment) then
   AddonCompartmentFrame:RegisterAddon({text=name,icon=texture,notCheckable=true,registerForAnyClick=true,
    func=function(_,input) launch(nil,type(input)=="table" and input.buttonName or input) end})
  end
  if GameMenuFrame then
   local b=button(UIParent,0,0,144,32,name,function()
    if HideUIPanel then HideUIPanel(GameMenuFrame) else GameMenuFrame:Hide() end
    launch()
   end)
   b:Hide() b:SetFrameStrata("DIALOG") b:SetClampedToScreen(true)
   skin.decorate(b,144,32,skin.logo)
   b:ClearAllPoints() b:SetPoint("TOPLEFT",GameMenuFrame,"TOPRIGHT",8,-24)
   GameMenuFrame:HookScript("OnShow",function() b:Show() end)
   GameMenuFrame:HookScript("OnHide",function() b:Hide() end)
  end
 end
 local launcher=CreateFrame("Frame")
 if IsLoggedIn and IsLoggedIn() then init(launcher) else launcher:RegisterEvent("PLAYER_LOGIN") launcher:SetScript("OnEvent",init) end
end


R.liveRefresh=function()
 R.sortLive()
 if F:IsShown() and tab==6 then offset=0 refresh() end
end
F:GetScript("OnEvent")(F,"ADDON_LOADED","RePull")
end
R.startLive=initialize
local boot=CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:SetScript("OnEvent",function(self,_,name)
 if name~="RePull" then return end
 self:UnregisterEvent("ADDON_LOADED")
 initialize()
end)
