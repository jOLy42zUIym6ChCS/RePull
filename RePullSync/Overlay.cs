using System;
using System.IO;
using System.Drawing;
using System.Windows.Forms;
using System.Diagnostics;
partial class Sync {
 bool overlayOn=true;
 int corner=1, horizontal=24, vertical=60, seconds=5;
 Toast toast;
 string OverlayPath {get{return Path.Combine(Path.GetDirectoryName(prefs),"overlay.txt");}}
 void LoadOverlay(){
  try{
   if(!File.Exists(OverlayPath))return;
   string[] p=File.ReadAllLines(OverlayPath);
   if(p.Length!=5)return;
   int c=int.Parse(p[1]),x=int.Parse(p[2]),y=int.Parse(p[3]),t=int.Parse(p[4]);
   if(c<0||c>3||x<0||x>9999||y<0||y>9999||t<1||t>60)return;
   overlayOn=p[0]=="True";corner=c;horizontal=x;vertical=y;seconds=t;
  }catch{status.Text=T("오버레이 설정을 읽지 못해 기본값을 사용합니다.");}
 }
 Rectangle DisplayBounds(){
  foreach(var p in Process.GetProcessesByName("Wow")){
   using(p){
    try{if(p.MainWindowHandle!=IntPtr.Zero&&String.Equals(p.MainModule.FileName,Path.Combine(location.Text,"Wow.exe"),StringComparison.OrdinalIgnoreCase))
      return Screen.FromHandle(p.MainWindowHandle).Bounds;}catch(InvalidOperationException){}catch(System.ComponentModel.Win32Exception){}
   }
  }
  return Screen.FromControl(this).Bounds;
 }
 static Point Position(Rectangle r,Size size,int c,int x,int y){
  int w=Math.Max(0,r.Width-size.Width),h=Math.Max(0,r.Height-size.Height);
  x=Math.Min(x,w);y=Math.Min(y,h);
  return new Point(r.Left+(c%2==0?x:w-x),r.Top+(c<2?y:h-y));
 }
 class Toast:Form{
  readonly Timer timeout=new Timer();
  readonly Label line,detail;
  protected override bool ShowWithoutActivation{get{return true;}}
  protected override CreateParams CreateParams{get{var cp=base.CreateParams;cp.ExStyle|=editable?0x08080080:0x080800A0;return cp;}}
  readonly bool editable;
  public Toast(Icon logo,bool edit=false){
   editable=edit;
   FormBorderStyle=FormBorderStyle.None;StartPosition=FormStartPosition.Manual;
   ShowInTaskbar=false;TopMost=true;AutoScaleMode=AutoScaleMode.None;
   ClientSize=new Size(364,82);BackColor=Color.FromArgb(22,21,19);Opacity=.96;
   Controls.Add(new Panel{Width=4,Dock=DockStyle.Left,BackColor=Color.FromArgb(63,226,199)});
   Icon=logo;
   line=new Label{Bounds=new Rectangle(68,13,285,28),Font=new Font("Malgun Gothic",11,FontStyle.Bold),ForeColor=Color.FromArgb(250,214,139),AutoEllipsis=true,UseMnemonic=false};
   Controls.Add(line);
   Controls.Add(detail=new Label{Bounds=new Rectangle(68,44,285,27),Text=T("/rr logs · 로그 선택"),Font=new Font("Malgun Gothic",10),ForeColor=Color.WhiteSmoke});
   timeout.Tick+=delegate{Dismiss();};
  }
  public void EnableDrag(Rectangle screen,Action<Point> drop){
   Point grab=Point.Empty;
   bool dragging=false;
   Action<Control> bind=delegate(Control c){
    c.Cursor=Cursors.SizeAll;
    c.MouseDown+=delegate(object sender,MouseEventArgs e){
     if(e.Button==MouseButtons.Right){Dismiss();return;}
     if(e.Button!=MouseButtons.Left)return;
     grab=PointToClient(Control.MousePosition);dragging=true;c.Capture=true;
    };
    c.MouseMove+=delegate{
     if(!dragging||!c.Capture)return;
     var pt=Control.MousePosition;
     Location=Position(screen,Size,0,Math.Max(0,pt.X-screen.Left-grab.X),Math.Max(0,pt.Y-screen.Top-grab.Y));
    };
    c.MouseUp+=delegate(object sender,MouseEventArgs e){
     if(!dragging||e.Button!=MouseButtons.Left)return;
     dragging=false;c.Capture=false;drop(Location);
    };
    c.MouseCaptureChanged+=delegate{if(!c.Capture)dragging=false;};
   };
   bind(this);foreach(Control c in Controls)bind(c);
  }
  protected override void OnPaint(PaintEventArgs e){base.OnPaint(e);e.Graphics.DrawIcon(Icon,new Rectangle(15,21,40,40));}
  public void Dismiss(){timeout.Stop();Hide();}
  public void Present(Point pos,int t,string text,string hint=null){
   timeout.Stop();line.Text=text;detail.Text=hint??T("/rr logs · 로그 선택");Location=pos;
   if(!Visible)Show();
   if(!editable){timeout.Interval=t*1000;timeout.Start();}
  }
  protected override void Dispose(bool disposing){if(disposing)timeout.Dispose();base.Dispose(disposing);}
 }
 void DisplayToast(int c,int x,int y,int t,string text,string hint=null){
  try{
   if(toast==null)toast=new Toast(Icon);
   toast.Present(Position(DisplayBounds(),toast.Size,c,x,y),t,text,hint);
  }catch(Exception ex){tray.ShowBalloonTip(3000,"RePull Sync",text+T(" · 오버레이 오류 ")+ex.Message,ToolTipIcon.Warning);}
 }
 void ConfigureOverlay(){
  using(var f=new Form{Text=T("RePull Sync · 오버레이 설정"),Icon=Icon,Font=Font,BackColor=BackColor,ForeColor=ForeColor,StartPosition=FormStartPosition.CenterParent,FormBorderStyle=FormBorderStyle.FixedDialog,MaximizeBox=false,MinimizeBox=false,ShowInTaskbar=false,ClientSize=new Size(440,352)}){
   var on=new CheckBox{Text=T("전투 기록 저장 완료 시 오버레이 표시"),Checked=overlayOn,Bounds=new Rectangle(24,14,390,34),ForeColor=gold};
   f.Controls.Add(on);
   var labels=new Label[4];
   for(int i=0;i<4;i++){
    labels[i]=new Label{Bounds=new Rectangle(24,60+i*46,186,30),TextAlign=ContentAlignment.MiddleLeft};
    f.Controls.Add(labels[i]);
   }
   labels[0].Text=T("표시 위치");labels[3].Text=T("표시 시간 (초)");
   var pos=new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList,Bounds=new Rectangle(216,62,198,30)};
   pos.Items.AddRange(new[]{T("왼쪽 위"),T("오른쪽 위"),T("왼쪽 아래"),T("오른쪽 아래")});
   pos.SelectedIndexChanged+=delegate{
    labels[1].Text=(pos.SelectedIndex%2==0?T("왼쪽"):T("오른쪽"))+T("에서 (px)");
    labels[2].Text=(pos.SelectedIndex<2?T("위"):T("아래"))+T("에서 (px)");
   };
   pos.SelectedIndex=corner;f.Controls.Add(pos);
   var n=new NumericUpDown[3];
   for(int i=0;i<3;i++){
    n[i]=new NumericUpDown{Bounds=new Rectangle(216,108+i*46,198,30),Minimum=i==2?1:0,Maximum=i==2?60:9999,Value=i==0?horizontal:i==1?vertical:seconds};
    f.Controls.Add(n[i]);
   }
   f.Controls.Add(new Label{Text=IsEnglish?"Drag preview to position, then Save.":"미리보기를 끌어 위치를 정한 뒤 저장하세요.",Bounds=new Rectangle(24,248,410,34),ForeColor=muted});
   var preview=new Button{Text=T("미리보기"),Bounds=new Rectangle(24,294,125,38),FlatStyle=FlatStyle.Flat,BackColor=card};
   var apply=new Button{Text=T("저장"),Bounds=new Rectangle(292,294,122,38),FlatStyle=FlatStyle.Flat,BackColor=gold,ForeColor=BackColor};
   f.Controls.Add(preview);f.Controls.Add(apply);
   var sample=new Toast(Icon,true);
   var bounds=DisplayBounds();
   sample.EnableDrag(bounds,delegate(Point pt){
    int c=pos.SelectedIndex;
    n[0].Value=Math.Max(0,Math.Min(9999,c%2==0?pt.X-bounds.Left:bounds.Right-pt.X-sample.Width));
    n[1].Value=Math.Max(0,Math.Min(9999,c<2?pt.Y-bounds.Top:bounds.Bottom-pt.Y-sample.Height));
   });
   preview.Click+=delegate{
    sample.Owner=f;
    sample.Present(Position(bounds,sample.Size,pos.SelectedIndex,(int)n[0].Value,(int)n[1].Value),0,IsEnglish?"Drag to move · Right-click to hide":"드래그로 이동 · 우클릭으로 숨기기");
   };
   apply.Click+=delegate{
    try{
     Directory.CreateDirectory(Path.GetDirectoryName(prefs));
     Save(OverlayPath,String.Join("\n",on.Checked,pos.SelectedIndex,n[0].Value,n[1].Value,n[2].Value));
     LoadOverlay();if(toast!=null)toast.Dismiss();f.Close();
    }catch(Exception ex){MessageBox.Show(f,ex.Message);}
   };
   try{f.ShowDialog(this);}finally{sample.Dispose();}
  }
 }
}

