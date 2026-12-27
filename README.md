<p align="center"><img src="icon.png" width="88" alt="RePull"></p>

# RePull

[English guide](#english) · [한국어 설치 안내](#처음-시작하기)

WoW Forever에서 레이드 전투를 지도와 타임라인으로 다시 보는 애드온입니다. Windows용 RePull Sync가 PC에 저장된 고급 전투 기록을 읽어 게임에서 불러올 데이터로 변환합니다.

**[설치용 ZIP 받기](https://github.com/jOLy42zUIym6ChCS/RePull/releases/latest)** · [설치 안내](설치안내.txt) · [변경 기록](CHANGELOG.md)

## 오닉시아 전투 재생

![RePull에서 오닉시아 전투의 공대원 이동, 체력과 보스 시전을 함께 보는 모습](docs/Repull.webp)

시연은 0.9.10 화면입니다. 0.9.11에서는 전투 재생에서 대상을 클릭하면 하단에 개인 타임라인이 표시됩니다.

## 처음 시작하기

1. 와우를 종료하고 Releases에서 `RePull-0.9.12-Sync-0.3.4.zip`을 받습니다. GitHub의 자동 생성 소스 압축에는 실행 파일이 없습니다.
2. 압축을 풀고 `RePull` 폴더를 `_forever_\Interface\AddOns`에 복사합니다.
3. 폴더 안의 `RePullSync.exe`를 실행하고 와우 폴더를 확인합니다. Sync 상단에서 자동(Windows 표시 언어), 한국어, English를 선택합니다. **와우 실행 중에만 로그 감지**를 켭니다. 기존 기록은 **지금 동기화**로 가져올 수 있습니다.
4. 와우에서 RePull을 활성화합니다. ArchonLogger를 사용한다면 해당 애드온에서 고급 전투 기록과 레이드 기록을 켭니다.
5. 전투 기록 저장 완료 알림이 뜨면 `/reload`를 입력합니다. 화면이 돌아오면 `/RR`로 열고 **로그 선택**에서 전투를 고릅니다.

설정 → 언어에서 자동, 한국어, English를 선택할 수 있습니다. /RR en, /RR ko, /RR auto 명령어로도 변경할 수 있습니다. 전투 밖에서 변경하면 UI가 다시 로드되며 캐릭터별로 저장됩니다.

## 전투 복기

| 화면 | 사용 방법 |
| --- | --- |
| 로그 선택 | 전투별 잔여 HP, 전투 시간, 첫 사망 시각과 사망 횟수를 비교합니다. |
| 전투 재생 | 마우스 휠로 지도를 확대하고 드래그로 이동합니다. 보스, 추가 적, 공대원을 클릭해 행동을 확인합니다. 주황색 모서리는 보스의 최근 공격 대상을 나타냅니다. |
| 전투 재생 하단 | 사용 스킬, 디버프, 받은 피해를 비교합니다. 첫 사망과 다음 사망으로 사망 직전 상황을 찾습니다. |
| 전투 요약 | 공대원별 DPS, 유효 HPS, 받은 피해 및 사망 기록을 살펴봅니다. |
| DPS 체크 | 시간과 체력 구간을 조절하고 집계할 대상을 선택합니다. |

## 기록과 업데이트

- 최근 완료된 지원 전투를 최대 30건까지 동기화합니다. 원본 로그에 없는 시간대나 위치는 복원할 수 없습니다. 일부 역할과 특성은 추정값입니다.
- 알림 위치와 표시 시간은 트레이의 R 아이콘을 눌러 **오버레이 설정**에서 조절합니다.
- 업데이트 전에 와우와 Sync를 종료하고 기존 폴더를 백업합니다. 기존 `SyncData.lua`는 유지하세요.
- 전투 기록은 로컬에서 처리합니다. 설치 후 생성되는 `SyncData.lua`와 백업, 원본 로그에는 캐릭터 정보가 포함될 수 있으니 공개 이슈에 첨부하지 마세요.

## English

RePull lets you replay raid encounters inside WoW Forever. Follow player movement on the map, select a boss, add or player to see their timeline, and jump to three seconds before a death. Compare attempts in **Logs**, review damage and effective healing in **Summary**, or measure DPS over a time or health range in **DPS check**.

### Install and sync on Windows

1. Close WoW. Download the **RePull ZIP** from [Releases](https://github.com/jOLy42zUIym6ChCS/RePull/releases/latest). The automatic source archives omit the Windows executable.
2. Extract the `RePull` folder into `_forever_\Interface\AddOns`. Check that `RePull.toc` is directly inside `AddOns\RePull`.
3. Run `RePullSync.exe` from that folder and check your WoW path. Use the dropdown at the top to choose **English**, **한국어** or **Auto** (Windows display language). This setting is separate from WoW. Enable **Watch logs only while WoW runs**. Click **Sync now** to import existing logs.
4. Enable RePull in WoW. If you use ArchonLogger, enable advanced combat logging and raid logging there.
5. Wait for Sync to finish saving, type `/reload`, then open `/RR` and choose **Logs** (로그 선택). Scroll to zoom and drag to pan.

### Language

Starting with **RePull 0.9.12**, use **Settings → Language** or type `/RR en` for English, `/RR ko` for Korean or `/RR auto` to follow the client. Changing the language reloads the UI outside combat and saves your choice per character. These commands also work before your first sync. Earlier builds use Korean menus. Spell and NPC names may follow the game client or the original log.

### Updates and privacy

Close WoW and Sync and back up your addon folder before updating. Keep your existing `SyncData.lua`. Sync processes logs locally and retains up to 30 completed supported fights. Raw logs, backups and generated data may contain player names. Keep them out of public issues. Missing position samples limit replay accuracy, and some roles and specializations are estimates.

## 개발 및 빌드

`RePull/`에는 Lua 애드온과 리소스가 있습니다. `RePullSync/`에는 Windows용 C# 소스가 있습니다. Windows에서 .NET Framework 4.x 64비트 컴파일러가 설치된 상태로 `RePullSync\build.cmd`를 실행한 뒤 생성된 `RePullSync.exe`를 애드온 폴더에 복사합니다. 번역 방법은 [언어 파일 안내](RePull/Locales/README.txt)를 참고하세요.
