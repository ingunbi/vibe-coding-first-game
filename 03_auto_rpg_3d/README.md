# 새벽의 기사

10층의 해골왕을 쓰러뜨리는 1인용 3D 자동 전투 RPG입니다. 13~20장에서 모델부터 전투, 성장, 저장까지 만들고 21~24장에서 배포와 패치를 연습합니다.

[4층 전투](docs/run_floor4.png) · [10층 보스](docs/run_floor10.png)

1. Godot 4.8에서 project.godot을 불러와 F5를 누릅니다. Enter로 시작하고 Q로 모든 적을 공격하세요.
2. 붉은 원이 나타나면 Space로 반격합니다. E는 물약입니다. 적을 클릭해 우선 공격하거나 방향키로 피하고 키를 놓으면 자동 접근합니다.
3. 1층을 깨면 40골드입니다. Z로 검을 강화하면 8골드가 남고 공격력은 21에서 27로 오릅니다. X는 갑옷입니다. 장비를 산 다음 축복을 하나 고르면 다음 층으로 이동합니다.
4. 저장은 층 진입과 보상 때 이루어집니다. 진행 중 닫으면 그 층의 입구에서 이어집니다. Windows 위치는 %APPDATA%\IcecubeLab\DawnKnightBook\dawn.cfg입니다. 23장의 패치 전 다른 곳에 복사하세요.

## 실습을 반복하는 방법

먼저 저장소 최상위의 통합 검사를 마친 뒤 아래 명령을 이 게임 폴더에서 실행합니다. $Godot에는 콘솔 실행 파일 경로를 넣습니다. 기본 플레이에는 Python이나 Blender가 필요하지 않습니다.

~~~powershell
& $Godot --headless --path . --script res://tests/check_models.gd
& $Godot --headless --path . --script res://tests/run.gd
$dest = (New-Item -ItemType Directory -Force ..\knight-shots).FullName
& $Godot --path . --resolution 1920x1080 --script res://tests/playthrough.gd -- $dest
~~~

마지막 명령은 창을 열고 자동으로 플레이합니다. 시험 도중 키나 마우스를 조작하거나 창을 전환하지 마세요. 새 출력 폴더를 사용하세요. 1층의 구매 전후(run_blessing.png, run_bought.png), 4층과 5층의 저장 사본(floor4-copy.cfg, floor5-copy.cfg), 해골왕과 엔딩을 확인합니다. 실제 기록과 분리된 검사이며, 마지막 줄은 integration errors 0입니다. 촬영은 재현을 위한 고정 입력으로 진행하므로 화면의 동작 타이밍은 달라질 수 있습니다.

## 리소스 다시 만들기

Blender 5.3에 포함된 Python으로 캐릭터를 만듭니다. 효과음과 배경음악 합성에는 일반 Python과 NumPy가 필요합니다. 아래 출력물은 원본과 분리됩니다.

~~~powershell
$Blender = 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe'
& $Blender --background --factory-startup --python tools/knights.py -- ../proof/models
& $Blender --background --factory-startup --python tools/check_glb.py -- ../proof/models ../proof/poses
python -m pip install numpy
python tools/generate_music.py ../proof/sounds
~~~

Windows Desktop 프리셋은 EXE와 PCK를 따로 만듭니다. 빌드에 두 파일과 고지 문서를 함께 넣으세요. [리소스 장부](assets/LICENSES.md)

## 상점 이미지와 게임 빌드

실제 플레이 화면은 `screens/`에, `capsule.py`로 자른 캡슐 시안은 `store_assets/`에 둡니다. 두 폴더에 들어 있는 빈 `.gdignore` 파일은 그대로 두세요. Godot이 이 폴더를 건너뛰어 상점 이미지가 게임에 포함되지 않습니다. `.gitignore`는 Git에 기록할 파일만 정합니다.

이전 ZIP으로 시작했다면 게임을 닫고 `03_auto_rpg_3d`에서 다음 명령을 실행하세요. 기존 사진은 그대로 두고 없는 폴더와 파일만 만듭니다.

~~~powershell
foreach ($dir in 'screens', 'store_assets') {
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir | Out-Null
    }
    $marker = Join-Path $dir '.gdignore'
    if (-not (Test-Path -LiteralPath $marker)) {
        New-Item -ItemType File -Path $marker | Out-Null
    }
}
~~~

게임을 다시 내보낼 때 출력 기록에 `res://screens/`와 `res://store_assets/`가 없는지 확인하세요. 이미 만든 PCK에는 변경이 반영되지 않으므로 EXE와 PCK를 새로 내보냅니다.
