using System;
using System.IO;
using System.Globalization;
using System.Windows.Forms;
using System.Collections.Generic;

partial class Sync {
 static readonly Dictionary<string,string> English=new Dictionary<string,string>{
  {"전투 기록이 변경됐습니다. 다시 동기화하세요.","The log changed. Sync again."},
  {"Logs 폴더와 Interface\\AddOns\\RePull 설치를 확인하세요.","Check the Logs and Interface\\AddOns\\RePull folders."},
  {"완료된 고급 전투 기록이 없습니다. 기존 데이터 유지","No completed advanced logs found. Existing data kept."},
  {"지원하지 않는 RePull 설치입니다.","Unsupported RePull installation."},
  {"기존 SyncData.lua가 다른 형식입니다. 원본을 보존했습니다.","Unrecognized SyncData.lua format. Original file kept."},
  {"애드온이 변경되었습니다. 다시 시도하세요.","The addon changed. Please retry."},
  {"첫 연결 완료 · 와우를 다시 시작하세요","Connected · Restart WoW"},
  {"동기화 완료 · 게임에서 /reload 후 /rr","Sync complete · Type /reload, then /rr"},
  {"최신 상태 · 변경 없음","Up to date · No changes"},
  {"와우 실행 대기 중","Waiting for WoW"},
  {"와우 실행 중  ·  로그 감시 중","WoW running · Watching logs"},
  {"전투 기록 확인 중…","Checking logs…"},
  {"처치","Kill"},
  {"동기화 완료","Sync complete"},
  {" · 저장 완료"," · Saved"},
  {"전투 기록 저장 완료 · /rr logs","Fight saved · /rr logs"},
  {"최근 전투    ","Recent fights    "},
  {"동기화 중단 · 폴더 및 쓰기 권한을 확인하세요.","Sync stopped. Check the folder and write permissions."},
  {"와우 실행 중에만 로그 감지","Watch logs only while WoW runs"},
  {"수동 모드","Manual mode"},
  {"와우 설치 폴더","WoW folder"},
  {"_forever_ 폴더를 선택하세요","Select the _forever_ folder"},
  {"폴더 선택","Browse"},
  {"와우 _forever_ 또는 설치된 RePull 폴더를 선택하세요.","Select the WoW _forever_ folder or the installed RePull folder."},
  {"Logs와 RePull이 있는 와우 폴더를 선택하세요.","Select the WoW folder containing Logs and RePull."},
  {"최근 전투","Recent fights"},
  {"동기화할 준비가 됐습니다.","Ready to sync."},
  {"미선택 시 최근 전투 테스트","Default test: latest fight"},
  {"전투 시작","Started"},
  {"보스 및 결과","Boss and result"},
  {"시간","Duration"},
  {"대기 중  ·  첫 동기화 시 RePull.toc에 SyncData.lua를 등록합니다.","Ready · First sync registers SyncData.lua in RePull.toc."},
  {"PC에만 저장   ·   원본 로그 유지","Local only · Original logs kept"},
  {"전투 종료 테스트","Test encounter end"},
  {"오버레이 설정","Overlay settings"},
  {"지금 동기화","Sync now"},
  {"와우 설치 폴더를 먼저 선택하세요.","Select the WoW folder first."},
  {"닫을 때 트레이로 숨기기","Close to tray"},
  {"Windows 시작 시 실행","Start with Windows"},
  {"트레이로 시작","Start in tray"},
  {"열기","Open"},
  {"완전히 종료","Exit"},
  {"동기화 후 종료합니다.","Exiting after sync."},
  {"설정 저장 실패 · ","Could not save settings · "},
  {"저장된 와우 폴더를 다시 선택하세요.","Select your saved WoW folder again."},
  {"설정 읽기 실패 · ","Could not read settings · "},
  {"Windows 시작 설정을 읽을 수 없습니다.","Could not read Windows startup settings."},
  {"시작 설정 실패 · ","Startup settings failed · "},
  {"이미 실행 중입니다. 트레이를 확인하세요.","Already running. Check the system tray."},
  {"오버레이 설정을 읽지 못해 기본값을 사용합니다.","Could not read overlay settings. Using defaults."},
  {"/rr logs · 로그 선택","/rr logs · View fights"},
  {" · 오버레이 오류 "," · Overlay error "},
  {"RePull Sync · 오버레이 설정","RePull Sync · Overlay settings"},
  {"전투 기록 저장 완료 시 오버레이 표시","Show an overlay when a fight is saved"},
  {"표시 위치","Position"},
  {"표시 시간 (초)","Duration (seconds)"},
  {"왼쪽 위","Top left"},
  {"오른쪽 위","Top right"},
  {"왼쪽 아래","Bottom left"},
  {"오른쪽 아래","Bottom right"},
  {"왼쪽","Left"},
  {"오른쪽","Right"},
  {"에서 (px)"," margin (px)"},
  {"위","Top"},
  {"아래","Bottom"},
  {"와우가 실행 중인 모니터의 가장자리를 기준으로 합니다.","Margins are measured from the edges of the monitor running WoW."},
  {"미리보기","Preview"},
  {"저장","Save"},
  {"미리보기 · 오닉시아 처치 기록 저장 완료","Preview · Onyxia kill saved"},
  {"실패","Wipe"}
 };
 static readonly string[] Codes={"auto","ko","en"};
 static string choice="auto";
 static bool IsEnglish {get{return choice=="en" || (choice=="auto" && CultureInfo.CurrentUICulture.TwoLetterISOLanguageName!="ko");}}
 static string T(string key){return IsEnglish ? English[key] : key;}
 static string LanguagePath {get{return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"RePullSync","language.txt");}}
 static void LoadLanguage(){
  choice="auto";
  try{
   if(File.Exists(LanguagePath)){
    string value=File.ReadAllText(LanguagePath).Trim();
    if(Array.IndexOf(Codes,value)>=0)choice=value;
   }
  }catch(IOException){}catch(UnauthorizedAccessException){}
 }
 static string FightLabel(string label){
  var title=label.Substring(8).Trim();
  foreach(string key in new[]{"처치","실패"})
   if(title.EndsWith(" "+key,StringComparison.Ordinal))return title.Substring(0,title.Length-key.Length)+T(key);
  return title;
 }
 static string Translate(string text,bool wasEnglish){
  string prefix="",replacement="";
  foreach(var pair in English){
   string from=wasEnglish?pair.Value:pair.Key;
   if(from.Length>prefix.Length && (text==from || (from.EndsWith(" ") && text.StartsWith(from,StringComparison.Ordinal)) || text.StartsWith(from+"    ",StringComparison.Ordinal))){
    prefix=from;replacement=T(pair.Key);
   }
  }
  return replacement+text.Substring(prefix.Length);
 }
 ComboBox language;
 void SetupLanguage(){
  language.AccessibleName="Language / 언어";
  language.Items.AddRange(new[]{"Auto / 자동","한국어","English"});
  language.SelectedIndex=Array.IndexOf(Codes,choice);
  language.SelectedIndexChanged+=delegate{
   int index=language.SelectedIndex;
   if(index<0||Codes[index]==choice)return;
   try{
    Directory.CreateDirectory(Path.GetDirectoryName(LanguagePath));
    Save(LanguagePath,Codes[index]);
   }catch(Exception e){
    language.SelectedIndex=Array.IndexOf(Codes,choice);
    status.Text=T("설정 저장 실패 · ")+e.Message;return;
   }
   ApplyLanguage(Codes[index]);
  };
 }
 void ApplyLanguage(string code){
  bool old=IsEnglish;choice=code;
  if(old==IsEnglish)return;
  foreach(Control c in Controls){
   if(c==language||c==table)continue;
   if(c==location && c.Text!="_forever_ 폴더를 선택하세요" && c.Text!=English["_forever_ 폴더를 선택하세요"])continue;
   c.Text=Translate(c.Text,old);
  }
  foreach(ColumnHeader h in table.Columns)h.Text=Translate(h.Text,old);
  foreach(ListViewItem row in table.Items)row.SubItems[1].Text=FightLabel(((Battle)row.Tag).label);
  foreach(ToolStripItem item in tray.ContextMenuStrip.Items)
   if(!(item is ToolStripSeparator))item.Text=Translate(item.Text,old);
  if(toast!=null){toast.Dispose();toast=null;}
 }
}
