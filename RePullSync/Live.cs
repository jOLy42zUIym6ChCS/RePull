using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.Threading;
using System.Threading.Tasks;
partial class Sync {
 string replayFile;
 FileSystemWatcher Observe(string dir,string filter){
  var w=new FileSystemWatcher(dir,filter);
  w.NotifyFilter=NotifyFilters.FileName|NotifyFilters.Size|NotifyFilters.LastWrite;
  w.Created+=Changed;w.Changed+=Changed;w.Renamed+=Changed;w.Deleted+=Changed;
  w.Error+=delegate{Interlocked.Exchange(ref failed,1);Interlocked.Exchange(ref dirty,1);};
  w.EnableRaisingEvents=true;
  return w;
 }
 Entry TestEntry(){
  var b=table.SelectedItems.Count==1?table.SelectedItems[0].Tag as Battle:null;
  return selected.FirstOrDefault(x=>x.value!=null&&x.tail==null&&(b==null||x.value==b));
 }
 async void Rehearse(){
  if(MultipleClients(Game(location.Text),true))return;
  if(busy){status.Text=IsEnglish?"Sync busy. Retry shortly.":"동기화 중입니다. 잠시 후 다시 누르세요.";return;}
  var entry=TestEntry();
  if(entry==null){
   status.Text=IsEnglish?"Sync or choose a single-file fight.":"동기화하거나 단일 파일 전투를 선택하세요.";return;
  }
  foreach(System.Windows.Forms.ListViewItem row in table.Items)
   if(row.Tag==entry.value){row.Selected=true;row.EnsureVisible();break;}
  var root=location.Text;
  busy=true;language.Enabled=auto.Enabled=sync.Enabled=browse.Enabled=false;
  try{
   status.Text=IsEnglish?"Testing encounter end...":"전투 종료 감지 테스트 중…";
   using(var isolated=new Sync()){
    status.Text=FightLabel(entry.value.label)+" · "+await Task.Run(()=>isolated.ReplayEnd(root,entry));
   }
  }catch(Exception e){status.Text=e.Message;}
  finally{busy=false;language.Enabled=auto.Enabled=sync.Enabled=browse.Enabled=true;if(quit)Close();}
 }
 string ReplayEnd(string root,Entry entry){
  var game=Game(root);
  if(game==""||game=="multiple")throw new IOException(IsEnglish?"One WoW client required":"와우 한 개를 실행하세요.");
  Arm(root,game);
  replayFile=Path.Combine(Path.GetTempPath(),"WoWCombatLog-Test-"+Guid.NewGuid().ToString("N")+".txt");
  using(var file=new FileStream(replayFile,FileMode.CreateNew,FileAccess.Write,FileShare.ReadWrite|FileShare.Delete,65536,FileOptions.DeleteOnClose))
  using(var writer=new StreamWriter(file,Utf,65536)){
   string end=null,msg;
   writer.WriteLine(entry.version);
   using(var source=OpenLog(entry.path)){
    source.Position=entry.begin;
    using(var reader=new StreamReader(source,Utf,false,65536)){
     string line;
     while((line=reader.ReadLine())!=null){
      if(line.Contains("  ENCOUNTER_END,")){end=line;break;}
      writer.WriteLine(line);
     }
    }
   }
   if(end==null)throw new IOException("ENCOUNTER_END missing");
   writer.Flush();
   // Index the incomplete encounter before enabling the same watcher as the live feed.
   Run(root,false,out msg);
   if(cache[replayFile].pending==null||cache[replayFile].pending.key!=entry.key)
    throw new IOException("ENCOUNTER_START mismatch");
   using(var w=Observe(Path.GetDirectoryName(replayFile),Path.GetFileName(replayFile))){
    auditAll=false;
    var sw=Stopwatch.StartNew();
    writer.WriteLine(end);writer.Flush();file.Flush(true);
    for(int k=0;k<12;k++){
     Thread.Sleep(250);
     if(Interlocked.Exchange(ref dirty,0)==0)continue;
     var result=Run(root,false,out msg);
     if(result!=null&&result.Count==1)return msg+" · "+sw.ElapsedMilliseconds+" ms";
    }
    throw new IOException(IsEnglish?"No END detected in 3s":"3초 내 종료 감지 실패");
   }
  }
 }
 const int Slots=100;
 const string Pending="-- RePull reserved\n";
 bool baseline;
 string sent="";
 static string Game(string root){
  var ids=new List<string>();
  foreach(var p in Process.GetProcessesByName("Wow"))using(p){
   try{if(String.Equals(p.MainModule.FileName,Path.Combine(root,"Wow.exe"),StringComparison.OrdinalIgnoreCase))
   ids.Add((DateTime.UtcNow-p.StartTime.ToUniversalTime()).TotalSeconds<25?"starting":p.StartTime.ToUniversalTime().Ticks.ToString(CultureInfo.InvariantCulture));}
   catch(System.ComponentModel.Win32Exception){}catch(InvalidOperationException){}
  }
  return ids.Count==1?ids[0]:ids.Count==0?"":"multiple";
 }
 static string Flag(string root,int i){return Path.Combine(Addon(root),"Ready"+i+".wav");}
 static string Part(string root,int i){
  string name=i<=3?"RePullIndex"+i:i<=6?"RePullData"+(i-3):"RePull_S"+i.ToString("000",CultureInfo.InvariantCulture);
  return Path.Combine(Path.GetDirectoryName(Addon(root)),name,"Inbox.lua");
 }
 static void RestoreFlags(string root){
  for(int i=0;i<=Slots;i++){
   var f=Flag(root,i);
   if(!File.Exists(f)&&File.Exists(f+".off"))File.Move(f+".off",f);
  }
 }
 static void ResetFlags(string root){
  var cursor=Path.Combine(Addon(root),"LiveCursor.lua");
  if(!File.Exists(cursor))return;
  if(File.Exists(Flag(root,0)+".off"))RestoreFlags(root);
  if(new FileInfo(cursor).Length>32)Save(cursor,"-- RePull position\n");
 }
 static void Remember(string root,string session,int seq){
  Save(Path.Combine(Addon(root),"LiveCursor.lua"),"local _,R=... R.liveSequence="+seq+" R.liveSession="+Q(session)+"\n");
  Save(Path.Combine(Addon(root),"LiveSession100.txt"),session+"\n"+seq);
 }
 static int Arm(string root,string session){
  if(session=="starting")throw new IOException(IsEnglish?"Waiting for WoW startup (25s)":"와우 시작 후 25초 동안 신호 파일을 준비합니다.");
  var state=Path.Combine(Addon(root),"LiveSession100.txt");
  if(File.Exists(state)){
   var parts=File.ReadAllLines(state);
   if(parts.Length>=2&&parts[0]==session)return int.Parse(parts[1]);
  }
  RestoreFlags(root);
  for(int i=1;i<=Slots;i++)
   if(!File.Exists(Part(root,i))||!File.Exists(Flag(root,i)))throw new IOException("RePull · 설치 확인 / Check installation #"+i);
  for(int i=0;i<=Slots;i++){
   var f=Flag(root,i);if(File.Exists(f+".off"))File.Replace(f,f+".off",null);else File.Move(f,f+".off");
   if(i>0 && new FileInfo(Part(root,i)).Length>64)File.WriteAllText(Part(root,i),Pending,Utf);
  }
  Remember(root,session,0);
  return 0;
 }
 static int PublishOne(string root,string session,Battle b){
  int seq=Arm(root,session)+1,i=1+(seq-1)%Slots;
  long published=(DateTime.UtcNow.Ticks-621355968000000000L)/10000000L;
  string data="local R={logs={},metrics={}}\n"+b.body+"\nR.session="+Q(session)+" R.seq="+seq+" R.published="+published+
   " R.comparison={"+Q(b.hp)+","+Q(b.first)+","+Q(b.deaths)+"}\nRePullPacket=R\n";
  var path=Part(root,i);var tmp=path+"."+Guid.NewGuid().ToString("N")+".tmp";
  try{File.WriteAllText(tmp,data,Utf);File.Replace(tmp,path,null);}
  finally{if(File.Exists(tmp))File.Delete(tmp);}
  Remember(root,session,seq);
  if(seq<=Slots){
   var f=Flag(root,i);
   try{if(File.Exists(f+".off"))File.Move(f+".off",f);}catch(IOException){}
  }
  return i;
 }
 static string SendResult(int i){
  return (IsEnglish?"Sent #":"전송 #")+i+" · "+(IsEnglish?"Check in-game chat":"게임 채팅 수신 확인");
 }
 void PublishNew(string root,List<Battle> list){
  sent="";
  try{
   string game=Game(root);
   if(game==""||game=="multiple")return;
   Arm(root,game);
   var last=selected.FirstOrDefault();
   if(last==null&&!baseline)return;
   foreach(var b in list.Where(x=>last==null||x.date>last.date).Reverse())sent=SendResult(PublishOne(root,game,b));
  }catch(Exception e){sent="Live · "+e.Message;}
 }
 void TestSend(){
  if(MultipleClients(Game(location.Text),true))return;
  if(busy||table.SelectedItems.Count!=1)return;
  var b=table.SelectedItems[0].Tag as Battle;
  if(b==null)return;
  try{
   var root=location.Text;var game=Game(root);
   if(game==""||game=="multiple"){status.Text=IsEnglish?"Run one WoW client for this test.":"테스트는 와우 한 개 실행 시 가능합니다.";return;}
   status.Text=SendResult(PublishOne(root,game,b));
  }catch(Exception e){status.Text=e.Message;}
 }
}


