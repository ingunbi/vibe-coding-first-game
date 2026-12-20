# 밤바다 등대 · 마지막 뱃길

세 해안을 건너 화톳불을 밝히고 등대 렌즈를 맞춰 배를 항구에 들이세요. 갈매기 아홉 마리를 모두 구하는 일은 선택 도전입니다.

Godot 4.8에서 project.godot을 불러와 F5, Enter 순으로 누릅니다. A와 D 또는 방향키로 이동합니다. Space를 길게 누르면 높이 뛰고, 공중에서 다시 누르면 연료 12로 한 번 더 도약합니다. F로 성냥을 쓰고, 화톳불 앞에서 E를 누릅니다. 등대 앞에서 E로 렌즈를 열고 표시가 목표 안에 들 때마다 E를 누르세요. 구간별로 1회, 2회, 3회 맞춥니다. R로 최근 지점에 돌아가고 Esc로 잠시 멈춥니다.

## 실습 사본에서 확인하기

최상위 저장소의 통합 검사 후 이 폴더에서 실행합니다. $Godot은 콘솔 실행 파일 경로입니다.

~~~powershell
& $Godot --headless --path . --script res://tests/playthrough.gd
$dest = (New-Item -ItemType Directory -Force ..\coast-shots).FullName
& $Godot --path . --resolution 1440x810 --script res://tests/sheet.gd -- $dest
& $Godot --path . --resolution 1440x810 --script res://tests/capture.gd -- $dest
python tools/check_sounds.py
~~~

촬영 두 명령은 실제 창에서 실행합니다. sheet.png는 도안 검수표입니다. capture.gd는 플레이 입력을 재현해 26장을 찍습니다. look.gd는 장면을 직접 지정해 배치를 살피는 별도 도구입니다. Windows의 최고 기록은 %APPDATA%\IcecubeLab\LighthouseWatchBook\record.cfg에 저장됩니다.

소리를 다시 만들 때만 복사본에서 python tools/make_sounds.py를 실행하세요. sounds 폴더에 같은 이름으로 덮어씁니다. [리소스 장부](assets/LICENSES.md)
