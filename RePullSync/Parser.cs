using System;
using System.IO;
using System.Text;
using System.Linq;
using System.Collections.Generic;
using System.Drawing;
using System.Windows.Forms;
using System.Globalization;
using System.Threading;
class Sample {
 public double t,x,y,angle; public int hp,max;
}
class Outgoing {public double time; public int amount,target;}
class Cast {public int actor;public int spell;public double t;public int id;public string name,target;}
class Aura {
 public double start,end=double.PositiveInfinity;public int id,count;public string name,source,action;
 public string Label {get{return name+" ×"+count+"  ("+source+")";}}
}
static class DisplayNames {
 public static string Player(string name){
  return System.Text.RegularExpressions.Regex.Replace(name,@"-(?:PvP|PvE|RP|RPPvP)-(?:KR|US|EU|TW|CN|AU)$","",System.Text.RegularExpressions.RegexOptions.IgnoreCase).Replace('-', ' ').Trim();
 }
 public static string Unit(string guid,string name){return guid.StartsWith("Player-",StringComparison.Ordinal)?Player(name):name;}
}
class Member {
 public Dictionary<string,long> skills=new Dictionary<string,long>();
 public void AddSkill(int col,int id,string name,int value){
 if(value<=0)return;
 string k=col+","+id+","+Convert.ToBase64String(Encoding.UTF8.GetBytes(name));
 if(!skills.ContainsKey(k))skills[k]=0;
 skills[k]+=value;
 }
 public List<Aura> auras=new List<Aura>();
 public Dictionary<string,Aura> active=new Dictionary<string,Aura>();
 public List<string> changes=new List<string>();
 public void UpdateAura(double t,string e,string[] a,int count){
  string key=a[1]+":"+a[9];Aura prior;
  if(active.TryGetValue(key,out prior)){prior.end=t;active.Remove(key);}
  bool remove=e=="SPELL_AURA_REMOVED"||(e=="SPELL_AURA_REMOVED_DOSE"&&count==0);
  string action=remove?"제거":e=="SPELL_AURA_REFRESH"?"갱신":e.EndsWith("_DOSE")?"중첩 변경":"적용";
  int id;int.TryParse(a[9],out id);
  var next=new Aura{start=t,id=id,name=a[10],source=DisplayNames.Unit(a[1],a[2]),action=action,count=count>0?count:prior!=null&&action!="적용"?prior.count:1};
  if(!remove){active[key]=next;auras.Add(next);}
  changes.Add(t.ToString("F4")+"   디버프 "+action+"   "+next.Label);
 }
 public string[] Snapshot(double t){
  var lines=active.Values.Select(a=>"사망 시 유지   "+a.Label).ToList();
  if(lines.Count==0)lines.Add("사망 시 유지   확인된 디버프 없음");
  foreach(var a in auras.Where(x=>x.end<=t&&x.end>=t-.10001&&!auras.Any(y=>y.id==x.id&&y.source==x.source&&y.start==x.end)))
   lines.Add("직전 제거   "+a.Label+"   사망 "+(t-a.end).ToString("F3")+"초 전");
  foreach(var a in active.Values)a.end=t;
  active.Clear();
  return lines.ToArray();
 }
 public int npc; public string guid="";
 public string token;
 public string ClassToken(){
  if(token!=null)return token;
  foreach(var a in casts){
   switch(a.id){
    case 71:case 355:case 2457:case 2458:case 2565:case 23894:case 23925:case 11597:return "WARRIOR";
    case 1020:case 1044:case 4987:case 20271:case 20925:case 1239570:case 20920:return "PALADIN";
    case 116:case 133:case 1953:case 12042:case 12043:case 10199:case 1239700:case 10274:case 10181:return "MAGE";
    case 768:case 774:case 6795:case 9634:case 9821:case 9830:case 9907:case 9908:case 9881:case 18562:case 9841:return "DRUID";
    case 547:case 8143:case 8166:case 17364:case 10448:case 10432:case 10605:case 10623:case 10622:case 1064:return "SHAMAN";
    case 1857:case 5277:case 6774:case 13750:case 1758:case 11294:case 11281:case 11305:return "ROGUE";
    case 75:case 2643:case 3045:case 5118:case 20904:case 14290:return "HUNTER";
    case 603:case 688:case 11661:case 11665:case 11672:case 11700:case 17924:case 11713:return "WARLOCK";
    case 988:case 6346:case 10929:case 10901:case 10917:case 2060:case 10965:case 1240827:case 18807:case 10894:return "PRIEST";
   }
  }
  string[] names={"WARRIOR","PALADIN","MAGE","DRUID","SHAMAN","ROGUE","HUNTER","WARLOCK","PRIEST"};
  string[] skills={"방패 밀쳐내기|영웅의 일격|방어 태세|전투 태세|피의 갈증","정의의 문장|신성한 방패|왕의 축복|심판|빛의 섬광","비전 작렬|화염 작렬|신비한 화살|얼음 화살|화염구","급속 성장|야생의 징표|치유의 손길|환생|표범 변신|곰 변신","질풍의 토템|번개 보호막|대지 충격|연쇄 치유","과다출혈|목조르기|소멸|사전계획|사악한 일격","자동 사격|조준 사격|독사 쐐기","생명력 전환|고통의 파멸|원소의 저주|어둠의 화살","신의 권능: 보호막|회복의 기원|소생|어둠의 권능: 고통"};
  for(int j=0;j<names.Length;j++)if(casts.Any(c=>skills[j].Split('|').Contains(c.name)))return names[j];
  return "";
 }
 public List<Outgoing> dealt=new List<Outgoing>();
 public bool totem,hostile;public int number,icon; public string owner=""; public double born,seen,dead=-1;
 public List<Cast> casts=new List<Cast>(),hits=new List<Cast>(),revives=new List<Cast>();
 public string name; public List<Sample> points=new List<Sample>();
 public List<string> history=new List<string>();
 public double last=-100; public string hit=""; public long damage,heal,taken; public int kicks, dispels;
 public Sample At(double t){int l=0,r=points.Count;while(l<r){int m=(l+r)/2;if(points[m].t<=t)l=m+1;else r=m;}return l>0&&t-points[l-1].t<=4?points[l-1]:null;}
}
class Death {public double t;public Member who;public string hit;public string[] lines,auras;}
class Fight {
 public List<Cast> actions=new List<Cast>(),other=new List<Cast>();public int zone,encounter;public bool killed;
 public Dictionary<string,Member> units=new Dictionary<string,Member>();
 public Member Unit(string id,string name,string flags,double t){
  if(!id.StartsWith("Creature-")&&!id.StartsWith("Vehicle-"))return null;
  Member u;
  if(!units.TryGetValue(id,out u)){
   int mask=0,npc=0;
   if(flags.StartsWith("0x"))int.TryParse(flags.Substring(2),NumberStyles.HexNumber,CultureInfo.InvariantCulture,out mask);
   var parts=id.Split('-');if(parts.Length>5)int.TryParse(parts[5],out npc);
   bool hostile=(mask&64)!=0;
   bool totem=name.Contains("토템")||name.IndexOf("Totem",StringComparison.OrdinalIgnoreCase)>=0;
   if(!hostile&&!totem&&name!=boss.name)return null;
   u=new Member{number=units.Count+1,name=name,guid=id,hostile=hostile,totem=totem,npc=npc,born=t};
   units[id]=u;
  }
  u.seen=t;return u;
 }
 public Member boss=new Member();public string title; public double start,duration; public int first,end;
 public Dictionary<string,Member> team=new Dictionary<string,Member>();
 public List<Death> deaths=new List<Death>();
 public Member Person(string id,string name){
  if(!id.StartsWith("Player-",StringComparison.Ordinal))return null;
  Member p;if(!team.TryGetValue(id,out p))team[id]=p=new Member{name=name,guid=id};
  return p;
 }
 public IEnumerable<string> Report(){
  yield return title+"   /   "+duration.ToString("0")+"초   /   사망 "+deaths.Count+"회";
  if(deaths.Count==0)yield return "사망 기록 없음 · 제한 시간, 리셋 또는 로그 누락 여부 확인";
  else {
   var a=deaths[0];yield return "첫 사망   "+a.t.ToString("0.0")+"초   "+DisplayNames.Player(a.who.name)+"   ·   "+a.hit;
   var b=deaths.OrderByDescending(d=>deaths.Count(e=>e.t>=d.t&&e.t<=d.t+5)).First();
   var burst=deaths.Where(d=>d.t>=b.t&&d.t<=b.t+5).ToList();
   if(burst.Count>=2)yield return "집중 사망   "+b.t.ToString("0.0")+"초부터 5초간 "+burst.Count+"회 · 직전 공대 피해와 위치 확인";
   foreach(var g in deaths.Where(d=>d.hit!="미확인").GroupBy(d=>d.hit).OrderByDescending(g=>g.Count()).Take(4))
    yield return "마지막 피해   "+g.Key+"   × "+g.Count()+"   "+String.Join(", ",g.Select(d=>DisplayNames.Player(d.who.name)).Take(8));
  }
  yield return "마지막 피해는 사망 전 3초 이내 기록입니다. 공략 실패 원인은 추정입니다.";
  yield return "";yield return "캐릭터     /     DPS     /     유효 HPS     /     받은 피해     /     차단     /     해제";
  foreach(var m in team.Values.OrderByDescending(p=>p.damage))
   yield return String.Format("{0}    {1:N0}    {2:N0}    {3:N0}    {4}    {5}",DisplayNames.Player(m.name),m.damage/Math.Max(1,duration),m.heal/Math.Max(1,duration),m.taken,m.kicks,m.dispels);
 }
 public IEnumerable<string> Details(Member m){
  foreach(var d in deaths.Where(d=>m==null||m==d.who)){
   yield return String.Format("▶ {0:F1}초  {1}  ·  {2}",d.t,DisplayNames.Player(d.who.name),d.hit);
   foreach(var s in d.auras)yield return "    "+s;
   foreach(var s in d.lines)yield return "    "+s;
   yield return "";
  }
 }
}
class Reader {
 Dictionary<string,string> classes=new Dictionary<string,string>();
 static readonly Dictionary<string,string> Tokens=new Dictionary<string,string>{{"1482","MAGE"},{"1484","DRUID"},{"1485","HUNTER"},{"1486","PALADIN"},{"1487","PRIEST"},{"1488","ROGUE"},{"1489","SHAMAN"},{"1490","WARLOCK"},{"1491","WARRIOR"}};
 public List<Fight> fights=new List<Fight>();public List<string> raw=new List<string>();
 Fight f; bool boss,advanced; double prev,day;
 static int Num(string s){int n;int.TryParse(s,out n);return n;}
 static double Real(string s){double n;double.TryParse(s,NumberStyles.Float,CultureInfo.InvariantCulture,out n);return n;}
 public static string[] Split(string s){
  var a=new List<string>();int b=0;bool q=false;
  for(int i=0;i<s.Length;i++){if(s[i]=='"')q=!q;if(s[i]==','&&!q){a.Add(s.Substring(b,i-b).Trim('"'));b=i+1;}}
  a.Add(s.Substring(b).Trim('"'));return a.ToArray();
 }
 public void Feed(string line){
  int idx=0;int pos=line.IndexOf("  ",StringComparison.Ordinal);int k=line.IndexOf(' ')+1;
  if(k<=0||pos<k+8)return;
  double now=Num(line.Substring(k,2))*3600+Num(line.Substring(k+3,2))*60+Real(line.Substring(k+6,pos-k-6))+day;
  if(now<prev-43200){day+=86400;now+=86400;}
  var a=Split(line.Substring(pos+2));string e=a[0];
  if(e=="COMBAT_LOG_VERSION"){advanced=line.Contains("ADVANCED_LOG_ENABLED,1");f=null;boss=false;}
  if(e=="ENCOUNTER_START"&&a.Length>2){boss=true;f=null;}
  if(f==null||(!boss&&(now-prev>25||now-f.start>600))){
   f=new Fight{title=line.Substring(k,8)+"  "+(boss?a[2]:"일반 구간"),start=now,first=idx};fights.Add(f);
  }
  if(e=="ENCOUNTER_START"&&a.Length>2){f.boss.name=a[2];f.encounter=Num(a[1]);if(a.Length>5)f.zone=Num(a[5]);}
  prev=now;double t=now-f.start;f.duration=t;f.end=idx;
  if(e=="ENCOUNTER_END"&&a.Length>5){f.killed=a[5]=="1";f.title+=a[5]=="1"?"  처치":"  실패";boss=false;f=null;return;}
  if(e=="COMBATANT_INFO"&&a.Length>25&&Tokens.ContainsKey(a[25]))classes[a[1]]=Tokens[a[25]];
  if(a.Length<9||e=="COMBATANT_INFO")return;
  var s= f.Person(a[1],a[2]);var d=f.Person(a[5],a[6]);
  if(s!=null)classes.TryGetValue(a[1],out s.token);
  if(d!=null)classes.TryGetValue(a[5],out d.token);
  var srcUnit=boss?f.Unit(a[1],a[2],a[3],t):null;
  var dstUnit=boss?f.Unit(a[5],a[6],a[7],t):null;
  if(dstUnit!=null){
   if(e=="UNIT_DIED"||e=="UNIT_DESTROYED"||e=="UNIT_DISSIPATES")dstUnit.dead=t;
   if(e=="SPELL_SUMMON"&&a.Length>9){dstUnit.icon=Num(a[9]);dstUnit.owner=a[1];}
  }
  Member source=s??(a[2]==f.boss.name?f.boss:null),dest=d??(a[6]==f.boss.name?f.boss:null);
  if(f.boss.npc==0&&(source==f.boss||dest==f.boss)){
   var fields=(source==f.boss?a[1]:a[5]).Split('-');
   if(fields.Length>=7&&fields[0]=="Creature")f.boss.npc=Num(fields[5]);
  }
  if(e=="SPELL_RESURRECT"&&d!=null&&a.Length>10&&a[1]!=a[5])d.revives.Add(new Cast{t=t,id=Num(a[9]),name=a[10],target=DisplayNames.Unit(a[1],a[2])});
  if(e=="SPELL_CAST_SUCCESS"&&source!=null&&a.Length>=12)source.casts.Add(new Cast{t=t,id=Num(a[9]),name=a[10],target=a[6]=="nil"?"":DisplayNames.Unit(a[5],a[6])});
  bool swing=e.StartsWith("SWING_"),env=e=="ENVIRONMENTAL_DAMAGE";
  int offset=swing?9:env?10:12;
  string skill=swing?"근접 공격":env&&a.Length>9?a[9]:a.Length>10?a[10]:e;
  if(d!=null&&a.Length>=13&&a[12]=="DEBUFF"&&(e=="SPELL_AURA_APPLIED"||e=="SPELL_AURA_REMOVED"||e=="SPELL_AURA_REFRESH"||e=="SPELL_AURA_APPLIED_DOSE"||e=="SPELL_AURA_REMOVED_DOSE")){
   d.UpdateAura(t,e,a,a.Length>13&&e.EndsWith("_DOSE")?Num(a[13]):0);return;
  }
  if(e=="UNIT_DIED"&&d!=null){
   f.deaths.Add(new Death{who=d,t=t,hit=t-d.last<=3?d.hit:"미확인",auras=d.Snapshot(t),lines=d.history.Where(x=>Real(x.Split(' ')[0])>=t-10.05).TakeLastN(14).Concat(d.changes.Where(x=>Real(x.Split(' ')[0])>=t-10.0001)).OrderBy(x=>Real(x.Split(' ')[0])).ToArray()});
   d.last=-100;d.history.Clear();d.changes.Clear();return;
  }
  if(s!=null){if(e=="SPELL_INTERRUPT"){s.kicks++;s.AddSkill(5,Num(a[9]),skill,1);}if(e=="SPELL_DISPEL"){s.dispels++;s.AddSkill(6,Num(a[9]),skill,1);}}
  int z=offset;
  if(advanced&&a.Length>=offset+19&&(a[offset].StartsWith("Player-")||a[offset].Contains("-")||a[offset]=="0000000000000000")){
   z+=19;
   Member p=a[offset]==a[1]?source:a[offset]==a[5]?dest:null;
   Member actor=a[offset]==a[1]?srcUnit:a[offset]==a[5]?dstUnit:null;
   if(actor!=null){
    double ax=Real(a[offset+14]),ay=Real(a[offset+15]);
    int hp=Num(a[offset+2]),max=Num(a[offset+3]);
    if(max>0&&(actor.points.Count==0||t-actor.points.Last().t>=.20||hp==0&&actor.points.Last().hp>0))
     actor.points.Add(new Sample{t=t,x=ax,y=ay,hp=hp,max=max,angle=Real(a[offset+17])});
   }
   if(p!=null){
    double x=Real(a[offset+14]),y=Real(a[offset+15]);
    if((x!=0||y!=0)&&(p.points.Count==0||t-p.points.Last().t>=0.2))
     p.points.Add(new Sample{t=t,x=x,y=y,angle=Real(a[offset+17]),hp=Num(a[offset+2]),max=Num(a[offset+3])});
   }
  }
  int flags=0;
  bool enemy=a[1].StartsWith("Creature-")&&a[3].StartsWith("0x")&&int.TryParse(a[3].Substring(2),NumberStyles.HexNumber,CultureInfo.InvariantCulture,out flags)&&(flags&0x40)!=0;
  if((source==f.boss||enemy)&&boss){
   string kind=null,detail=a[6]=="nil"?"":DisplayNames.Unit(a[5],a[6]);
   if(e=="SPELL_CAST_START")kind="시전 시작";
   if(e=="SPELL_CAST_SUCCESS")kind="시전 성공";
   if(e=="SPELL_CAST_FAILED")kind="시전 실패";
   if(e=="SWING_DAMAGE"&&a.Length>z){kind="평타";detail+="   "+Num(a[z]).ToString("N0")+" 피해";}
   if(e=="SWING_MISSED"&&a.Length>9){kind="평타";string why=a[9];detail+="   "+(why=="MISS"?"빗나감":why=="DODGE"?"회피":why=="PARRY"?"무기 막기":why=="IMMUNE"?"면역":why);}
   if((e=="SPELL_DAMAGE"||e=="SPELL_PERIODIC_DAMAGE"||e=="RANGE_DAMAGE")&&a.Length>z){kind="피해";detail+="   "+Num(a[z]).ToString("N0");}
   if(kind!=null)(source==f.boss?f.actions:f.other).Add(new Cast{actor=srcUnit==null?0:srcUnit.number,t=t,id=swing?6603:Num(a[9]),name=kind+(swing?"":"   "+skill),target=(source==f.boss?"":a[2]+" → ")+detail});
  }
  if((dest==f.boss||dstUnit!=null&&dstUnit.hostile)&&e=="SPELL_INTERRUPT"&&a.Length>13)(dest==f.boss?f.actions:f.other).Add(new Cast{actor=dstUnit==null?0:dstUnit.number,t=t,id=Num(a[12]),name="차단   "+a[13],target=(dest==f.boss?"":a[6]+" → ")+DisplayNames.Unit(a[1],a[2])});
  bool hurt=e.EndsWith("_DAMAGE")||e=="DAMAGE_SHIELD"||e=="DAMAGE_SPLIT";
  bool heal=e=="SPELL_HEAL"||e=="SPELL_PERIODIC_HEAL";
  if((!hurt&&!heal)||a.Length<=z)return;
  int amount=Num(a[z]);if(heal&&a.Length>z+2)amount=Math.Max(0,amount-Num(a[z+2]));
  if(hurt&&s!=null&&amount>0&&dstUnit!=null&&dstUnit.hostile)
   s.dealt.Add(new Outgoing{time=t,amount=amount,target=dstUnit.number});
  if(s!=null){s.AddSkill(hurt?2:3,swing?6603:env?0:Num(a[9]),skill,amount);if(hurt)s.damage+=amount;else s.heal+=amount;}
  if(d==null)return;
  string hit=skill+" · "+DisplayNames.Unit(a[1],a[2]);
  if(hurt&&amount>0){d.last=t;d.hit=hit;d.taken+=amount;
   string label=swing?"평타":e=="SPELL_PERIODIC_DAMAGE"?skill+" (지속)":skill;
   d.hits.Add(new Cast{t=t,id=amount,spell=swing?6603:env?0:Num(a[9]),name=label,target=a[2]=="nil"?"환경":DisplayNames.Unit(a[1],a[2])});}
  if(amount>0){
   d.history.Add(String.Format("{0:F1}   {1}{2:N0}   {3}",t,hurt?"−":"+",amount,hit));
   if(d.history.Count>32)d.history.RemoveAt(0);
  }
 }
}
static class Ext { public static string[] TakeLastN(this IEnumerable<string> a,int n){return a.Reverse().Take(n).Reverse().ToArray();} }

