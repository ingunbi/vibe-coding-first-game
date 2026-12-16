# itch.io 공개 전 확인 목록 — 프로젝트 1 (블록 퍼즐)

PowerShell에서 $Godot에 내 PC의 Godot 콘솔 실행 파일 경로를 지정한다. 새로 받은 프로젝트라면 먼저 아래와 같이 클래스를 등록한다.

```powershell
$Godot = "C:\tools\godot\Godot_v4.8-stable_win64_console.exe"
& $Godot --headless --path . --import
```

1. `powershell -ExecutionPolicy Bypass -File tests\run_all.ps1 -Godot $Godot` → `ALL CHECKS PASSED` (37/37)
2. `tests/preview_capture.png` 육안 확인 (점수·최고점수·트레이·재시작 버튼 정렬)
3. Godot 4.8 에디터에서 실제 1판 이상 플레이 (마우스 클릭 + 키보드 `1~3`/방향키/`Space`/`R`)
4. 외부 에셋·유료 폰트·상표명 사용 여부: 없음 (전부 코드 드로잉 + 기본 내장 글꼴)
5. Export(Web / Windows): `builds/` 폴더에 내보내기 (`.gitignore` 제외 대상)
6. itch.io 업로드 시 표지 이미지(630×500)와 조작 안내 3줄(클릭 또는 `1~3`·방향키·`Space`, 재시작 `R`) 기입
