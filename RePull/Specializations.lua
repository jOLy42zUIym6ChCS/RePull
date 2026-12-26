local _,R=...
local definitions={
 WARRIOR={{71,132355,"무기",21553},{72,132347,"분노",23894},{73,132341,"방어",23925}},
 PALADIN={{65,135920,"신성",20930},{66,135893,"보호",20925},{70,135873,"징벌",20920}},
 DRUID={{102,136096,"조화",24977},{103,132115,"야성"},{105,136041,"회복",18562}},
 MAGE={{62,135932,"비전",12042},{63,135810,"화염",11129},{64,135846,"냉기",11426}},
 PRIEST={{256,135940,"수양",10060},{257,237542,"신성"},{258,136207,"암흑",18807}},
 SHAMAN={{262,136048,"정기",16166},{263,237581,"고양",17364},{264,136052,"복원",16190}},
 WARLOCK={{265,136145,"고통",18881},{266,136172,"악마"},{267,136186,"파괴"}},
 ROGUE={{259,236270,"암살"},{260,132222,"전투",13750},{261,132320,"잠행",14183}},
 HUNTER={{253,461112,"야수",19574},{254,236179,"사격",1310786},{255,461113,"생존"}}
}
local builds={}
-- Imported build signatures are estimates, never used as combat role assignments.
function R.resolveSpec(d,p)
 local choices=definitions[p.token]
 p.specIcon=nil p.specLabel=nil
 if not choices then return end
 local chosen,estimated
 for _,row in ipairs(choices) do
  if row[1]==tonumber(p.specID or p.specId) then chosen=row break end
 end
 if not chosen then
  estimated=true
  local record=builds[string.format("%d/%.2f",d.encounter or 0,d.duration)]
  local key=p.guid and p.guid~="" and p.guid or p.name
  local slot=record and record[key]
  if slot and slot[1]==p.token then chosen=choices[slot[2]] end
  if not chosen then
   for _,a in ipairs(p.casts or {}) do
    for _,row in ipairs(choices) do
     if row[4] and row[4]==a[2] then
      if chosen and chosen~=row then return end
      chosen=row
     end
    end
   end
  end
 end
 if not chosen then return end
 local name,icon=chosen[3],chosen[2]
 local query=GetSpecializationInfoByID or (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfoByID)
 if query then
  local ok,id,title,_,image=pcall(query,chosen[1])
  if ok and id==chosen[1] and title and title~="" then
   name=title
   if image and image~=0 then icon=image end
  end
 end
 if R.activeLocale=="enUS" or R.activeLocale=="enGB" then
  name=({[71]="Arms",[72]="Fury",[73]="Protection",[65]="Holy",[66]="Protection",[70]="Retribution",
   [102]="Balance",[103]="Feral",[105]="Restoration",[62]="Arcane",[63]="Fire",[64]="Frost",
   [256]="Discipline",[257]="Holy",[258]="Shadow",[262]="Elemental",[263]="Enhancement",[264]="Restoration",
   [265]="Affliction",[266]="Demonology",[267]="Destruction",[259]="Assassination",[260]="Combat",[261]="Subtlety",
   [253]="Beast Mastery",[254]="Marksmanship",[255]="Survival"})[chosen[1]] or name
 end
 p.specIcon=icon
 p.specLabel=name..(estimated and (" ("..R.L.ESTIMATED..")") or "")
end
