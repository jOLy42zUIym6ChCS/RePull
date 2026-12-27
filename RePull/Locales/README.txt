RePull 애드온 번역 안내

자동 설정은 게임 언어를 사용하고 번역이 없는 언어는 영어로 표시합니다.
설정에서 언어를 선택하거나 /RR en, /RR ko, /RR auto 명령어를 사용하세요.
게임 자체가 제공하는 직업명과 주문 설명은 게임 설정에 따라 표시됩니다.

한 언어 추가하기

1. Locales 폴더의 koKR.lua를 복사해서 Custom.lua에 붙여 넣습니다.
2. Custom.lua의 local code = "koKR"에서 koKR을 대상 클라이언트 코드로 바꿉니다.
   예를 들어 미국 영어는 enUS, 프랑스어는 frFR, 독일어는 deDE입니다.
3. 왼쪽 식별자는 유지하고 오른쪽 따옴표 안에 있는 문구만 번역합니다.
   번역하지 않은 행은 삭제해도 됩니다. 없거나 비어 있는 항목은 한국어로 표시됩니다.
4. Custom.lua를 UTF-8로 저장하고 게임 안에서 /reload 후 /RR를 입력합니다.
   번역 결과를 전달할 때는 수정한 Custom.lua만 보내면 됩니다.

번역 규칙

• 문자열 안의 %d, %s, %.2f, %.3f 등은 개수와 순서를 유지합니다.
  %d는 정수, %s는 문자열, %.2f는 소수 둘째 자리까지의 숫자입니다.
  자리표시자가 있는 문장에서 퍼센트 기호 자체는 %%로 씁니다.
• 따옴표, 쉼표, 중괄호를 유지하세요. 문자열 안의 큰따옴표는 \"로 적습니다.
• 버튼과 탭은 짧게 번역하세요. 작은 창에서 잘리지 않는지 확인하세요.
• koKR.lua는 기본 사전이므로 그대로 보관합니다.
• 번역 파일은 Lua 코드입니다. 외부에서 받은 파일은 문구 외에 실행 코드가 있는지 검토하세요.

한국어 클라이언트에서 번역 시험하기

Locales/Config.lua에서 R.preferredLocale = "auto"의 auto를 등록한 코드로 바꾼 뒤 /reload 합니다.
시험을 마치면 "auto"로 돌려놓습니다. 한국어로 고정할 때는 "koKR"을 사용합니다.

여러 언어 유지하기

추가 언어마다 koKR.lua를 복사해 새 파일을 만들고 각자 다른 언어 코드를 지정합니다.
RePull.toc에서 Locales\Custom.lua 다음, Locales\Load.lua 앞에 추가 파일 경로를 한 줄씩 적습니다.
새 파일이나 .toc 목록을 추가한 경우 게임을 완전히 종료한 뒤 다시 시작합니다.

적용 범위

이 사전은 애드온의 화면 문구와 전투 기록의 표시용 문구를 관리합니다.
플레이어명, 로그의 고유 스킬명과 NPC명은 기록된 이름을 유지합니다.
분석기 EXE 자체의 메뉴, 원본 로그, 다른 언어 로그의 직업 판별은 이 번역 파일의 범위 밖입니다.
분석기가 Report.lua를 다시 생성해도 번역 파일은 유지됩니다.
애드온 전체를 교체하기 전에는 Custom.lua와 별도로 추가한 파일을 백업하세요.

English translation guide · RePull 0.9.12

The addon and the Windows app use independent language settings.
In WoW, select Settings > Language or use /RR auto, /RR ko or /RR en.
Auto follows WoW and falls back to English for unsupported clients.
In RePull Sync 0.3.4, use the dropdown at the top. Auto follows Windows.
Changes in Sync take effect immediately and are saved for this Windows user.

Adding a WoW translation
1. Back up Custom.lua. Copy koKR.lua into Custom.lua and change local code
   from "koKR" to the target WoW locale, for example "frFR".
2. Translate only the text on the right. Keep the keys, quotes, punctuation
   required by Lua, and the order and type of placeholders such as %s, %d,
   %.2f and %.3f. Use %% for a literal percent sign in a formatted string.
3. Save as UTF-8. Missing or invalid strings fall back to Korean.
4. Select Auto on the target client and run /reload. Check buttons, tooltips,
   combat summaries and the log list at different UI scales.
5. For more languages, add separate files after Custom.lua and before
   Load.lua in RePull.toc, then restart WoW. Keep backups before updating.

Spell and NPC names can come from the game or log. Do not translate stored
combat events or edit SyncData.lua. Windows UI strings are in RePullSync/Language.cs.
