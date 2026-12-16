# 2D 리소스 라이선스 장부 (`assets/LICENSES.md`)

출시 전 저작권·라이선스 확인을 위해 프로젝트에 들어가는 모든 이미지·오디오·글꼴의 출처와 조건을 여기 기록한다.

| 파일 경로 | 종류 | 제작 방식 / 출처 | 라이선스 | 비고 |
|---|---|---|---|---|
| `assets/palette.json` | 팔레트 | 직접 정의 (Night Sea 4+1) | 자체 제작 | 명도 4단계 + 등불 강조색 |
| `assets/sprites/keeper_sheet.png` | 스프라이트 시트 (64×24, 4프레임) | `tools/generate_pixel_assets.py` | 자체 제작 | 16×24 × 4 (대기2·걷기2) |
| `assets/sprites/lighthouse_sheet.png` | 스프라이트 시트 (96×96, 2프레임) | `tools/generate_pixel_assets.py` | 자체 제작 | 48×96 × 2 (꺼짐·켜짐) |
| `assets/sprites/props_sheet.png` | 타일·소품 시트 (64×16, 4종) | `tools/generate_pixel_assets.py` | 자체 제작 | 16×16 × 4 (성냥·쪽지·돌계단·난간) |
| `assets/sprites/moon_waves.png` | 배경 요소 (64×32) | `tools/generate_pixel_assets.py` | 자체 제작 | 초승달 + 파도 3프레임 |
| `assets/audio/step.wav` | 효과음 (16-bit Mono WAV) | `tools/generate_audio.py` | 자체 제작 | 발소리 |
| `assets/audio/match.wav` | 효과음 (16-bit Mono WAV) | `tools/generate_audio.py` | 자체 제작 | 성냥 점화음 |
| `assets/audio/note.wav` | 효과음 (16-bit Mono WAV) | `tools/generate_audio.py` | 자체 제작 | 쪽지 읽기음 |
| `assets/audio/beacon_lit.wav` | 효과음 (16-bit Mono WAV) | `tools/generate_audio.py` | 자체 제작 | 등대 점등 화음 |
| 기본 UI 글꼴 | 글꼴 | Godot 4.8 내장 기본 글꼴 | 엔진의 제3자 고지 확인 | 별도 글꼴 파일 없음 |