partial class Sync {
 static string Q(string s){return "\""+s.Replace("\\","\\\\").Replace("\"","\\\"").Replace("\r"," ").Replace("\n"," ").Replace("|","｜")+"\"";}
 static string N(double x){return x.ToString("0.00",CultureInfo.InvariantCulture);}
 static void WriteFight(Fight f,StreamWriter w,string log){
   w.WriteLine("R.logs[#R.logs+1]={file="+Q(log)+",title="+Q(f.title)+",duration="+N(f.duration)+",zone="+f.zone+",load=function() return {zone="+f.zone+",encounter="+f.encounter+",duration="+N(f.duration)+",actions={");
   foreach(var a in f.actions)w.WriteLine("{"+N(a.t)+","+a.id+","+Q(a.name)+","+Q(a.target)+(true?","+a.actor:"")+"},");
   w.WriteLine("},other={");
   foreach(var a in f.other)w.WriteLine("{"+N(a.t)+","+a.id+","+Q(a.name)+","+Q(a.target)+(true?","+a.actor:"")+"},");
   w.WriteLine("},summary={");
   foreach(var s in f.Report())w.WriteLine(Q(s)+",");
   w.WriteLine("},deaths={");
   foreach(var s in f.Details(null))w.WriteLine(Q(s)+",");
   w.WriteLine("},falls={");
   foreach(var d in f.deaths)w.WriteLine("{"+N(d.t)+","+Q(d.who.name)+","+Q(d.hit)+"},");
   w.WriteLine("},killed="+(f.killed?"true":"false")+",units={");
   foreach(var u in f.units.Values.OrderBy(u=>u.number)){
    w.WriteLine("["+u.number+"]={name="+Q(u.name)+",npc="+u.npc+",born="+N(u.born)+",last="+N(u.seen)+",dead="+N(u.dead)+",totem="+(u.totem?"true":"false")+",enemy="+(u.hostile?"true":"false")+",icon="+u.icon+",owner="+Q(u.owner)+",points=(function() return {");
    foreach(var a in u.points)w.WriteLine("{"+N(a.t)+","+N(a.x)+","+N(a.y)+","+a.hp+","+a.max+(true?","+N(a.angle):"")+"},");
    w.WriteLine("} end)()},");
   }
   w.WriteLine("},people={");
   foreach(var p in f.team.Values.Concat(new[]{f.boss}).Where(p=>p.name!=null)){
    w.WriteLine("{name="+Q(p.name)+",boss="+(p==f.boss?"true":"false")+",npc="+p.npc+",guid="+Q(p.guid)+",class="+Q(p.ClassToken())+",revives={");
    foreach(var a in p.revives)w.WriteLine("{"+a.t.ToString("F4")+","+a.id+","+Q(a.name)+","+Q(a.target)+"},");
    w.WriteLine("},casts={");
    foreach(var a in p.casts)w.WriteLine("{"+N(a.t)+","+a.id+","+Q(a.name)+","+Q(a.target)+"},");
    w.WriteLine("},dealt=(function() return {");
    foreach(var a in p.dealt)w.WriteLine("{"+a.time.ToString("F4")+","+a.amount+","+a.target+"},");
    w.WriteLine("} end)(),hits={");
    foreach(var hit in p.hits)w.WriteLine("{"+hit.t.ToString("F4")+","+hit.id+","+Q(hit.name)+","+Q(hit.target)+","+hit.spell+"},");
    w.WriteLine("},auras={");
    foreach(var a in p.auras)w.WriteLine("{"+a.start.ToString("F4")+","+Math.Min(f.duration,a.end).ToString("F4")+","+a.id+","+Q(a.name)+","+a.count+","+Q(a.source)+","+Q(a.action)+"},");
    w.WriteLine("},points={");
    foreach(var a in p.points)w.WriteLine("{"+N(a.t)+","+N(a.x)+","+N(a.y)+","+a.hp+","+a.max+","+N(a.angle)+"},");
    w.WriteLine("}},");
   }
   w.WriteLine("}} end}");
 }
 static void WriteMetrics(Fight f,StreamWriter w,string log){
   w.WriteLine("R.metrics["+Q(f.encounter+"/"+N(f.duration)) + "]={");
 foreach(var p in f.team.Values){
 w.WriteLine("["+Q(p.name)+"]={");
 foreach(var entry in p.skills){
 var k=entry.Key.Split(',');
 w.WriteLine("{"+k[0]+","+k[1]+","+Q(Encoding.UTF8.GetString(Convert.FromBase64String(k[2])))+","+entry.Value+"},");
 }
 w.WriteLine("},");
 }
 w.WriteLine("}");
 }
}
