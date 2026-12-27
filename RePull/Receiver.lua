local _,R=...
R.logs=R.logs or {}
R.metrics=R.metrics or {}
local api=C_AddOns or _G
local total=100
local sequence=R.liveSequence or 0
local session=R.liveSession
local free=total
local function name(i)
 if i<=3 then return "RePullIndex"..i end
 if i<=6 then return "RePullData"..(i-3) end
 return string.format("RePull_S%03d",i)
end
local function busy() return InCombatLockdown and InCombatLockdown() end
local function note(ko,en)
 local text="|cffffcc66RePull|r  "..(R.activeLocale=="enUS" and en or ko)
 if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(text) else print(text) end
end
local function failed(i,why)
 note("수신 실패 #"..i.." ("..why..") · 동기화 후 /reload","Receive failed #"..i.." ("..why..") · /reload after sync")
end
local function pull(i,started,since)
 if busy() then note("전투 종료 후 다시 시도하세요","Retry outside combat") return end
 local key=name(i)
 if api.IsAddOnLoaded(key) then
  note("이미 읽은 슬롯입니다 · /reload","Slot already read · /reload")
  return
 end
 RePullPacket=nil
 local ok,res,why=pcall(api.LoadAddOn,key)
 local p=RePullPacket
 RePullPacket=nil
 if api.IsAddOnLoaded(key) then free=free-1 end
 if not ok or not res then failed(i,why or "LoadAddOn") return end
 local l=p and p.logs and p.logs[1]
 if not l or not p.seq then
  note("빈 슬롯 #"..i.." · /reload 후 RePull Sync에서 전송하세요","Empty slot #"..i.." · /reload before sending from RePull Sync") return
 end
 if (p.seq-1)%total+1~=i or p.seq<=sequence then failed(i,"Sequence") return end
 if session and session~=p.session and sequence>0 then failed(i,"Session") return end
 if since and p.published and p.published<since-5 then failed(i,"Expired") return end
 local valid,d=pcall(l.load)
 if not valid or type(d)~="table" or not d.people or #d.people==0 or not d.duration or d.duration<=0
  or not d.actions or not d.falls or type(p.metrics)~="table" or type(l.title)~="string" then
  failed(i,"Data") return
 end
 sequence=p.seq
 session=p.session
 R.liveName(l)
 if l.file:match("^WoWCombatLog%-Test%-") then
  l.title="[TEST] "..l.title
  l.listTime=string.format("TEST #%03d",sequence)
 end
 for _,v in ipairs(R.logs) do
  if v.file==l.file and v.duration==l.duration and v.title==l.title then
   note("이미 있는 전투입니다","Already listed") return
  end
 end
 for k,v in pairs(p.metrics) do R.metrics[k]=v end
 l.live=true
 l.comparison=p.comparison
 R.logs[#R.logs+1]=l
 if R.liveRefresh then R.liveRefresh() end
 local stamp=started and string.format(" · %.1fs",GetTime()-started) or ""
 local msg=l.title..stamp.." · /rr logs"
 note("|cff69e9b2분석 준비 완료|r · "..msg,"|cff69e9b2Ready for review|r · "..msg)
 if free==10 or free==0 then note("남은 슬롯 "..free.."개 · /reload로 초기화",free.." slots left · /reload to reset") end
end
function R.openFirst(msg)
 if R.data or #R.logs==0 then return false end
 local h=R.logs[#R.logs]
 R.data=h.load()
 if R.data then
  h.comparison=nil
  R.initial=#R.logs
  R.startLive()
  SlashCmdList.REPULL(msg)
 end
 return true
end
local ticker
local function cancel()
 if ticker then ticker:Cancel() ticker=nil end
end
local function valid(i) return i and i>=1 and i<=total and i%1==0 end
SLASH_REPULLPULL1="/rrpull"
SlashCmdList.REPULLPULL=function(msg)
 local i=tonumber(msg)
 if valid(i) then cancel() pull(i) else note("/rrpull 1 ~ 100","/rrpull 1 ~ 100") end
end
SLASH_REPULLSLOTS1="/rrslots"
SlashCmdList.REPULLSLOTS=function()
 note("남은 슬롯 "..free.."/100 · 다음 #"..(sequence%total+1),free.."/100 left · Next #"..(sequence%total+1))
end
local function probe(i)
 local ok,yes,id=pcall(PlaySoundFile,"Interface\\AddOns\\RePull\\Ready"..i..".wav","Master")
 if ok and yes and id then pcall(StopSound,id) end
 return ok and yes
end
local function watch(test,slot)
 cancel()
 if busy() and test then note("전투 종료 후 다시 시도하세요","Retry outside combat") return end
 local started=not test and GetTime and GetTime()
 local since=time and time()
 local i=slot or sequence%total+1
 if api.IsAddOnLoaded(name(i)) then
  note("수신 슬롯 초기화 필요 · /reload","Reload to reset slots · /reload") return
 end
 local n=0
 if test then note("15초 후 자동 확인 #"..i.." · 지금 RePull Sync에서 전투 종료 테스트를 누르세요","Auto-check in 15s #"..i.." · Click Test encounter end now") end
 ticker=C_Timer.NewTicker(0.2,function(t)
  n=n+1
  if busy() then
   if n==300 then note("전투 중 수신 보류 · /rrpull "..i,"Combat lockdown · /rrpull "..i) end
   return
  end
  local signal=sequence<total and not probe(0) and probe(i)
  if not signal and n<(test and 75 or 12) then return end
  t:Cancel()
  ticker=nil
  if test then
   if signal then note("자동 신호 감지 #"..i,"Signal detected #"..i)
   else note("예약 수신 #"..i,"Scheduled read #"..i) end
  end
  pull(i,started,since)
 end,300)
end
local f=CreateFrame("Frame")
f:RegisterEvent("ENCOUNTER_END")
f:SetScript("OnEvent",function()
 if IsInInstance then
  local _,kind=IsInInstance()
  if kind~="raid" then return end
 end
 watch(false)
end)
SLASH_REPULLTEST1="/rrtest"
SlashCmdList.REPULLTEST=function(msg)
 local i=tonumber(msg)
 if i and not valid(i) then note("/rrtest 1 ~ 100","/rrtest 1 ~ 100") return end
 watch(true,i)
end
