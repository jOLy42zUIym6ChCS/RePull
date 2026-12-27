local _,R=...
local locale=GetLocale and GetLocale() or ""
local ko=locale=="koKR"
local names={[10184]="오닉시아",[259867]="한기포효",[259866]="슬픔의 샘",[259904]="장로 얽힌발톱",[259902]="공포직공 칼리스",[259907]="아메스랙스"}
local encounters={[3339]="시간을 잃은 부대",[3347]="가시의 의회",[3485]="라부스와 달리사"}
local npcs,spells={},{}
local function restricted(value)
 return issecretvalue and issecretvalue(value)
end
local function valid(s)
 if restricted(s) or type(s)~="string" then return false end
 return s~="" and s~="Unknown" and (restricted(UNKNOWN) or s~=UNKNOWN)
  and (restricted(UNKNOWNOBJECT) or s~=UNKNOWNOBJECT)
end
local function unitName(link)
 local tip=C_TooltipInfo.GetHyperlink(link)
 if restricted(tip) or not tip then return end
 local lines=tip.lines
 if restricted(lines) or not lines then return end
 local line=lines[1]
 if restricted(line) or not line then return end
 local text=line.leftText
 if valid(text) then return text end
end
local function npc(id)
 if not id or id<=0 then return end
 if npcs[id] then return npcs[id] end
 if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
  local ok,name=pcall(unitName,"unit:Creature-0-0-0-0-"..id.."-0000000000")
  if ok and name then npcs[id]=name return name end
 end
 if ko then return names[id] end
end
function R.spellName(id,original)
 if not id or id<=0 then return original end
 if id==6603 or id==1 then return valid(ATTACK) and ATTACK or R.L.MELEE_ATTACK end
 if spells[id] then return spells[id] end
 local fn=C_Spell and C_Spell.GetSpellName or GetSpellInfo
 if fn then
  local ok,s=pcall(fn,id)
  if ok and valid(s) then spells[id]=s return s end
 end
 return original
end
local journals={}
local function encounter(id,boss,zone)
 if zone and not journals[zone] and EJ_GetInstanceForMap and EJ_GetEncounterInfoByIndex then
  journals[zone]={}
  local ok,instance=pcall(EJ_GetInstanceForMap,zone)
  if ok and not restricted(instance) and type(instance)=="number" and instance>0 then
   for i=1,50 do
    local success,name,_,_,_,_,_,combat=pcall(EJ_GetEncounterInfoByIndex,i,instance)
    if not success or not valid(name) then break end
    if not restricted(combat) and type(combat)=="number" and combat>0 then journals[zone][combat]=name end
   end
  end
 end
 return (journals[zone] and journals[zone][id]) or npc(boss) or (ko and encounters[id] or nil)
end
local function swap(s,a,b)
 if not s or not a or not b or a=="" or a==b then return s end
 return (s:gsub(a:gsub("([^%w])","%%%1"),function() return b end))
end
function R.localizeFight(d)
 local actors,player,causes={},{},{}
 local title
 for _,p in ipairs(d.people) do
  if not p.boss then player[p.name]=true end
 end
 for _,u in ipairs(d.units or {}) do
  local name=not u.totem and npc(u.npc)
  if name then
   if not player[u.name] then actors[u.name]=name end
   u.name=name
  end
 end
 for _,p in ipairs(d.people) do
  if p.boss then
   local name=npc(p.npc) or encounter(d.encounter,p.npc,d.zone)
   title=title or {p.name,name}
   if name then actors[p.name]=name p.name=name end
  end
 end
 local function cast(a)
  local prefix,raw=a[3]:match("^(.-   )(.+)$")
  if prefix then a[3]=prefix..R.spellName(a[2],raw) end
  local src,rest=a[4]:match("^(.-)( → .*)$")
  if src and actors[src] then a[4]=actors[src]..rest else a[4]=actors[a[4]] or a[4] end
 end
 for _,list in ipairs({d.actions or {},d.other or {}}) do for _,a in ipairs(list) do cast(a) end end
 for _,p in ipairs(d.people) do
  for _,a in ipairs(p.casts or {}) do a[3]=R.spellName(a[2],a[3]) a[4]=actors[a[4]] or a[4] end
  for _,a in ipairs(p.auras or {}) do a[4]=R.spellName(a[3],a[4]) a[6]=actors[a[6]] or a[6] end
  for _,a in ipairs(p.hits or {}) do
   local raw=a[3]:gsub(" %(지속%)$","")
   local old=(a[5]==6603 and "근접 공격" or raw).." · "..a[4]
   local name=R.spellName(a[5],raw)
   a[3]=name..a[3]:sub(#raw+1)
   a[4]=actors[a[4]] or a[4]
   causes[old]=(a[5]==6603 and "근접 공격" or name).." · "..a[4]
  end
 end
 for _,a in ipairs(d.falls or {}) do a[3]=causes[a[3]] or a[3] end
 for i,line in ipairs(d.summary or {}) do
  if i==1 and title then line=swap(line,title[1],title[2]) end
  if line:find("^첫 사망") or line:find("^마지막 피해 ") then
   for old,new in pairs(causes) do line=swap(line,old,new) end
  end
  d.summary[i]=line
 end
end
local meta={
 ["Bandalar, Summit Guardian  처치"]={3337,249790,"Bandalar, Summit Guardian"},
 ["Old Gloomlurker  처치"]={3338,250070,"Old Gloomlurker"},
 ["Gharalis the Abyssal  처치"]={3345,250075,"Gharalis the Abyssal"},
 ["Kathris  처치"]={3346,250077,"Kathris"},
 ["Ancient of Decay  처치"]={3344,250076,"Ancient of Decay"},
 ["Time-Lost Battalion  처치"]={3339,0,"Time-Lost Battalion"},
 ["Sylvestris Dusksong  처치"]={3340,257638,"Sylvestris Dusksong"},
 ["Anara Chillwind  처치"]={3341,249787,"Anara Chillwind"},
 ["Elder Minderel  처치"]={3342,253861,"Elder Minderel"},
 ["Tracker Stillwind  처치"]={3343,250074,"Tracker Stillwind"},
 ["Council of Thorns  처치"]={3347,0,"Council of Thorns"},
 ["Nythus the Dreambound  처치"]={3348,250078,"Nythus the Dreambound"},
 ["Valdrus Blackthorne  처치"]={3349,250079,"Valdrus Blackthorne"},
 ["Onyxia  처치"]={1084,10184,"Onyxia"},
 ["Chillhowl  처치"]={3491,259867,"Chillhowl"},
 ["Khalith the Dreadspinner  처치"]={3489,259902,"Khalith the Dreadspinner"},
 ["Well of Sorrow  처치"]={3483,259866,"Well of Sorrow"},
 ["Amethrax  처치"]={3484,259907,"Amethrax"},
 ["Elder Tangleclaw  처치"]={3486,259904,"Elder Tangleclaw"},
 ["Del'lynar Songwood  처치"]={3487,259911,"Del'lynar Songwood"},
 ["Ravus and Darlissa  처치"]={3485,0,"Ravus and Darlissa"},
 ["Sonya Darkhallow  처치"]={3490,259912,"Sonya Darkhallow"},
}
function R.liveName(log)
 local entry=meta[log.title]
 if log.encounter and log.npc and log.bossName then entry={log.encounter,log.npc,log.bossName} end
 if entry then
  log.title=swap(log.title,entry[3],encounter(entry[1],entry[2],log.zone))
 end
end

for _,log in ipairs(R.logs or {}) do R.liveName(log) end
