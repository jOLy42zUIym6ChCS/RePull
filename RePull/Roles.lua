local _,R=...
-- RePull heuristics. Only encounters with a documented swap get the shorter threshold.
local swap={[3491]=true,[3484]=true,[3487]=true,[3490]=true,[3344]=true,
 [3341]=true,[3343]=true,[3348]=true,[3349]=true}
local adds={
 [3337]={[249823]=true},[3342]={[270731]=true,[254161]=true,[254160]=true},
 [1084]={[11262]=true,[267197]=true},[3483]={[264891]=true},
 [3486]={[267629]=true},[3490]={[264530]=true}
}
adds[251084]=adds[1084]
local defensive={
 WARRIOR={[71]=true,[355]=true,[23925]=true,[2565]=true},
 PALADIN={[20925]=true,[20927]=true,[20928]=true,[1239570]=true},
 DRUID={[9634]=true,[5487]=true,[6795]=true,[9908]=true,[9881]=true,[1235827]=true}
}
local function tankActions(p)
 local set=defensive[p.token or p.class]
 local n=0
 if set then
  for _,v in ipairs(p.casts or {}) do
   if set[v[2]] then n=n+1 end
  end
 end
 return n
end
local function alias(t,k,p)
 if k and k~="" then
  if t[k]==nil then t[k]=p elseif t[k]~=p then t[k]=false end
 end
end
function R.tankEvidence(d,short)
 local names,actors,bossNames,byName={},{},{},{}
 local function source(key,name,boss,npc)
  if not actors[key] then actors[key]={name=name,boss=boss,npc=npc,total=0,counts={}} end
  return actors[key]
 end
 local primary
 for i,p in ipairs(d.people) do
  if p.boss then
   local a=source(p,p.name,true,p.npc)
   primary=primary or a
   alias(bossNames,p.name,a)
  else
   alias(names,p.name,p) alias(names,short(p),p)
   p.tankReason=nil p.defensiveCount=tankActions(p)
  end
 end
 for i,u in ipairs(d.units or {}) do
  if u.enemy~=false and not u.totem then alias(byName,u.name,i) end
 end
 local function hit(a,p,t)
  a.total=a.total+1
  if not p then a.prev=nil return end
  local c=a.counts[p] or {n=0,best=0}
  a.counts[p]=c
  c.n=c.n+1
  a.run=(a.prev==p and t-a.time<=8) and a.run+1 or 1
  a.prev=p a.time=t c.best=math.max(c.best,a.run)
 end
 for _,list in ipairs({d.actions or {},d.other or {}}) do
  for _,v in ipairs(list) do
   if v[2]==6603 or v[3]=="평타" then
    local src,dst=v[4]:match("^(.-) → (.*)$")
    local target=(dst or v[4]):match("^(.-)%s%s") or dst or v[4]
    local a
    if list==d.actions then a=actors[d.people[v.actor or 0]] or primary
    elseif src then
     local id=v[5] or byName[src]
     local u=(d.units or {})[id]
     if u and u.enemy~=false and not u.totem then a=source(id,src,false,u.npc) end
    end
    if a then hit(a,names[target],v[1]) end
   end
  end
 end
 -- Older exports sometimes have incoming hits only.
 for _,p in ipairs(d.people) do
  if not p.boss then
   for _,h in ipairs(p.hits or {}) do
    local a=bossNames[h[4]]
    if a and h[5]==6603 and (a.total==0 or a.fallback) then
     a.fallback=true hit(a,p,h[1])
    end
   end
  end
 end
 local evidence,groups={},{}
 local function mark(p,a,c)
  local score=c.n+(a.boss and 100000 or 0)
  if not evidence[p] or score>evidence[p].score then
   evidence[p]={score=score,name=a.name,n=c.n,boss=a.boss}
  end
 end
 for _,a in pairs(actors) do
  local peak=0
  for _,c in pairs(a.counts) do peak=math.max(peak,c.n) end
  for p,c in pairs(a.counts) do
   if a.boss then
    local support=p.defensiveCount>0
    local regular=c.n>=3 and c.n>=peak*.35 and c.n>=a.total*.15 and (c.n==peak or support or c.n>=6)
    local rotation=not a.fallback and c.best>=(swap[d.encounter] and support and 3 or 6)
    if regular or rotation or (support and c.n>=3 and c.n>=peak*.2) then mark(p,a,c) end
   elseif (p.defensiveCount>0 or not p.casts or #p.casts==0) and c.n==peak and c.n>=a.total*.5 and c.best>=3 then
    local known=(adds[d.encounter] or {})[a.npc]
    if c.n>=(known and 5 or 10) then mark(p,a,c) end
    if known then
     groups[p]=groups[p] or {}
     local g=groups[p][a.npc] or {n=0,count=0}
     groups[p][a.npc]=g
     g.n=g.n+c.n g.count=g.count+1
     if g.count>=2 and g.n>=8 then mark(p,a,g) end
    end
   end
  end
 end
 return evidence
end
