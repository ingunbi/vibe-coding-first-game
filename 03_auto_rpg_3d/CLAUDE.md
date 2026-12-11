# CLAUDE.md — 프로젝트 3 (3D 쿼터뷰 자동사냥 RPG) 규칙 문서

## 1. 환경과 버전
- 엔진: **Godot 4.8 (GDScript)** — 해상도 `1280×720`, 쿼터뷰 3D.
- 3D 모델러: **Blender 5.3** (`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`)
- 콘솔 실행 파일: `../../../tools/godot/Godot_v4.8-stable_win64_console.exe`
- 전체 자동 검증: `powershell -ExecutionPolicy Bypass -File tests\run_all.ps1`
- 3D 화면 캡처: `..\..\..\tools\godot\Godot_v4.8-stable_win64_console.exe --path . --script res://tests/capture_screenshot.gd`

## 2. 폴더·데이터 분리 규칙
- `assets/models/` — 최종 GLB 파일만 둔다. 원본 `.blend`나 임시 파일은 넣지 않는다.
- `assets/audio/` — 16-bit PCM WAV 효과음만 둔다.
- `data/` — 몬스터(`monsters.json`), 강화(`upgrades.json`), 스테이지(`stages.json`) 수치는 코드에 하드코딩하지 않고 JSON으로 분리한다.
- `scripts/rpg_state.gd` — 자동 전투·성장·오프라인 보상·저장은 UI/3D 노드와 분리된 순수 `RefCounted`로 유지해 밸런스 시뮬레이션을 1초 안에 돌릴 수 있게 한다.
- `*.gd.uid`와 `*.glb.import` 파일은 Git에 함께 커밋한다.
