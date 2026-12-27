@echo off
cd /d "%~dp0"
"%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /target:winexe /optimize+ /win32icon:RePull.ico /out:RePullSync.exe Parser.cs Sync.cs Overlay.cs Language.cs Live.cs


