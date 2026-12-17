# 바이브 코딩으로 만드는 첫 게임, 스팀에 출시하기까지 — 공식 실습 저장소

아이스큐브랩(김인권 지음) 『바이브 코딩으로 만드는 첫 게임, 스팀에 출시하기까지』의 세 예제 게임 소스코드, 리소스 생성 도구(Python · Blender 5.3), 자동 테스트 스크립트 모음입니다.

## 포함된 프로젝트 (Godot 4.8 기준)

| 폴더 | 프로젝트 | 학습 초점 | 자동 테스트 |
|---|---|---|---|
| [`01_block_puzzle/`](01_block_puzzle/) | **프로젝트 1: 블록 퍼즐** (쉬움) | AI 명령법(요청문·완료 기준), 폴더·파일 관리, `CLAUDE.md`, Git 되돌리기, 자동 테스트 | 37/37 PASS |
| [`02_night_lighthouse/`](02_night_lighthouse/) | **프로젝트 2: 『밤바다 등대』** (중간) | 4+1 팔레트 픽셀 아트 제작, 스프라이트 시트·애니메이션, 16비트 WAV로 8비트풍 효과음 제작, 2D 리소스 관리 | 15/15 PASS |
| [`03_auto_rpg_3d/`](03_auto_rpg_3d/) | **프로젝트 3: 3D 쿼터뷰 자동사냥 RPG** (어려움) | Blender 5.3 파이썬 3D 모델·뼈대·동작 직접 제작, GLB 리소스 검증, JSON 데이터·타격감·10단계 밸런스 | 10/10 PASS |

## 책 41쪽의 실습 기준

