# CLAUDE.md — 프로젝트 1 (블록 퍼즐) 규칙 문서

이 문서는 AI 코딩 도구가 이 프로젝트에서 파일을 읽고 고칠 때 반드시 지켜야 할 규칙이다.

## 1. 환경과 버전
- 엔진: **Godot 4.8 (GDScript)** — Godot 3 문법(`KinematicBody2D`, `PoolStringArray`, `yield`, `connect("sig", self, "fn")`)을 절대 쓰지 않는다.
- 콘솔 실행 파일 경로(Windows): `../../../tools/godot/Godot_v4.8-stable_win64_console.exe`
- 전체 자동 검증 명령:
  ```powershell
  powershell -ExecutionPolicy Bypass -File tests\run_all.ps1
  ```
- 화면 캡처 검증 명령:
  ```powershell
  ..\..\..\tools\godot\Godot_v4.8-stable_win64_console.exe --path . --script res://tests/capture_screenshot.gd
  ```
- Godot 4.8이 생성하는 `*.gd.uid` 파일은 지우지 않고 Git에 함께 커밋한다.

## 2. 폴더 구조 규칙
새 파일을 만들 때는 반드시 아래 자리에 둔다. 루트 폴더에 `.gd`나 `.tscn`을 바로 두지 않는다.
- `docs/` — 기획서, 결정 기록
- `scenes/` — `.tscn` 씬 파일만
- `scripts/` — `.gd` 게임 로직 스크립트만 (순수 로직과 화면 표시를 분리한다)
- `tests/` — `--headless`로 실행하는 자동 테스트 스크립트 (`test_*.gd`)
- `assets/` — 글꼴·이미지 등 정적 리소스(이 프로젝트에서는 코드 드로잉 위주로 최소화)

## 3. 코딩·작업 규칙
1. **순수 로직 분리:** 보드 규칙(`scripts/board.gd`)과 블록 정의(`scripts/pieces.gd`)는 UI 노드에 의존하지 않는 순수 `RefCounted` 클래스로 둔다. 그래야 화면 없이 자동 테스트를 돌릴 수 있다.
2. **한 번에 한 기능:** 요청하지 않은 기능(블록 회전, 아이템, 상점 등)을 임의로 추가하지 않는다(`docs/one_page_design.md` 5절 준수).
3. **완료 기준:** 코드를 고친 뒤에는 반드시 자동 테스트를 실행해 오류 0건, 실패 0건을 확인하고 보고한다.
4. **흑백 대비:** 블록을 그릴 때는 색만 다르게 하지 않고, 명암 단계와 내부 무늬(줄무늬·점·테두리 등)를 함께 써서 흑백 인쇄에서도 구분되게 한다.
