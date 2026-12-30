<p align="center"><img src="icon.png" width="88" alt="RePull"></p>

# RePull

[English guide](#english) · [한국어 설치 안내](#처음-시작하기)

WoW Forever에서 레이드 전투를 지도와 타임라인으로 다시 보는 애드온입니다. Windows용 RePull Sync가 PC에 저장된 고급 전투 기록을 읽어 게임에서 불러올 데이터로 변환합니다.

**[설치용 ZIP 받기](https://github.com/jOLy42zUIym6ChCS/RePull/releases/latest)** · [설치 안내](설치안내.txt) · [변경 기록](CHANGELOG.md)

## 오닉시아 전투 재생

![RePull에서 오닉시아 전투의 공대원 이동, 체력과 보스 시전을 함께 보는 모습](docs/Repull.webp)

시연은 0.9.10 화면입니다. 0.9.11에서는 전투 재생에서 대상을 클릭하면 하단에 개인 타임라인이 표시됩니다.

## 처음 시작하기

### 처음 설치할 때

1. 와우를 종료하고 [최신 릴리스](https://github.com/jOLy42zUIym6ChCS/RePull/releases/latest)의 **Assets**에서 `RePull-0.9.13-Sync-0.3.5.zip`을 받습니다. `Source code` 압축 파일에는 Windows 실행 파일이 없습니다.
2. 압축을 풀고 `RePull` 본체와 수신 폴더 100개를 모두 `_forever_\Interface\AddOns\` 바로 아래에 넣습니다. 총 101개 폴더가 나란히 있어야 합니다. `AddOns\RePull\RePull.toc`이 있는지 확인하세요.
3. 아래 **Sync와 전투 기록 설정**으로 이동합니다. 첫 설치에는 복원할 파일이 없습니다.

### 기존 버전을 업데이트할 때

1. 기존 Sync의 Windows 자동 실행을 끄고 Sync와 와우를 종료합니다.
2. 기존 RePull 본체와 수신 폴더를 **AddOns 밖에 백업**한 다음 기존 폴더를 밖으로 옮깁니다. 백업에 `RePull\SyncData.lua`가 있는지 확인하세요.
3. 새 ZIP의 101개 폴더를 위와 같이 설치합니다. 백업한 `SyncData.lua`가 있으면 새 `RePull` 폴더에 덮어씁니다. 이전 실행 파일이나 다른 Lua 파일은 복사하지 마세요.

### Sync와 전투 기록 설정

1. `AddOns\RePull\RePullSync.exe`를 실행하고 와우 경로를 확인합니다. 상단에서 언어를 선택하고 **와우 실행 중에만 로그 감지**를 켭니다. 기존 로그는 **지금 동기화**로 가져올 수 있습니다.
2. 와우 애드온 목록에서 RePull을 활성화합니다. Sync는 저장된 로그를 읽으므로 게임에서도 전투 기록이 켜져 있어야 합니다.
3. **ArchonLogger 사용자**는 ArchonLogger에서 고급 전투 기록과 레이드 기록을 켭니다. RePull은 ArchonLogger가 로드되면 기록을 제어하지 않습니다.
4. **ArchonLogger 없이 사용**할 때는 아래 버전 차이를 확인하세요.
   - **기존 0.9.13 ZIP**에는 자동 기록 수정이 없습니다. 게임 설정에서 고급 전투 기록을 켜고, 기록이 꺼져 있으면 레이드 시작 전에 `/combatlog`를 입력하세요. 이 명령은 입력할 때마다 기록을 켜거나 끕니다.
   - **수정된 코드**를 사용하려면 와우 종료 후 [RePull.lua](https://raw.githubusercontent.com/jOLy42zUIym6ChCS/RePull/main/RePull/RePull.lua)를 저장해 `AddOns\RePull\RePull.lua`만 교체합니다. 레이드에 들어가면 고급 전투 기록을 켜고 필요한 경우 기록을 시작합니다. 나갈 때는 RePull이 시작한 기록만 중지합니다.

### 전투 후 복기

자동 수신은 실험 기능입니다. 와우 클라이언트 한 개만 실행하고 Sync를 켜 두세요. 지원 전투가 끝나면 채팅의 **분석 준비 완료** 알림을 확인한 뒤 `/RR logs`를 입력합니다. 남은 수신 슬롯은 `/rrslots`로 확인합니다. 자동 수신에 실패하거나 슬롯을 다 썼다면 Sync 저장 완료 후 `/reload`하고 다시 엽니다.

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

### First installation on Windows

1. Close WoW. Under **Assets** on the [latest release](https://github.com/jOLy42zUIym6ChCS/RePull/releases/latest), download `RePull-0.9.13-Sync-0.3.5.zip`. The source archives omit the Windows executable.
2. Extract `RePull` and all 100 receiver folders directly into `_forever_\Interface\AddOns\`. Check that the 101 folders sit side by side and that `AddOns\RePull\RePull.toc` exists. Skip the update steps below.

### Updating an existing installation

1. Disable Windows startup in the old Sync app. Close Sync and WoW.
2. Back up the existing RePull and receiver folders outside AddOns before moving them out. Check the backup for `RePull\SyncData.lua`.
3. Install the 101 new folders as above. Restore only your previous `SyncData.lua`, if present, into the new `RePull` folder.

### Sync and combat logging

1. Run `AddOns\RePull\RePullSync.exe`, verify the WoW path, select a language and enable **Watch logs only while WoW runs**. Use **Sync now** to import existing logs.
2. Enable RePull in WoW. Sync reads saved logs, so the game must record combat.
3. **With ArchonLogger**, enable advanced combat logging and raid logging there. RePull leaves recording to ArchonLogger while it is loaded.
4. **Without ArchonLogger**, check which files you installed.
   - **Original 0.9.13 ZIP** users should enable advanced combat logging in WoW and enter `/combatlog` before the raid if recording is off. The command toggles recording.
   - **For the automatic logging fix**, close WoW and replace only `AddOns\RePull\RePull.lua` with [RePull.lua](https://raw.githubusercontent.com/jOLy42zUIym6ChCS/RePull/main/RePull/RePull.lua). RePull enables advanced combat logging on raid entry, starts recording if needed and stops only its own recording on exit.

### After the fight

Experimental automatic reception requires one WoW client and Sync running. After a supported fight, wait for **Ready for review** in chat and use `/RR logs`. Check free slots with `/rrslots`. If reception fails or slots run out, wait for Sync to finish saving and use `/reload`.

### Language

Starting with **RePull 0.9.12**, use **Settings → Language** or type `/RR en` for English, `/RR ko` for Korean or `/RR auto` to follow the client. Changing the language reloads the UI outside combat and saves your choice per character. These commands also work before your first sync. Earlier builds use Korean menus. Spell and NPC names may follow the game client or the original log.

### Updates and privacy

Close WoW and Sync and back up your addon folder before updating. Keep your existing `SyncData.lua`. Sync processes logs locally and retains up to 30 completed supported fights. Raw logs, backups and generated data may contain player names. Keep them out of public issues. Missing position samples limit replay accuracy, and some roles and specializations are estimates.

## 개발 및 빌드

`RePull/`에는 Lua 애드온과 리소스가 있습니다. `RePullSync/`에는 Windows용 C# 소스가 있습니다. Windows에서 .NET Framework 4.x 64비트 컴파일러가 설치된 상태로 `RePullSync\build.cmd`를 실행한 뒤 생성된 `RePullSync.exe`를 애드온 폴더에 복사합니다. 번역 방법은 [언어 파일 안내](RePull/Locales/README.txt)를 참고하세요.
