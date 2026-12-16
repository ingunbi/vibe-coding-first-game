# CLAUDE.md — 프로젝트 2 (『밤바다 등대』) 규칙 문서

## 1. 환경과 버전
- 엔진: **Godot 4.8 (GDScript)** — 기준 해상도 `320×180`, 창 `960×540`(3배 정수 확대), `default_texture_filter=0` (Nearest).
- 콘솔 실행 파일: PowerShell 변수 `$Godot`에 실제 절대 경로를 지정한다.
  - 예시 `$Godot = 'C:\tools\godot\Godot_v4.8-stable_win64_console.exe'`
- 리소스 생성 스크립트:
  - `python -m pip install pillow` (처음 1회)
  - `python tools/generate_pixel_assets.py`
  - `python tools/generate_audio.py`
- 전체 자동 검증:
  - `& $Godot --headless --path . --import`
  - `powershell -ExecutionPolicy Bypass -File tests\run_all.ps1 -Godot $Godot`

## 2. 리소스 폴더 규칙
- `assets/palette.json` — 모든 픽셀 그림은 반드시 이 팔레트의 5색만 쓴다.
- `assets/sprites/` — 최종 PNG 스프라이트 시트만 둔다(임시 파일 금지).
- `assets/audio/` — 16-bit PCM WAV 효과음만 둔다.
- `assets/LICENSES.md` — 새 리소스를 추가하면 반드시 이 표에 1줄을 추가한다.
- `tools/` — 리소스를 재생성하는 파이썬 스크립트.
- `scenes/`, `scripts/`, `tests/`, `docs/` — 프로젝트 1과 동일한 역할 분리 유지.
- `*.gd.uid` 및 `*.import` 파일은 Godot 4.8 식별자와 가져오기 설정(압축·반복 등)을 보존하므로 Git에 함께 커밋한다.
