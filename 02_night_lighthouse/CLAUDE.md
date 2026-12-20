# 작업 범위

Godot 4.8 표준판과 GDScript를 쓴다. 한 번에 한 규칙을 바꾸고 변경할 파일, 기대 결과와 검증 계획을 먼저 제시한다. 사용자 저장 기록은 지우지 않는다.
- voyage.gd에서 점프, 착지, 연료, 구조, 렌즈 규칙을 계산한다. watch.gd에서 입력과 표시를 연결한다.
- 화면의 한 점은 480×270 내부 장면 기준이다. 1440×810 UI 좌표와 구분한다.
- tests/playthrough.gd로 실수 후 복귀와 무실수 경로를 모두 검사한다. tests/capture.gd에서 점프와 등대 점등을 본다.
- tests/run_all.ps1에서 ALL CHECKS PASSED를 확인하고 실행 화면도 직접 살핀다. 새 리소스는 assets/LICENSES.md에 출처를 적는다.
