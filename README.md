# 바이브 코딩으로 만드는 첫 게임, 스팀에 출시하기까지

김인권 지음 · 아이스큐브랩 | Godot과 Claude Code로 배우는 1인 게임 개발

## 책 41쪽의 실습 기준

책의 기준 커밋은 [2a6cf32](https://github.com/ingunbi/vibe-coding-first-game/commit/2a6cf32da222c44a508bb710a312d1debff0ea69)입니다. [기준 소스 ZIP](https://github.com/ingunbi/vibe-coding-first-game/archive/2a6cf32da222c44a508bb710a312d1debff0ea69.zip)으로 같은 버전을 받을 수 있습니다. 복제 직후 `git diff --stat 2a6cf32 HEAD`의 결과가 없거나 최상위 README만 다르면 게임 파일은 같습니다.

- **ZIP**으로 받을 때는 상단 **Code → Download ZIP**을 누르고 압축을 모두 풉니다. Git 이력이 없으므로 커밋 확인은 생략합니다.
- 이전 교정본의 95m 등대와 던전 군주가 필요하다면 [교체 전 소스](https://github.com/ingunbi/vibe-coding-first-game/tree/7ab6fe845270195e94062752cfd3f71c1bb5e4cd)를 엽니다. 블록 퍼즐은 같습니다.

## 첫 실행

Godot 4.8 표준판에서 아래 폴더의 project.godot을 불러와 F5를 누릅니다. 완성본은 AI 계정 없이 실행됩니다. 원본은 보관하고 직접 수정할 때는 별도 폴더에 복사합니다.

| 실습 | 첫 조작 | 확인할 결과 |
|---|---|---|
| [블록 퍼즐](01_block_puzzle/) · 3~7장 | 오른쪽 첫 블록을 선택하고 보드 가운데를 클릭합니다. | R을 누르면 현재 점수만 초기화됩니다. |
| [밤바다 등대 · 마지막 뱃길](02_night_lighthouse/) · 8~12장 | Enter로 출발한 뒤 D와 Space로 첫 물길을 건넙니다. | 세 화톳불과 등대를 차례로 켜면 배가 돌아옵니다. |
| [새벽의 기사](03_auto_rpg_3d/) · 13~20장 | Enter로 전투를 시작하고 Q로 두 적을 공격합니다. 붉은 원이 보일 때 Space를 누릅니다. | 1층 보상에서 Z를 누르면 검 +1, 8골드입니다. 축복을 고르면 2층이 시작됩니다. |

6장 [퍼즐 캡처 스크립트](01_block_puzzle/tests/capture_screenshot.gd)에는 첫 프레임의 입력을 끄고 미리보기를 고정하는 코드가 이미 들어 있습니다. 두 줄을 다시 추가할 필요가 없습니다.

## 세 프로젝트 한 번에 검사하기

세 게임 폴더와 run_all_projects.ps1이 함께 보이는 폴더에서 PowerShell을 엽니다. 경로는 실제 설치 위치로 바꿉니다.

~~~powershell
$Godot = 'C:\tools\godot\Godot_v4.8-stable_win64_console.exe'
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_all_projects.ps1 -Godot $Godot
~~~

퍼즐의 보드 15건과 세션 22건, 등대의 복귀와 무실수 완주, RPG 모델 7종과 동작 42개 및 13가지 전투 조건을 확인합니다. 일부 조건에서는 패배가 예상된 결과입니다. 마지막 줄은 **ALL 3 PROJECTS PASSED**입니다. 실패하면 첫 오류의 파일명과 줄 번호를 먼저 확인하세요. 게임별 README에서 화면 촬영과 리소스 재생성 방법을 확인할 수 있습니다.

21~23장은 공개 전 연습입니다. 실습 저장소에는 스팀 계정이나 실제 앱 권한이 필요하지 않습니다. 상점에 직접 제출하는 단계는 본인 앱과 권한이 있을 때만 진행합니다.

## 라이선스

예제 코드와 직접 제작한 게임 리소스는 [MIT](LICENSE)로 제공합니다. 포함된 글꼴은 SIL OFL 1.1입니다. [등대](02_night_lighthouse/assets/LICENSES.md)와 [기사](03_auto_rpg_3d/assets/LICENSES.md)의 리소스 장부에서 별도 고지 조건을 확인하세요.
