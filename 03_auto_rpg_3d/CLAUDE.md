# 작업 범위

Godot 4.8 표준판과 GDScript를 쓴다. 한 번에 한 규칙을 바꾸고 변경할 파일, 기대 결과와 검증 계획을 먼저 제시한다. 사용자 저장 기록은 지우지 않는다.
- encounter.gd는 전투와 보상 규칙, main.gd는 입력과 저장, ui.gd는 화면 표시를 맡는다. 테스트용 수치 변경은 별도 사본에서 한다.
- tests/check_models.gd로 GLB 7종과 클립 42개를 확인하고 tests/run.gd로 일반 및 시련 모드의 결과를 비교한다.
- tests/playthrough.gd는 실제 창이 필요하다. 출력 폴더에만 시험 기록과 화면을 남긴다.
- tests/run_all.ps1에서 ALL CHECKS PASSED를 확인하고 실행 화면도 직접 살핀다. 새 리소스는 assets/LICENSES.md에 출처를 적는다.
