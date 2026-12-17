extends SceneTree

# 메인 씬을 띄워 샘플 배치를 찍고 종료한다.
var _frames := 0
var _main: Node2D = null

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	_main.set_process_unhandled_input(false)

	# 보기 좋은 중간 진행 상태를 재현(시드 고정)
	_main.session = GameSession.new(2026)
	_main.session.board.place_piece(Pieces.get_by_id(6)["cells"], Vector2i(1, 1), 6)
	_main.session.board.place_piece(Pieces.get_by_id(4)["cells"], Vector2i(3, 2), 4)
	_main.session.board.place_piece(Pieces.get_by_id(7)["cells"], Vector2i(5, 4), 7)
	# 가로 6번 줄 7칸 채우고, 8번째 칸에 마우스 미리보기 배치
	for x in range(7):
		_main.session.board.grid[6][x] = 2 if x % 2 == 0 else 8
	_main.session.tray = [Pieces.get_by_id(1), Pieces.get_by_id(9), Pieces.get_by_id(6)]
	_main.session.selected_index = 0
	_main.hover_cell = Vector2i(7, 6)
	_main.session.best_score = 185
	_main.session.board.score = 124
	_main.session.streak = 2
	_main.queue_redraw()

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		_main.set_process_unhandled_input(false)
		_main.hover_cell = Vector2i(7, 6)
		# _ready()가 best_score를 파일에서 읽어 덮어쓴 뒤 샘플 점수를 반영한다.
		_main.session.best_score = 185
		_main.queue_redraw()
	if _frames >= 4:
		var img := root.get_texture().get_image()
		if img == null or img.get_width() == 0:
			printerr("[FAIL] could not capture viewport image")
			quit(1)
			return true
		var out_path := ProjectSettings.globalize_path("res://tests/preview_capture.png")
		var err := img.save_png(out_path)
		if err != OK:
			printerr("[FAIL] save_png error=", err)
			quit(1)
			return true
		print("[PASS] captured ", img.get_width(), "x", img.get_height(), " -> ", out_path)
		quit(0)
		return true
	return false
