using System;
using System.IO;
using System.Text;
using System.Linq;
using System.Collections.Generic;
using System.Globalization;
using System.Threading;
using System.Threading.Tasks;
using System.Drawing;
using System.Windows.Forms;
partial class Sync : Form {
 const string Header="-- RePull Sync 0.2";
 static readonly Encoding Utf=new UTF8Encoding(false,true);
 class Battle {public string key,label,body,file,hp,first,deaths;public int zone;public DateTime date; public double seconds;}
 static string Addon(string root){return Path.Combine(root,"Interface","AddOns","RePull");}
 static string Logs(string root){return Path.Combine(root,"Logs");}
 static string Toc(string root){return Path.Combine(Addon(root),"RePull.toc");}
 static bool Valid(string root){return !String.IsNullOrEmpty(root)&&File.Exists(Toc(root))&&Directory.Exists(Logs(root));}
 static string FindRoot(string path){
  for(var d=new DirectoryInfo(path);d!=null;d=d.Parent)if(Valid(d.FullName))return d.FullName;
  return "";
 }
 static void Save(string path,string text){
  string tmp=path+"."+Guid.NewGuid().ToString("N")+".tmp";
  try{
   File.WriteAllText(tmp,text,Utf);
   if(File.Exists(path))File.Replace(tmp,path,path+".previous");else File.Move(tmp,path);
  }finally{if(File.Exists(tmp))File.Delete(tmp);}
 }
 static FileInfo[] Files(string root){
  return new DirectoryInfo(Logs(root)).GetFiles("WoWCombatLog*.txt").OrderByDescending(p=>p.LastWriteTimeUtc).ToArray();
 }
 class Entry {
  public string key,path,version,tail,signature;
  public Entry source,finish;
  public DateTime date;
  public long begin,end;
  public Battle value;
 }
 class LogCursor {
  public long offset,created,modified,length;
  public string version;
  public Entry pending,orphan,joined;
  public bool sawEncounter;
  public List<Entry> entries=new List<Entry>();
  public LogCursor Copy(){
   var c=(LogCursor)MemberwiseClone();c.entries=new List<Entry>(entries);return c;
  }
 }
 Dictionary<string,LogCursor> cache=new Dictionary<string,LogCursor>(StringComparer.OrdinalIgnoreCase);
 List<Entry> selected=new List<Entry>();
 long scanned,converted;
 static FileStream OpenLog(string path){
  return new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete,65536,FileOptions.SequentialScan);
 }
 static void Marker(LogCursor c,string path,string line,long start,long end){
  int pos=line.IndexOf("  ",StringComparison.Ordinal);
  if(pos<1)return;
  var fields=Reader.Split(line.Substring(pos+2));
  if(fields[0]=="COMBAT_LOG_VERSION"){c.version=line;c.pending=null;return;}
  if(fields[0]=="ENCOUNTER_START"){
   c.sawEncounter=true;c.pending=null;
   if(c.version==null||!c.version.Contains("ADVANCED_LOG_ENABLED,1")||fields.Length<6)return;
   int size,id,zone;DateTime dt;
   if(!int.TryParse(fields[4],out size)||!int.TryParse(fields[1],out id))return;
   if(id!=251084 && id!=1084 && (!int.TryParse(fields[5],out zone)||zone<=0))return;
   if(size<10&&id!=251084&&id!=1084&&!(id>=3337&&id<=3349)&&!(id>=3483&&id<=3491))return;
   string stamp=line.Substring(0,pos);
   if(!DateTime.TryParse(stamp,CultureInfo.InvariantCulture,DateTimeStyles.None,out dt))return;
   c.pending=new Entry{signature=String.Join("|",fields.Skip(1).Take(4)),key=stamp+"#"+id,path=path,date=dt,begin=start,version=c.version};
  }else if(fields[0]=="ENCOUNTER_END"){
   if(!c.sawEncounter&&fields.Length>=6&&c.version!=null&&c.version.Contains("ADVANCED_LOG_ENABLED,1")){
    DateTime ended;
    if((fields[5]=="0"||fields[5]=="1")&&DateTime.TryParse(line.Substring(0,pos),CultureInfo.InvariantCulture,DateTimeStyles.None,out ended))
     c.orphan=new Entry{path=path,date=ended,signature=String.Join("|",fields.Skip(1).Take(4)),end=end};
   }
   c.sawEncounter=true;
   if(c.pending==null)return;
   var e=c.pending;c.pending=null;
   if(fields.Length<6||!e.key.EndsWith("#"+fields[1],StringComparison.Ordinal)||(fields[5]!="0"&&fields[5]!="1"))return;
   e.end=end;c.entries.Add(e);
 
  }
 }
 // Keep the byte offset of the last complete line, even when a UTF-8 character is split.
 void IndexFile(FileInfo file,LogCursor c){
  using(var input=OpenLog(file.FullName)){
   input.Position=c.offset;
   long limit=c.length,pos=c.offset;
   byte[] buf=new byte[65536],head=new byte[4096];int used=0;
   while(pos<limit){
    int n=input.Read(buf,0,(int)Math.Min(buf.Length,limit-pos));
    if(n==0)throw new EndOfStreamException();
    scanned+=n;
    for(int i=0;i<n;){
     int nl=Array.IndexOf<byte>(buf,10,i,n-i);
     int len=(nl<0?n:nl)-i;
     int take=Math.Min(head.Length-used,len);
     if(take>0)Buffer.BlockCopy(buf,i,head,used,take);
     used+=take;
     if(nl<0)break;
     if(used>20&&used<head.Length){
      int space=Array.IndexOf<byte>(head,32,0,Math.Min(used,64));
      int sep=space<0?-1:Array.IndexOf<byte>(head,32,space+1,used-space-1);
      if(sep>0&&sep+3<used&&head[sep+1]==32&&(head[sep+2]==69||head[sep+2]==67)){
       if(head[sep+3]==78||head[sep+3]==79)
        Marker(c,file.FullName,Utf.GetString(head,0,used).TrimStart('\uFEFF').TrimEnd('\r'),c.offset,pos+nl+1);
      }
     }
     used=0;c.offset=pos+nl+1;i=nl+1;
    }
    pos+=n;
   }
  }
 }
 // Only the completed encounter is decoded by the combat parser.
 Battle ConvertEntry(Entry e){
  var parser=new Reader();parser.Feed(e.version);parser.fights.Clear();
  bool complete=false,shared=false;
  var creatures=new HashSet<string>();
  foreach(string path in e.tail==null?new[]{e.path}:new[]{e.path,e.tail}){
   using(var input=OpenLog(path)){
    input.Position=path==e.path?e.begin:0;
    using(var sr=new StreamReader(input,Encoding.UTF8,false,65536)){
     string line;
     while((line=sr.ReadLine())!=null){
      if(e.tail!=null){
       if(line.Contains("  COMBAT_LOG_VERSION,")){
        if(!line.Contains("ADVANCED_LOG_ENABLED,1"))return null;
        continue;
       }
       if(path==e.tail&&line.Contains("  ENCOUNTER_START,"))return null;
       for(int i=line.IndexOf("Creature-",StringComparison.Ordinal);i>=0&&!shared;i=line.IndexOf("Creature-",i+9,StringComparison.Ordinal)){
        int j=line.IndexOf(',',i);if(j<0)break;
        string guid=line.Substring(i,j-i);
        if(path==e.path)creatures.Add(guid);
        else shared=creatures.Contains(guid);
       }
      }
      parser.Feed(line);
      if(line.Contains("  ENCOUNTER_END,")){complete=true;break;}
     }
    }
   }
   if(complete)break;
  }
  if(e.tail!=null&&!shared)return null;
  if(!complete||parser.fights.Count!=1)throw new IOException(T("전투 기록이 변경됐습니다. 다시 동기화하세요."));
  converted++;
  var f=parser.fights[0];
  if(f.encounter==251084)f.encounter=1084;
  if(f.encounter==1084)f.zone=249;
  if(f.encounter<=0||f.duration<=0||f.team.Count==0||f.zone<=0)return null;
  string label=Path.GetFileNameWithoutExtension(e.path);
  using(var mem=new MemoryStream()){
   using(var w=new StreamWriter(mem,Utf,65536,true)){WriteFight(f,w,label);WriteMetrics(f,w,label);}
   var pt=f.boss.points.LastOrDefault(x=>x.max>0&&x.hp>=0);
   return new Battle{file=label,zone=f.zone,hp=f.killed?"0%":pt==null?"-":(100.0*pt.hp/pt.max).ToString("0.0")+"%",first=f.deaths.Count==0?"-":TimeSpan.FromSeconds(f.deaths[0].t).ToString(@"mm\:ss\.f"),deaths=f.deaths.Count.ToString(),key=e.key,date=e.date,label=f.title,seconds=f.duration,body=Utf.GetString(mem.ToArray())};
  }
 }
 List<Battle> Run(string root,bool force,out string message){
  Thread.CurrentThread.CurrentCulture=CultureInfo.InvariantCulture;
  if(!Valid(root))throw new IOException(T("Logs 폴더와 Interface\\AddOns\\RePull 설치를 확인하세요."));
  savedFight=false;message="";
  var next=new Dictionary<string,LogCursor>(StringComparer.OrdinalIgnoreCase);
  foreach(var f in replayFile==null?Files(root):new[]{new FileInfo(replayFile)}){
   byte unused;
   bool signaled=touched.TryRemove(f.FullName,out unused);
   LogCursor unchanged;
   if(!force&&!auditAll&&!signaled&&cache.TryGetValue(f.FullName,out unchanged)){
    next[f.FullName]=unchanged;continue;
   }
   f.Refresh();
   long live;
   using(var stream=OpenLog(f.FullName))live=stream.Length;
   LogCursor c;
   if(force||!cache.TryGetValue(f.FullName,out c)||c.created!=f.CreationTimeUtc.Ticks||c.length>live||
      (c.length==live&&c.modified!=f.LastWriteTimeUtc.Ticks)) c=new LogCursor();
   else c=c.Copy();
   c.length=live;c.created=f.CreationTimeUtc.Ticks;c.modified=f.LastWriteTimeUtc.Ticks;
   if(live>c.offset)IndexFile(f,c);
   next[f.FullName]=c;
  }
  var joined=new List<Entry>();
  foreach(var cursor in next.Values.Where(x=>x.orphan!=null)){
   var end=cursor.orphan;
   var begin=next.Values.Select(x=>x.pending).Where(x=>x!=null&&x.path!=end.path&&x.date<end.date&&end.date-x.date<TimeSpan.FromMinutes(60)).OrderByDescending(x=>x.date).FirstOrDefault();
   if(begin==null||begin.signature!=end.signature)continue;
   if(cursor.joined==null||cursor.joined.source!=begin||cursor.joined.finish!=end)
    cursor.joined=new Entry{source=begin,finish=end,path=begin.path,tail=end.path,version=begin.version,begin=begin.begin,date=begin.date,key=begin.key,end=end.end};
   joined.Add(cursor.joined);
  }
  var entries=next.Values.SelectMany(c=>c.entries).Concat(joined).OrderByDescending(e=>e.date).GroupBy(e=>e.key).Select(g=>g.First()).ToList();
  if(!force&&cache.Count>0&&entries.Take(30).SequenceEqual(selected)){cache=next;return null;}
  var list=new List<Battle>();
  foreach(var e in entries){
   if(e.value==null)e.value=ConvertEntry(e);
   if(e.value!=null)list.Add(e.value);
   if(list.Count==30)break;
  }
  entries=entries.Take(30).ToList();
  if(list.Count==0){baseline=true;cache=next;selected=entries;message=T("완료된 고급 전투 기록이 없습니다. 기존 데이터 유지");return list;}
  PublishNew(root,list);
  if(replayFile!=null){message=sent;return list;}
  var sb=new StringBuilder(Header+"\nlocal _,R=...\nlocal previous=R.logs or {}\nR.logs={} R.metrics=R.metrics or {}\n");
  foreach(var b in list)sb.Append(b.body);
  sb.Append(@"local known={}
local function id(l) return l.file..'/'..l.title..'/'..l.duration end
for _,l in ipairs(R.logs) do known[id(l)]=true end
for _,l in ipairs(previous) do
 if not known[id(l)] then R.logs[#R.logs+1]=l end
end
if R.sampleOffset then R.sampleOffset=#R.logs-(#previous-R.sampleOffset) end
R.initial=1
R.data=R.logs[1].load()
");
  string path=Path.Combine(Addon(root),"SyncData.lua"),toc=Toc(root);
  string manifest=File.ReadAllText(toc,Utf);
  var lines=manifest.Split('\n').Select(x=>x.Trim()).ToArray();
  if(!lines.Contains("RePull.lua")||!lines.Contains("Names.lua"))throw new IOException(T("지원하지 않는 RePull 설치입니다."));
  bool register=!lines.Contains("SyncData.lua");
  string old=File.Exists(path)?File.ReadAllText(path,Utf):"";
  if(old.Length>0&&!old.StartsWith(Header,StringComparison.Ordinal)&&!old.StartsWith("-- RePull Sync 0.1",StringComparison.Ordinal))throw new IOException(T("기존 SyncData.lua가 다른 형식입니다. 원본을 보존했습니다."));
  string generated=sb.ToString();
  if(generated!=old)Save(path,generated);
  if(register){
   if(File.ReadAllText(toc,Utf)!=manifest)throw new IOException(T("애드온이 변경되었습니다. 다시 시도하세요."));
   Save(toc,manifest.Insert(manifest.IndexOf("Names.lua",StringComparison.Ordinal),"SyncData.lua\r\n"));
  }
  savedFight=!register && generated!=old;message=register?T("첫 연결 완료 · 와우를 다시 시작하세요"):generated!=old?T("동기화 완료 · 게임에서 /reload 후 /rr"):T("최신 상태 · 변경 없음");

  foreach(var oldEntry in selected)if(!entries.Contains(oldEntry))oldEntry.value=null;
  cache=next;selected=entries;return list;
 }
 readonly Color gold=Color.FromArgb(232,187,105),muted=Color.FromArgb(182,175,161),card=Color.FromArgb(34,31,27);
 Button sync,browse;CheckBox auto;Label status,location,count;ListView table;
 NotifyIcon tray; bool busy,savedFight;
 T Put<T>(T c,string text,int x,int y,int w,int h) where T:Control{
  c.Text=text;c.SetBounds(x,y,w,h);c.ForeColor=ForeColor;Controls.Add(c);return c;
 }
 Button Btn(string text,int x,int y,int w){
  Button b=Put(new Button(),text,x,y,w,36);b.FlatStyle=FlatStyle.Flat;b.BackColor=card;b.FlatAppearance.BorderSize=0;b.Cursor=Cursors.Hand;return b;
 }
 FileSystemWatcher watcher;
 int dirty,failed;
 readonly System.Collections.Concurrent.ConcurrentDictionary<string,byte> touched=new System.Collections.Concurrent.ConcurrentDictionary<string,byte>(StringComparer.OrdinalIgnoreCase);
 bool auditAll=true;
 DateTime nextProbe=DateTime.MinValue,nextAudit=DateTime.MinValue;

 readonly Label mode=new Label();
 string watchedGame="";
 bool pausedForClients;
 bool MultipleClients(string game,bool manual=false){
  if(game!="multiple"){
   if(pausedForClients){
    pausedForClients=false;
    if(toast!=null)toast.Dismiss();
    status.Text=IsEnglish?"Multiple-client pause ended":"다중 실행으로 인한 일시정지 해제";
    mode.Text=auto.Checked?T("와우 실행 대기 중"):T("수동 모드");
   }
   return false;
  }
  if(watcher!=null){StopWatch();auditAll=true;}
  string title=IsEnglish?"RePull Sync paused":"와우 다중 실행 · RePull Sync 중지";
  string hint=IsEnglish?"Keep just one WoW client open.":"와우를 하나만 실행해 주세요.";
  mode.Text=title;status.Text=hint;
  if(!pausedForClients||manual)DisplayToast(corner,horizontal,vertical,seconds,title,hint);
  pausedForClients=true;
  return true;
 }
 void Changed(object sender,FileSystemEventArgs e){touched[e.FullPath]=1;Interlocked.Exchange(ref dirty,1);}
 void StopWatch(){
  watchedGame="";
  if(watcher!=null){watcher.Dispose();watcher=null;}
  Interlocked.Exchange(ref dirty,0);
 }
 void TickWatch(){
  if(busy||(!auto.Checked&&!pausedForClients))return;
  try{
   var now=DateTime.UtcNow;
   if(Interlocked.Exchange(ref failed,0)!=0){StopWatch();nextProbe=DateTime.MinValue;}
   if(now>=nextProbe){
    nextProbe=now.AddSeconds(2);
    string game=Game(location.Text);
    if(MultipleClients(game)||!auto.Checked)return;
    if(watcher!=null&&watchedGame!=game){StopWatch();auditAll=true;}
    if(game==""){
     try{if(Valid(location.Text))ResetFlags(location.Text);}catch(IOException){}
     mode.Text=T("와우 실행 대기 중");
     if(watcher!=null){StopWatch();auditAll=true;}
     return;
    }
    if(watcher==null||!watcher.EnableRaisingEvents){
     if(game=="starting"){
      ResetFlags(location.Text);
      mode.Text=IsEnglish?"Waiting for WoW startup (25s)":"와우 시작 대기 중 (25초)";
      return;
     }
     try{Arm(location.Text,game);}catch(Exception e){status.Text=e.Message;return;}
     StopWatch();
     watchedGame=game;
     watcher=Observe(Logs(location.Text),"WoWCombatLog*.txt");
     nextAudit=DateTime.MinValue;
     mode.Text=T("와우 실행 중  ·  로그 감시 중");
     Interlocked.Exchange(ref dirty,1);
    }
   }
   if(watcher!=null&&(Interlocked.Exchange(ref dirty,0)!=0||now>=nextAudit)){
    auditAll=now>=nextAudit; if(auditAll)nextAudit=now.AddSeconds(1);Start(false);
   }
  }catch(Exception ex){auto.Checked=false;status.Text=ex.Message;}
 }
 async void Start(bool force){
  if(busy||MultipleClients(Game(location.Text),force))return;
  busy=true;language.Enabled=auto.Enabled=sync.Enabled=browse.Enabled=false;
  string root=location.Text,msg="";
  bool notify=!force&&cache.Count>0;
  if(force)status.Text=T("전투 기록 확인 중…");
  try{
   var list=await Task.Run(()=>Run(root,force,out msg));
   if(list==null)return;
   table.Items.Clear();
   foreach(var b in list){
    var row=new ListViewItem(b.date.ToString("MM.dd   HH:mm:ss"));
    row.Tag=b;row.SubItems.Add(FightLabel(b.label));row.SubItems.Add(TimeSpan.FromSeconds(b.seconds).ToString(@"mm\:ss"));
    row.ForeColor=b.label.EndsWith("처치")?Color.FromArgb(129,221,184):ForeColor;
    table.Items.Add(row);
   }
   if(notify&&savedFight&&tray.Visible&&list.Count>0){
    if(overlayOn)DisplayToast(corner,horizontal,vertical,seconds,FightLabel(list[0].label)+T(" · 저장 완료"));
    else if(!Visible)tray.ShowBalloonTip(3000,"RePull Sync",T("전투 기록 저장 완료 · /rr logs"),ToolTipIcon.Info);
   }
   count.Text=T("최근 전투    ")+list.Count+" / 30";
   status.Text=(sent!=""?sent:msg)+"    "+DateTime.Now.ToString("HH:mm:ss");
  }catch(Exception ex){
   auto.Checked=false;status.Text=T("동기화 중단 · 폴더 및 쓰기 권한을 확인하세요.");
   if(!Visible)tray.ShowBalloonTip(3000,"RePull Sync",ex.Message,ToolTipIcon.Warning);
   else MessageBox.Show(this,ex.Message,"RePull Sync",MessageBoxButtons.OK,MessageBoxIcon.Warning);
  }finally{busy=false;language.Enabled=auto.Enabled=sync.Enabled=browse.Enabled=true;if(quit)Close();}
 }
 public Sync(){
  Font=new Font("Malgun Gothic",10);Text="RePull Sync 0.3.5";Icon=System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath);ClientSize=new Size(720,570);
  FormBorderStyle=FormBorderStyle.FixedSingle;MaximizeBox=false;StartPosition=FormStartPosition.CenterScreen;
  BackColor=Color.FromArgb(18,17,15);ForeColor=Color.FromArgb(245,240,224);
  var title=Put(new Label(),"RePull",26,19,205,44);title.Font=new Font(Font.FontFamily,21,FontStyle.Bold);title.ForeColor=gold;
  language=Put(new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList},"",244,25,156,32);
  auto=Put(new CheckBox(),T("와우 실행 중에만 로그 감지"),420,24,285,32);
  Put(mode,T("수동 모드"),359,78,333,24).ForeColor=gold; mode.TextAlign=ContentAlignment.TopRight;
  Put(new Label(),T("와우 설치 폴더"),28,78,300,24).ForeColor=muted;
  location=Put(new Label(),"",28,104,534,36);location.AutoEllipsis=true;location.BackColor=card;location.TextAlign=ContentAlignment.MiddleLeft;
  string root=FindRoot(AppDomain.CurrentDomain.BaseDirectory);
  if(root=="")root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86),"World of Warcraft","_forever_");
  location.Text=Valid(root)?root:T("_forever_ 폴더를 선택하세요");
  browse=Btn(T("폴더 선택"),570,104,122);
  browse.Click+=delegate{
   using(var dlg=new FolderBrowserDialog()){
    dlg.Description=T("와우 _forever_ 또는 설치된 RePull 폴더를 선택하세요.");
    if(dlg.ShowDialog()!=DialogResult.OK)return;
    var path=FindRoot(dlg.SelectedPath);
    if(path==""){status.Text=T("Logs와 RePull이 있는 와우 폴더를 선택하세요.");return;}
    auto.Checked=false;location.Text=path;cache.Clear();selected.Clear();table.Items.Clear();count.Text=T("최근 전투");status.Text=T("동기화할 준비가 됐습니다.");
   }
  };
  count=Put(new Label(),T("최근 전투"),28,162,380,25);count.ForeColor=gold;
  Put(new Label(),T("미선택 시 최근 전투 테스트"),445,162,255,25).ForeColor=muted;
  table=Put(new ListView(),"",28,192,664,208);table.MultiSelect=false;table.HideSelection=false;table.View=View.Details;table.BackColor=card;table.BorderStyle=BorderStyle.None;table.FullRowSelect=true;
  table.DoubleClick+=delegate{TestSend();};
  table.Columns.Add(T("전투 시작"),170);table.Columns.Add(T("보스 및 결과"),365);table.Columns.Add(T("시간"),95);
  status=Put(new Label(),T("대기 중  ·  첫 동기화 시 RePull.toc에 SyncData.lua를 등록합니다."),28,415,670,32);
  Btn(T("전투 종료 테스트"),28,458,245).Click+=delegate{Rehearse();};
  Btn(T("오버레이 설정"),352,458,165).Click+=delegate{ConfigureOverlay();};
  sync=Btn(T("지금 동기화"),534,458,158);sync.BackColor=gold;sync.ForeColor=BackColor;
  sync.Click+=delegate{Start(true);};
  auto.CheckedChanged+=delegate{
   StopWatch();nextProbe=DateTime.MinValue;
   if(auto.Checked&&!Valid(location.Text)){auto.Checked=false;status.Text=T("와우 설치 폴더를 먼저 선택하세요.");return;}
   mode.Text=auto.Checked?T("와우 실행 대기 중"):T("수동 모드");
   if(!restoring)TickWatch();
  };
  var timer=new System.Windows.Forms.Timer{Interval=250};timer.Tick+=delegate{TickWatch();};timer.Start();
  tray=new NotifyIcon{Text="RePull Sync",Icon=this.Icon};
  closeTray=Put(new CheckBox(),T("닫을 때 트레이로 숨기기"),28,515,245,32);
  closeTray.Checked=true;
  login=Put(new CheckBox(),T("Windows 시작 시 실행"),281,515,225,32);
  hidden=Put(new CheckBox(),T("트레이로 시작"),535,515,165,32);
  var menu=new ContextMenuStrip();
  menu.Items.Add(T("열기"),null,delegate{RestoreWindow();});
  menu.Items.Add(T("지금 동기화"),null,delegate{Start(true);});
  menu.Items.Add(new ToolStripSeparator());
  menu.Items.Add(T("완전히 종료"),null,delegate{quit=true;Close();});
  tray.ContextMenuStrip=menu;
  SetupLanguage();
  tray.MouseClick+=(o,e)=>{if(e.Button==MouseButtons.Left)RestoreWindow();};
  Resize+=delegate{if(WindowState==FormWindowState.Minimized&&Visible)Hide();};
  FormClosing+=(o,e)=>{
   if(e.CloseReason==CloseReason.UserClosing){
    if(!quit&&closeTray.Checked){e.Cancel=true;Hide();return;}
    if(busy){quit=true;e.Cancel=true;status.Text=T("동기화 후 종료합니다.");return;}
   }
   StopWatch();
  };
  Disposed+=delegate{timer.Dispose();if(toast!=null)toast.Dispose();tray.Dispose();menu.Dispose();};
 }
 void RestoreWindow(){WindowState=FormWindowState.Normal;Show();Activate();}
 CheckBox closeTray,login,hidden;
 bool quit,restoring,firstHidden;
 protected override void SetVisibleCore(bool value){
  if(value&&firstHidden){firstHidden=false;var handle=Handle;value=false;}
  base.SetVisibleCore(value);
 }
 string prefs=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"RePullSync","settings.txt");
 const string runKey=@"Software\Microsoft\Windows\CurrentVersion\Run";
 void StorePrefs(object sender,EventArgs args){
  if(restoring)return;
  try{
   Directory.CreateDirectory(Path.GetDirectoryName(prefs));
   Save(prefs,String.Join("\n",location.Text,auto.Checked.ToString(),closeTray.Checked.ToString(),hidden.Checked.ToString()));
  }catch(Exception ex){status.Text=T("설정 저장 실패 · ")+ex.Message;}
 }
 void PrepareUi(){
  LoadOverlay();
  restoring=true;
  try{
   if(File.Exists(prefs)){
    var p=File.ReadAllLines(prefs,Utf);
    if(p.Length==4){
     closeTray.Checked=p[2]=="True";hidden.Checked=p[3]=="True";
     if(Valid(p[0])){location.Text=p[0];auto.Checked=p[1]=="True";}
     else status.Text=T("저장된 와우 폴더를 다시 선택하세요.");
    }
   }
  }catch(Exception ex){status.Text=T("설정 읽기 실패 · ")+ex.Message;}
  restoring=false;
  string command="\""+Application.ExecutablePath+"\" --startup";
  try{
   using(var key=Microsoft.Win32.Registry.CurrentUser.OpenSubKey(runKey))
    login.Checked=key!=null&&String.Equals(key.GetValue("RePullSync") as string,command,StringComparison.OrdinalIgnoreCase);
  }catch{login.Enabled=false;status.Text=T("Windows 시작 설정을 읽을 수 없습니다.");}
  login.Click+=delegate{
   try{
    using(var key=Microsoft.Win32.Registry.CurrentUser.CreateSubKey(runKey)){
     if(login.Checked)key.SetValue("RePullSync",command);
     else key.DeleteValue("RePullSync",false);
    }
   }catch(Exception ex){login.Checked=!login.Checked;status.Text=T("시작 설정 실패 · ")+ex.Message;}
  };
  location.TextChanged+=StorePrefs;auto.CheckedChanged+=StorePrefs;
  closeTray.CheckedChanged+=StorePrefs;hidden.CheckedChanged+=StorePrefs;
  firstHidden=hidden.Checked;tray.Visible=true;
 }
 [STAThread]static int Main(string[] args){
  LoadLanguage();
  Application.EnableVisualStyles();
  using(var mutex=new Mutex(false,@"Local\RePullSync01")){
   try{if(!mutex.WaitOne(0)){if(args.Length==0)MessageBox.Show(T("이미 실행 중입니다. 트레이를 확인하세요."));return 2;}}catch(AbandonedMutexException){}
   try{
    using(var app=new Sync()){
     if(args.Length==2&&args[0]=="--once"){
      if(Game(args[1])=="multiple")return 5;
      string msg;var list=app.Run(args[1],true,out msg);Console.WriteLine(msg+" "+list.Count);return list.Count==0?3:0;
     }
     if(args.Length!=0&&!(args.Length==1&&args[0]=="--startup"))return 4;
     app.PrepareUi();
     Application.Run(app);return 0;
    }
   }catch(Exception ex){if(args.Length==0)MessageBox.Show(ex.Message);else Console.Error.WriteLine(ex);return 1;}
   finally{mutex.ReleaseMutex();}
  }
 }
}







