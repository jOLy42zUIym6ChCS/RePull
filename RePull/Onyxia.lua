local _,R=...
local O={}
R.onyxia=O
-- Forever. Spell IDs distinguish cast events from their triggered effects.
O.notes={
 [19983]="회전베기 · 주 대상과 주변 인원이 함께 맞을 수 있습니다.",
 [18435]="전방 45미터 부채꼴 화염 공격입니다.",
 [18500]="전방 20미터 안의 대상을 밀쳐냅니다.",
 [15847]="후방 30미터 안에서 밀려난 뒤 알 근처로 이동했는지 확인하세요.",
 [19633]="공격 대상을 뒤로 밀쳐냅니다.",
 [18392]="화염구 · 대상 주변 8미터입니다. 점선은 착탄 시점의 추정 범위입니다.",
 [1297517]="약 5초간 숨을 들이쉰 뒤 진행 경로를 공격합니다. 피해와 후속 약화 효과는 별도로 기록됩니다.",
 [1297588]="공중 브레스 경로에서 발생한 피해입니다.",
 [1297589]="공중 브레스에 이어 발생한 약화 효과입니다.",
 [22191]="가열된 지면 · 시전 기록과 실제 피해 기록을 구분하세요.",
 [22686]="공포 효과입니다. 포효 뒤 용암 분출 피해도 확인하세요.",
 [1297431]="용암 분출 · 환경 피해로 기록됩니다.",
 [1604]="새끼용의 멍해짐 효과입니다.",
 [1298437]="수호병이 무기에 불을 붙입니다. 대상 주변의 추가 피해도 확인하세요.",
 [1298438]="수호병의 무기 강화로 발생한 추가 화염 피해입니다.",
 [1298428]="시전한 수호병 주변 12미터입니다. 다른 수호병도 동시에 시전할 수 있습니다."
}
function O.active(d)
 return d.encounter==1084 or (d.zone==249 and d.encounter==nil)
end
function O.ranges(d,add,closest,short)
 if not O.active(d) then return end
 local byName,starts={},{}
 for _,p in ipairs(d.people) do
  if not p.boss then byName[p.name]=p byName[short(p)]=p end
 end
 for _,a in ipairs(d.actions or {}) do
  if a[2]==18392 and a[3]:find("^시전 성공") then
   local p=byName[a[4]]
   for _,h in ipairs(p and p.hits or {}) do
    if h[1]>a[1]+2.99 then break end
    if h[5]==18392 and h[1]>=a[1] then
     add(h[3],h[1]-.35,h[1],h[1]+.65,8,closest(p,h[1],.6),true,"impact")
     break
    end
   end
  end
 end
 for _,a in ipairs(d.other or {}) do
  local u=(d.units or {})[a[5]]
  if u and u.npc==267197 and a[2]==1298428 then
   if a[3]:find("^시전 시작") then starts[u]=a[1]
   elseif a[3]:find("^시전 성공") then
    local t=a[1]
    local start=starts[u] or t
    add(a[3]:gsub("^시전 성공%s+",""),t-start<=5.5 and start or t,t,t+.65,12,closest(u,t,1),true,"impact")
    starts[u]=nil
   end
  end
 end
end
