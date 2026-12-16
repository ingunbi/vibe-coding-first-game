# CLAUDE.md — 프로젝트 3 (3D 쿼터뷰 자동사냥 RPG) 규칙 문서

## 1. 환경과 버전
- 엔진: **Godot 4.8 (GDScript)** — 해상도 `1280×720`, 쿼터뷰 3D.
- 3D 모델러: **Blender 5.3** (`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`)
- PowerShell에서 이 폴더로 이동한 뒤 `$Godot`에 PC에 설치한 Godot 콘솔 실행 파일의 전체 경로를 지정한다.

```powershell
$Godot = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
& $Godot --headless --path . --import
powershell -ExecutionPolicy Bypass -File tests\run_all.ps1 -Godot $Godot
& $Godot --path . --script res://tests/capture_screenshot.gd
```

기본값은 10개 검사 통과와 메인 화면 부팅 성공이다. `SCRIPT ERROR`나 `[DATA ERR]`가 보이면 첫 오류부터 확인한다. 화면 캡처 두 장은 `tests/`에 저장된다.

## 2. 폴더·데이터 분리 규칙
- `assets/models/` — 최종 GLB 파일만 둔다. 원본 `.blend`나 임시 파일은 넣지 않는다.
- `assets/audio/` — 16-bit PCM WAV 효과음만 둔다.
- `data/` — 몬스터(`monsters.json`), 강화(`upgrades.json`), 스테이지(`stages.json`) 수치는 코드에 하드코딩하지 않고 JSON으로 분리한다.
- `scripts/rpg_state.gd` — 자동 전투·성장·오프라인 보상·저장은 UI/3D 노드와 분리된 순수 `RefCounted`로 유지해 그래픽 없이 밸런스를 검사할 수 있게 한다.
- `*.gd.uid`와 `*.glb.import` 파일은 Git에 함께 커밋한다.
