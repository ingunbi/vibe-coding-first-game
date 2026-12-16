# 바이브 코딩으로 만드는 첫 게임, 스팀에 출시하기까지 — 공식 실습 저장소

아이스큐브랩(김인권 지음) 『바이브 코딩으로 만드는 첫 게임, 스팀에 출시하기까지』의 세 예제 게임 소스코드, 리소스 생성 도구(Python · Blender 5.3), 자동 테스트 스크립트 모음입니다.

## 포함된 프로젝트 (Godot 4.8 기준)

| 폴더 | 프로젝트 | 학습 초점 | 자동 테스트 |
|---|---|---|---|
| [`01_block_puzzle/`](01_block_puzzle/) | **프로젝트 1: 블록 퍼즐** (쉬움) | AI 명령법(요청문·완료 기준), 폴더·파일 관리, `CLAUDE.md`, Git 되돌리기, 자동 테스트 | 37/37 PASS |
| [`02_night_lighthouse/`](02_night_lighthouse/) | **프로젝트 2: 『밤바다 등대』** (중간) | 4+1 팔레트 픽셀 아트 제작, 스프라이트 시트·애니메이션, 16비트 WAV로 8비트풍 효과음 제작, 2D 리소스 관리 | 15/15 PASS |
| [`03_auto_rpg_3d/`](03_auto_rpg_3d/) | **프로젝트 3: 3D 쿼터뷰 자동사냥 RPG** (어려움) | Blender 5.3 파이썬 3D 모델·뼈대·동작 직접 제작, GLB 리소스 검증, JSON 데이터·타격감·10단계 밸런스 | 10/10 PASS |

### 처음 실행한다면

- Godot 4.8 표준판에서 각 게임의 `project.godot`을 열고 F5를 누릅니다. 완성본은 AI 계정 없이 실행됩니다.
- **퍼즐**에서 오른쪽 첫 블록을 고르고 보드 가운데를 클릭합니다. R을 누르면 이번 점수만 0으로 돌아갑니다.
- **등대**에서 D를 눌러 오른쪽으로 이동합니다. 95m에서 E로 등대에 불을 켭니다.
- **RPG**에서 14골드가 모이면 1을 눌러 공격력을 올립니다. 기본 예제의 저장 검사는 데이터 변환까지입니다. 종료 시 파일 저장과 다음 실행 시 불러오기는 책 20.1절에서 직접 연결합니다.
- 책의 중간 커밋 번호는 집필 과정의 기록입니다. 실습은 내려받은 예제와 별개의 작업 폴더에서 진행합니다.

## 리소스·모델 생성 도구

- **2D 픽셀 아트 시트 생성기:** [`02_night_lighthouse/tools/generate_pixel_assets.py`](02_night_lighthouse/tools/generate_pixel_assets.py) (Python 3 + Pillow)
- **2D 8비트풍 효과음 생성기(16비트 WAV):** [`02_night_lighthouse/tools/generate_audio.py`](02_night_lighthouse/tools/generate_audio.py) (Python 표준 라이브러리)
- **3D 캐릭터(검사·해골 4종)·던전 GLB 생성기:** [`03_auto_rpg_3d/tools/make_models.py`](03_auto_rpg_3d/tools/make_models.py) (Blender 5.3 `--background`)
- **3D GLB 뼈대·동작 검증기:** [`03_auto_rpg_3d/tools/check_glb.py`](03_auto_rpg_3d/tools/check_glb.py)
- **3D 전투·성장 WAV 효과음 생성기:** [`03_auto_rpg_3d/tools/generate_sfx.py`](03_auto_rpg_3d/tools/generate_sfx.py)

## 실행 및 자동 테스트 방법

1. [Godot Engine 4.8 (Standard, GDScript)](https://godotengine.org/)를 내려받아 압축을 풉니다.
2. 각 프로젝트 폴더의 `project.godot`을 Godot 에디터에서 열어 `F5`로 실행합니다.
3. 터미널에서 세 프로젝트 전체 자동 테스트(총 62항목)를 한 번에 돌리려면 Godot 콘솔 실행 파일 경로를 넘겨 실행합니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\run_all_projects.ps1 -Godot "C:\path\to\Godot_v4.8-stable_win64_console.exe"
```

출력의 첫 오류와 종료 코드를 함께 확인합니다. 기본 예제는 15 + 22 + 15 + 10건입니다. 선택 과제로 검사를 추가하면 통과 건수도 달라집니다.

## 라이선스

- 본 저장소의 모든 코드, 픽셀 아트, 3D 모델(GLB), 효과음(WAV)은 외부 저작권 침해 에셋 없이 자체 제작되었으며 MIT 라이선스로 공개합니다([`LICENSE`](LICENSE)). 각 프로젝트의 상세 리소스 장부는 `assets/LICENSES.md`를 참고하세요.
- 출판사 안내 사이트: https://book.icecubelab.com
