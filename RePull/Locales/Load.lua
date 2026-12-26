local _, R = ...
local base = assert(R.localePacks.koKR, "RePull: koKR")
function R.loadLocale()
local code = RePullLanguage or R.preferredLocale
if not code or code == "auto" then code = GetLocale and GetLocale() or "koKR" end
if not R.localePacks[code] then code="enUS" end
local pack = R.localePacks[code]
local L = R.L or {}
local function formats(text)
 local parts={}
 for f in text:gsub("%%%%",""):gmatch("%%[%d%.]*[sdf]") do parts[#parts+1]=f end
 return table.concat(parts,"|")
end
for k,source in pairs(base) do
 local value = pack and pack[k]
 if type(value)~="string" or not value:find("%S") or formats(value)~=formats(source) then value=source end
 if value~=source and source:find("%%") and not pcall(string.format,value,1,2,3,4,5,6) then value=source end
 L[k]=value
end
R.L=L
R.activeLocale=pack and code or "koKR"
end
R.loadLocale()
local L=R.L
function R.languageCommand(msg)
 local code=({en="enUS",ko="koKR",auto="auto"})[(msg or ""):lower():match("^%s*(.-)%s*$")]
 if not code then return false end
 if InCombatLockdown and InCombatLockdown() then print(L.COMBAT_LOCK) return true end
 if (RePullLanguage or "auto")~=code then
  RePullLanguage=code
  if ReloadUI then ReloadUI() else C_UI.Reload() end
 end
 return true
end
-- v0.6 분석기의 고정 문자열은 입력 형식입니다. 화면에 출력할 때만 번역합니다.
local words={
 ["시전 시작"]="CAST_START",["시전 성공"]="CAST_OK",["시전 실패"]="CAST_FAIL",
 ["피해"]="DAMAGE",["평타"]="MELEE",["차단"]="INTERRUPT",["적용"]="APPLY",
 ["갱신"]="REFRESH",["제거"]="REMOVE",["중첩 변경"]="STACK_CHANGE",["지속"]="PERIODIC",
 ["빗나감"]="MISS",["회피"]="DODGE",["무기 막기"]="PARRY",["면역"]="IMMUNE",
 ["처치"]="KILL",["실패"]="WIPE",["미확인"]="UNKNOWN",["환경"]="ENVIRONMENT",
 ["근접 공격"]="MELEE_ATTACK"
}
local function word(s) return L[words[s]] or s end
function R.eventText(s)
 if not s or R.activeLocale=="koKR" then return s end
 local a,b=s:match("^(.-)   (.+)$")
 if a and words[a] then return word(a).."   "..b end
 if a and words[b] then return a.."   "..word(b) end
 if a and b:find(" 피해$") then return a.."   "..b:gsub(" 피해$",function() return " "..L.DAMAGE end) end
 if s:find(" %(지속%)$") then return (s:gsub(" %(지속%)$",function() return " ("..L.PERIODIC..")" end)) end
 return word(s)
end
function R.encounterTitle(s)
 if not s or R.activeLocale=="koKR" then return s end
 return (s:gsub("  (%S+)$",function(v) return "  "..word(v) end))
end
function R.reportText(s)
 if R.activeLocale=="koKR" then return s end
 s=s:gsub("근접 공격",L.MELEE_ATTACK):gsub("미확인",L.UNKNOWN)
 local h,d,n=s:match("^(.-)%s+/%s+(%d+)초%s+/%s+사망 (%d+)회$")
 if h then return string.format(L.REPORT_TOTAL,R.encounterTitle(h),d,n) end
 local t,p=s:match("^첫 사망%s+([%d.]+)초%s+(.+)$")
 if t then return string.format(L.REPORT_FIRST,t,p) end
 t,n=s:match("^집중 사망%s+([%d.]+)초부터 5초간 (%d+)회")
 if t then return string.format(L.REPORT_BURST,t,n) end
 if s:find("^사망 기록 없음") then return L.NO_DEATH end
 if s:find("^마지막 피해는") then return L.REPORT_NOTE end
 if s:find("^마지막 피해 ") then return L.LAST_HIT..s:sub(#"마지막 피해"+1) end
 t,p=s:match("^▶ ([%d.]+)초%s+(.+)$")
 if t then return "▶ "..string.format(L.REPORT_DEATH,t,p) end
 local x=s:match("^%s+사망 시 유지%s+(.+)$")
 if x then return "    "..L.AT_DEATH.."   "..(x=="확인된 디버프 없음" and L.NO_KNOWN or x) end
 local item,delay=s:match("^%s+직전 제거%s+(.+)%s+사망 ([%d.]+)초 전$")
 if item then return "    "..string.format(L.REMOVED_BEFORE,item,delay) end
 local when,act,effect=s:match("^%s*([%d.]+)%s+디버프 (.-)%s%s+(.+)$")
 if when then return "    "..when.."   "..L.DEBUFF.." "..word(act).."   "..effect end
 return s
end
