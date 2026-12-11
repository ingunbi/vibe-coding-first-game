# 3D 리소스 라이선스 장부 (`assets/LICENSES.md`)

모든 3D 모델과 효과음은 외부 에셋을 사용하지 않고 자체 스크립트로 직접 생성했다.

| 파일 경로 | 종류 | 제작 방식 / 출처 | 라이선스 | 비고 |
|---|---|---|---|---|
| `assets/models/hero.glb` | 3D 캐릭터 (검사, 뼈 13·동작 6) | `tools/make_models.py` (Blender 5.3) | 자체 제작 | 후보 C 얼굴이 보이는 검사 |
| `assets/models/skeleton_minion.glb` | 3D 몬스터 (해골 병사) | `tools/make_models.py` (Blender 5.3) | 자체 제작 | 뼈 13·동작 6 |
| `assets/models/skeleton_warrior.glb` | 3D 몬스터 (해골 전사) | `tools/make_models.py` (Blender 5.3) | 자체 제작 | 뼈 13·동작 6 |
| `assets/models/skeleton_rogue.glb` | 3D 몬스터 (해골 도적) | `tools/make_models.py` (Blender 5.3) | 자체 제작 | 뼈 13·동작 6 |
| `assets/models/skeleton_mage.glb` | 3D 몬스터 (해골 마법사) | `tools/make_models.py` (Blender 5.3) | 자체 제작 | 뼈 13·동작 6 |
| `assets/models/dungeon_props.glb` | 3D 던전 방·소품 10종 | `tools/make_models.py` (Blender 5.3) | 자체 제작 | 바닥·벽·기둥·횃불·상자 등 |
| `assets/audio/*.wav` (5종) | 전투·성장 효과음 (16-bit WAV) | `tools/generate_sfx.py` | 자체 제작 | slash, hit, coin, levelup, stage_clear |
| 기본 UI 글꼴 | 글꼴 | Godot 4.8 내장 기본 글꼴 | MIT (Godot) | 외부 유료 폰트 미사용 |
