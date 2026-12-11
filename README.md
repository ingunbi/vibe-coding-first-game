# 바이브 코딩으로 만드는 첫 게임, 스팀에 출시하기까지 — 공식 실습 저장소

아이스큐브랩(김인권 지음) 『바이브 코딩으로 만드는 첫 게임, 스팀에 출시하기까지』의 세 예제 게임 소스코드, 리소스 생성 도구(Python · Blender 5.3), 자동 테스트 스크립트 모음입니다.

## 포함된 프로젝트 (Godot 4.8 기준)

| 폴더 | 프로젝트 | 학습 초점 | 자동 테스트 |
|---|---|---|---|
| [`01_block_puzzle/`](01_block_puzzle/) | **프로젝트 1: 블록 퍼즐** (쉬움) | AI 명령법(요청문·완료 기준), 폴더·파일 관리, `CLAUDE.md`, Git 되돌리기, 자동 테스트 | 37/37 PASS |
| [`02_night_lighthouse/`](02_night_lighthouse/) | **프로젝트 2: 『밤바다 등대』** (중간) | 4+1 팔레트 픽셀 아트 제작, 스프라이트 시트·애니메이션, 8비트 WAV 합성, 2D 리소스 관리 | 15/15 PASS |
| [`03_auto_rpg_3d/`](03_auto_rpg_3d/) | **프로젝트 3: 3D 쿼터뷰 자동사냥 RPG** (어려움) | Blender 5.3 파이썬 3D 모델·뼈대·동작 직접 제작, GLB 리소스 검증, JSON 데이터·타격감·10단계 밸런스 | 10/10 PASS |

## 리소스·모델 생성 도구

- **2D 픽셀 아트 시트 생성기:** [`02_night_lighthouse/tools/generate_pixel_assets.py`](02_night_lighthouse/tools/generate_pixel_assets.py) (Python 3 + Pillow)
- **2D 8비트 WAV 효과음 생성기:** [`02_night_lighthouse/tools/generate_audio.py`](02_night_lighthouse/tools/generate_audio.py) (Python 표준 라이브러리)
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

## 라이선스

- 본 저장소의 모든 코드, 픽셀 아트, 3D 모델(GLB), 효과음(WAV)은 외부 저작권 침해 에셋 없이 자체 제작되었으며 MIT 라이선스로 공개합니다([`LICENSE`](LICENSE)). 각 프로젝트의 상세 리소스 장부는 `assets/LICENSES.md`를 참고하세요.
- 출판사 안내 사이트: https://book.icecubelab.com
