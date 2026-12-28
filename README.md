# 바이브 코딩으로 만드는 첫 게임, 스팀에 출시하기까지

김인권 지음 · 아이스큐브랩 | Godot과 Claude Code로 배우는 1인 게임 개발

## 1부 · 하늘 우편배달

[**하늘 우편배달 ZIP 내려받기**](https://raw.githubusercontent.com/ingunbi/vibe-coding-first-game/main/first_try.zip)　·　[소스 코드와 조작법](first_try/)　·　[미니게임과 본편 세 게임 모두 받기](https://github.com/ingunbi/vibe-coding-first-game/archive/refs/heads/main.zip)

1. ZIP을 모두 풀고 `project.godot`이 바로 들어 있는 `first_try` 폴더를 찾습니다. 책처럼 따라 하려면 이 폴더를 `C:\projects` 안에 복사합니다. 이미 작업한 폴더와 섞지 마세요.
2. [Godot 4.8 표준판](https://godotengine.org/download/archive/4.8-stable/)에서 **가져오기**를 누르고 `first_try/project.godot`을 고릅니다. 편집기가 열리면 F5를 누르세요.
3. 가로 화면에서 스페이스바나 마우스 왼쪽 버튼을 짧게 눌러 출발합니다. 첫 관문을 빠져나오면 두 번째 편지는 위에, 세 번째는 아래에 있습니다. 기둥 사이는 처음에 202픽셀, 이후에는 148~174픽셀입니다. 관문과 편지는 각각 1점입니다. 편지를 놓쳐도 계속 날 수 있고 최고 기록은 게임을 닫아도 남습니다. Esc로 멈추고 R로 다시 출발합니다. F11로 전체 화면을 전환합니다.
4. 책의 속도 실험은 게임을 닫고 `main.gd`의 `const SPEED := 210.0`을 `const SPEED := 160.0`으로 바꿔 저장한 뒤 다시 실행합니다. 첫 관문을 비교해 보고 `210.0`으로 되돌린 다음 저장하세요.

저장소 전체를 받았다면 `first_try` 폴더를 바로 사용하세요. 옆에 있는 `first_try.zip`은 미니게임만 따로 받을 때 쓰는 파일입니다.

## 책 41쪽의 실습 기준

책의 기준 커밋은 [c0b8406](https://github.com/ingunbi/vibe-coding-first-game/commit/c0b8406ce009b693aa7f72118a7eab12000c0eb3)입니다. [기준 소스 ZIP](https://github.com/ingunbi/vibe-coding-first-game/archive/c0b8406ce009b693aa7f72118a7eab12000c0eb3.zip)에도 미니게임과 본편 세 게임이 들어 있습니다. 복제 직후 `git diff --stat c0b8406 HEAD`의 결과가 없거나 최상위 README만 다르면 게임 파일은 같습니다.

- **ZIP**으로 받을 때는 상단 **Code → Download ZIP**을 누르고 압축을 모두 풉니다. Git 이력이 없으므로 커밋 확인은 생략합니다.
- 이전 실습본(`6e579be`)을 쓰고 있다면 새로 시작할 필요가 없습니다. [상점 이미지와 게임 빌드](03_auto_rpg_3d/README.md#상점-이미지와-게임-빌드)의 안내대로 `screens`와 `store_assets`에 빈 `.gdignore` 파일을 하나씩 넣으세요. 이번 자료에는 두 파일이 들어 있습니다.
- 이전 41쪽의 `2a6cf32`를 보시는 분은 [당시의 본편 세 게임](https://github.com/ingunbi/vibe-coding-first-game/tree/2a6cf32da222c44a508bb710a312d1debff0ea69)도 받을 수 있습니다. 세 게임의 코드는 그대로입니다.
- 이전 교정본의 95m 등대와 던전 군주가 필요하다면 [교체 전 소스](https://github.com/ingunbi/vibe-coding-first-game/tree/7ab6fe845270195e94062752cfd3f71c1bb5e4cd)를 엽니다. 블록 퍼즐은 같습니다.

## 본편 세 게임 실행하기

Godot 4.8 표준판에서 아래 폴더의 project.godot을 불러와 F5를 누릅니다. 완성본은 AI 계정 없이 실행됩니다. 원본은 보관하고 직접 수정할 때는 별도 폴더에 복사합니다.

| 실습 | 첫 조작 | 확인할 결과 |
|---|---|---|
| [블록 퍼즐](01_block_puzzle/) · 3~7장 | 오른쪽 첫 블록을 선택하고 보드 가운데를 클릭합니다. | R을 누르면 현재 점수만 초기화됩니다. |
| [밤바다 등대 · 마지막 뱃길](02_night_lighthouse/) · 8~12장 | Enter로 출발한 뒤 D와 Space로 첫 물길을 건넙니다. | 세 화톳불과 등대를 차례로 켜면 배가 돌아옵니다. |
| [새벽의 기사](03_auto_rpg_3d/) · 13~20장 | Enter로 전투를 시작하고 Q로 두 적을 공격합니다. 붉은 원이 보일 때 Space를 누릅니다. | 1층 보상에서 Z를 누르면 검 +1, 8골드입니다. 축복을 고르면 2층이 시작됩니다. |

6장 [퍼즐 캡처 스크립트](01_block_puzzle/tests/capture_screenshot.gd)에는 첫 프레임의 입력을 끄고 미리보기를 고정하는 코드가 이미 들어 있습니다. 두 줄을 다시 추가할 필요가 없습니다.

## 세 프로젝트 한 번에 검사하기

`run_all_projects.ps1`은 본편 세 게임만 검사합니다. 미니게임은 위의 순서로 직접 실행합니다. 검사 파일이 있는 폴더에서 PowerShell을 엽니다. 경로는 실제 설치 위치로 바꿉니다.

~~~powershell
$Godot = 'C:\tools\godot\Godot_v4.8-stable_win64_console.exe'
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_all_projects.ps1 -Godot $Godot
~~~

퍼즐의 보드 15건과 세션 22건, 등대의 복귀와 무실수 완주, RPG 모델 7종과 동작 42개 및 13가지 전투 조건을 확인합니다. 일부 조건에서는 패배가 예상된 결과입니다. 마지막 줄은 **ALL 3 PROJECTS PASSED**입니다. 실패하면 첫 오류의 파일명과 줄 번호를 먼저 확인하세요. 게임별 README에서 화면 촬영과 리소스 재생성 방법을 확인할 수 있습니다.

21~23장은 공개 전 연습입니다. 실습 저장소에는 스팀 계정이나 실제 앱 권한이 필요하지 않습니다. 상점에 직접 제출하는 단계는 본인 앱과 권한이 있을 때만 진행합니다.

## 라이선스

예제 코드와 직접 제작한 게임 리소스는 [MIT](LICENSE)로 제공합니다. 포함된 글꼴은 SIL OFL 1.1입니다. [하늘 우편배달의 글꼴 고지](first_try/OFL.txt)를 함께 확인하세요. [등대](02_night_lighthouse/assets/LICENSES.md)와 [기사](03_auto_rpg_3d/assets/LICENSES.md)의 리소스 장부에서 별도 고지 조건을 확인하세요.
