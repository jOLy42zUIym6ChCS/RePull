local _,R=...
function R.raidSkillSummary(d)
 local ids=R.hyjal[d.encounter] or R.barrow[d.encounter]
 if not ids then return end
 if not d.hyTips then
  d.hyTips={}
  local groups,order={},{}
  for _,list in ipairs({d.actions or {},d.other or {}}) do
   for _,a in ipairs(list) do
    local id=a[2]
    if ids[id] and a[3]:find("^시전 성공") then
     local u=(d.units or {})[a[5]]
     local p=d.people[a.actor or 0]
     if not p and list==d.actions then for _,boss in ipairs(d.people) do if boss.boss then p=boss break end end end
     local src=(p and p.name) or (u and u.name) or a[4]:match("^(.-) → ") or ""
     local key=src.."/"..id
     local row=groups[key]
     if not row then
      row={a[1],id,a[3]:gsub("^시전 성공%s+",""),src,details={}}
      groups[key]=row order[#order+1]=row
     end
     row.details[#row.details+1]=a
    end
   end
  end
  if #order>0 then
   table.insert(d.summary,(R.barrow[d.encounter] and "지하굴" or "하이잘").." 공략 기술   ·   시전 성공 횟수")
   for _,row in ipairs(order) do
    table.insert(d.summary,row[3].."   ×"..#row.details.."     "..row[4].."     ID "..row[2])
    d.hyTips[#d.summary]=row
   end
  end
 end
 for j,row in pairs(d.hyTips) do d.summaryTips[j]=row end
end
function R.cleanSampleSwings(d)
 if (not R.onyxia.active(d) and not R.hyjal[d.encounter] and not R.barrow[d.encounter]) or not d.sample or d.swingsClean then return end
 d.swingsClean=true
 for _,list in ipairs({d.actions or {},d.other or {}}) do
  local swings={}
  for _,a in ipairs(list) do
   if a[2]==6603 then
    local key=(a[5] or 0).."/"..a[4]:gsub("   [%d,]+ 피해$","")
    swings[key]=swings[key] or {}
    table.insert(swings[key],a[1])
   end
  end
  for i=#list,1,-1 do
   local a=list[i]
   if a[2]==1 and a[3]:find("^시전 성공") then
    local hits=swings[(a[5] or 0).."/"..a[4]]
    while hits and #hits>0 and hits[#hits]>a[1]+.05 do table.remove(hits) end
    if hits and #hits>0 and math.abs(hits[#hits]-a[1])<=.05 then
     table.remove(hits)
     table.remove(list,i)
    end
   end
  end
 end
end