세 게임의 실습 기준은 [`7dd49f3`](https://github.com/ingunbi/vibe-coding-first-game/commit/7dd49f30c187252170d3d4e7fb71cdbc72afdd5b)입니다. 각 장에 나오는 집필용 커밋 번호는 예시이므로 내 작업 기록과 달라도 됩니다.

- **ZIP으로 받는다면** 이 페이지 위쪽의 **Code → Download ZIP**을 선택하세요. ZIP에는 Git 이력이 없어 41쪽의 커밋 확인 명령은 건너뜁니다.
- **Git으로 복제했다면** 저장소 폴더에서 `git rev-parse --short HEAD`로 현재 커밋을 확인하세요. README만 바뀌어도 번호가 달라집니다. 복제 직후 `git diff --stat 7dd49f3 HEAD`를 실행했을 때 출력이 없거나 `README.md`만 보이면 실습 파일은 책과 같습니다.

6장 [블록 퍼즐 캡처 스크립트](01_block_puzzle/tests/capture_screenshot.gd)에는 첫 프레임에 마우스 입력을 끄고 미리보기 위치를 고정하는 코드가 이미 들어 있습니다. 두 줄을 다시 추가하지 말고 그대로 실행하세요.

## 처음 실행한다면

1. ZIP은 압축을 풀고, Git으로 복제했다면 저장소 폴더를 엽니다. `run_all_projects.ps1`과 세 게임 폴더가 함께 보이는 곳이 기준 폴더입니다.
2. Godot 4.8 표준판에서 원하는 게임 폴더의 `project.godot`을 열고 `F5`를 누릅니다. 완성본은 AI 계정 없이 실행할 수 있습니다.
3. 책을 따라 직접 만드는 프로젝트는 기준 폴더 밖에 둡니다. 완성본에서 파일을 가져올 때는 각 게임 폴더 안의 상대 경로를 유지합니다.

- **블록 퍼즐**에서 오른쪽 첫 블록을 고르고 보드 가운데를 클릭합니다. `R`을 누르면 현재 점수는 0으로 돌아가고 최고점은 남습니다.
- **밤바다 등대**에서 `D`로 이동하고 95m 부근에서 `E`로 불을 켭니다. 12장 그림처럼 50m에서 성냥 3개를 보려면 `R`로 다시 시작한 뒤 `F`를 누르지 않고 걸어갑니다.
- **3D 자동사냥 RPG**에서 첫 적 둘을 잡아 16골드가 되면 `1`을 누릅니다. 14골드를 써서 2골드가 남고 공격력은 14에서 18로 오릅니다. 저장 데이터를 변환하는 함수는 들어 있습니다. 종료할 때 파일에 저장하고 다시 열 때 불러오는 코드는 책 20.1절에서 직접 연결합니다.

## 실습을 이어 갈 때

- **11장 · 등불 비교** 24m에서 성냥 3개를 확인하고 `F`나 `R`을 누르지 않은 채 연료가 한 칸이 될 때까지 기다립니다. 그림 11-5와 비교한 다음 `R`로 다시 시작해 10.5절 3번을 진행합니다.
- **20장 · 저장 복원** 완주 전에는 저장한 층의 입구에서 다시 싸웁니다. 10층을 깬 뒤 저장했다면 다음 실행에서 적 없이 완료 화면이 뜹니다. 이전 실습본으로 작업했다면 [rpg_state.gd](03_auto_rpg_3d/scripts/rpg_state.gd)의 `start_stage()`에서 `enemies.clear()` 다음의 `if cleared_all:`과 그 아래 `return`을 확인하세요. 파일 저장은 20.1절에서 직접 연결합니다.
- **21장과 23장 · 패치용 사본** `R`, `L`을 차례로 누르고 적 둘을 잡은 뒤 `1`로 한 번만 강화합니다. 4층에 들어가자마자 창을 닫고 다시 열기 전에 `auto_rpg_save.json`을 다른 폴더에 복사하세요. 23장에서 현재 저장 파일을 백업한 뒤 이 사본으로 패치를 시험합니다.

## 리소스·모델 생성 도구

- **2D 픽셀 아트 시트 생성기:** [`02_night_lighthouse/tools/generate_pixel_assets.py`](02_night_lighthouse/tools/generate_pixel_assets.py) (Python 3 + Pillow)
- **2D 8비트풍 효과음 생성기(16비트 WAV):** [`02_night_lighthouse/tools/generate_audio.py`](02_night_lighthouse/tools/generate_audio.py) (Python 표준 라이브러리)
- **3D 캐릭터(검사·해골 4종)·던전 GLB 생성기:** [`03_auto_rpg_3d/tools/make_models.py`](03_auto_rpg_3d/tools/make_models.py) (Blender 5.3 `--background`)
- **3D GLB 뼈대·동작 검증기:** [`03_auto_rpg_3d/tools/check_glb.py`](03_auto_rpg_3d/tools/check_glb.py)
- **3D 전투·성장 WAV 효과음 생성기:** [`03_auto_rpg_3d/tools/generate_sfx.py`](03_auto_rpg_3d/tools/generate_sfx.py)

## 실행 및 자동 테스트 방법

1. [Godot Engine 4.8 (Standard, GDScript)](https://godotengine.org/)를 내려받아 압축을 풉니다.
2. 각 프로젝트 폴더의 `project.godot`을 Godot 에디터에서 열어 `F5`로 실행합니다.
3. 기준 폴더에서 PowerShell을 엽니다. 아래 경로를 내 PC의 Godot 콘솔 실행 파일 경로로 바꾸고 세 프로젝트의 검사를 한 번에 실행합니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\run_all_projects.ps1 -Godot "C:\path\to\Godot_v4.8-stable_win64_console.exe"
```

기본 예제의 마지막 줄은 `ALL 3 PROJECTS PASSED (62/62)`입니다. 오류가 나면 첫 오류와 종료 코드를 함께 확인합니다. 선택 과제로 검사를 추가하면 통과 건수도 달라집니다.

## 라이선스

- 본 저장소의 모든 코드, 픽셀 아트, 3D 모델(GLB), 효과음(WAV)은 외부 저작권 침해 에셋 없이 자체 제작되었으며 MIT 라이선스로 공개합니다([`LICENSE`](LICENSE)). 각 프로젝트의 상세 리소스 장부는 `assets/LICENSES.md`를 참고하세요.
- 출판사 안내 사이트: https://book.icecubelab.com
