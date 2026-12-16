extends Node2D

const BOARD_ORIGIN := Vector2(64, 96)
const CELL_SIZE := 68
const TRAY_ORIGIN := Vector2(660, 230)
const TRAY_STEP_Y := 140
const TRAY_CELL := 26
const SAVE_PATH := "user://high_score.save"

var session := GameSession.new()
var hover_cell: Vector2i = Vector2i(3, 3)
var popups: Array = [] # [{text, pos, timer}]
var flash_rows: Array[int] = []
var flash_cols: Array[int] = []
var flash_timer: float = 0.0

func _ready() -> void:
	session.best_score = _load_best_score()
	queue_redraw()

func _process(delta: float) -> void:
	var dirty := false
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
		dirty = true
	for i in range(popups.size() - 1, -1, -1):
		popups[i]["timer"] -= delta
		popups[i]["pos"].y -= 28.0 * delta
		dirty = true
		if popups[i]["timer"] <= 0.0:
			popups.remove_at(i)
	if dirty:
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var cell := _screen_to_board(event.position)
		if cell != hover_cell:
			hover_cell = cell
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_click(event.position)
	elif event is InputEventKey and event.pressed:
		_handle_key(event.keycode)

func _handle_key(keycode: Key) -> void:
	if keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN] and not session.board.is_inside(hover_cell):
		hover_cell = Vector2i.ZERO
		queue_redraw()
		return
	match keycode:
		KEY_R:
			_restart_game()
		KEY_1:
			session.select_slot(0)
			queue_redraw()
		KEY_2:
			session.select_slot(1)
			queue_redraw()
		KEY_3:
			session.select_slot(2)
			queue_redraw()
		KEY_LEFT:
			hover_cell.x = maxi(0, hover_cell.x - 1)
			queue_redraw()
		KEY_RIGHT:
			hover_cell.x = mini(Board.SIZE - 1, hover_cell.x + 1)
			queue_redraw()
		KEY_UP:
			hover_cell.y = maxi(0, hover_cell.y - 1)
			queue_redraw()
		KEY_DOWN:
			hover_cell.y = mini(Board.SIZE - 1, hover_cell.y + 1)
			queue_redraw()
		KEY_SPACE, KEY_ENTER:
			_attempt_place(hover_cell)

func _handle_click(pos: Vector2) -> void:
	var restart_rect := Rect2(Vector2(644, 620), Vector2(230, 52))
	if restart_rect.has_point(pos):
		_restart_game()
		return

	if session.game_over:
		return

	for i in range(3):
		var slot_rect := Rect2(Vector2(TRAY_ORIGIN.x - 16, TRAY_ORIGIN.y + i * TRAY_STEP_Y - 16), Vector2(230, 120))
		if slot_rect.has_point(pos):
			if session.select_slot(i):
				queue_redraw()
			return

	var cell := _screen_to_board(pos)
	if session.board.is_inside(cell):
		_attempt_place(cell)

func _attempt_place(cell: Vector2i) -> void:
	var res := session.try_place_selected(cell)
	if not res["ok"]:
		return
	_save_best_score(session.best_score)
	var popup_pos := BOARD_ORIGIN + Vector2((cell.x + 0.5) * CELL_SIZE, cell.y * CELL_SIZE)
	var label := "+%d" % res["gained"]
	if res["cleared_lines"] > 0:
		flash_rows = res["rows"]
		flash_cols = res["cols"]
		flash_timer = 0.25
		if res["cleared_lines"] >= 2:
			label += " (%d LINES!)" % res["cleared_lines"]
		if res["streak"] >= 2:
			label += " STREAK x%d" % res["streak"]
	var w := ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var right := BOARD_ORIGIN.x + Board.SIZE * CELL_SIZE - 8.0
	popup_pos.x = clampf(popup_pos.x - w * 0.5, BOARD_ORIGIN.x + 8.0, right - w)
	popup_pos.y = maxf(popup_pos.y, BOARD_ORIGIN.y + 54.0)
	popups.append({"text": label, "pos": popup_pos, "timer": 0.9})
	queue_redraw()

func _screen_to_board(pos: Vector2) -> Vector2i:
	var local := pos - BOARD_ORIGIN
	if local.x < 0 or local.y < 0:
		return Vector2i(-1, -1)
	var cx := int(floor(local.x / CELL_SIZE))
	var cy := int(floor(local.y / CELL_SIZE))
	if cx < 0 or cx >= Board.SIZE or cy < 0 or cy >= Board.SIZE:
		return Vector2i(-1, -1)
	return Vector2i(cx, cy)

func _restart_game() -> void:
	session.start_new_game()
	popups.clear()
	flash_timer = 0.0
	queue_redraw()

func _load_best_score() -> int:
	if not FileAccess.file_exists(SAVE_PATH):
		return 0
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	return int(f.get_as_text().strip_edges()) if f else 0

func _save_best_score(val: int) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(str(val))

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 720)), Color(0.96, 0.96, 0.94))

	draw_string(font, Vector2(64, 58), "BLOCK PUZZLE  (8x8)", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.12, 0.14, 0.18))
	draw_string(font, Vector2(660, 118), "SCORE: %d" % session.board.score, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.12, 0.14, 0.18))
	draw_string(font, Vector2(660, 152), "BEST:  %d" % session.best_score, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.35, 0.38, 0.42))
	if session.streak >= 2:
		draw_string(font, Vector2(660, 184), "STREAK x%d (+%d)" % [session.streak, (session.streak - 1) * 5], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.15, 0.42, 0.25))

	var board_px := Vector2(Board.SIZE * CELL_SIZE, Board.SIZE * CELL_SIZE)
	draw_rect(Rect2(BOARD_ORIGIN - Vector2(6, 6), board_px + Vector2(12, 12)), Color(0.20, 0.22, 0.26))

	var preview := {"valid": false, "rows": [], "cols": []}
	if not session.game_over and session.board.is_inside(hover_cell):
		preview = session.preview_clear_lines(hover_cell)

	for y in range(Board.SIZE):
		for x in range(Board.SIZE):
			var rect := Rect2(BOARD_ORIGIN + Vector2(x * CELL_SIZE, y * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
			var will_clear: bool = preview["valid"] and (y in preview["rows"] or x in preview["cols"])
			draw_rect(rect, Color(0.99, 0.95, 0.78) if will_clear else Color(0.92, 0.92, 0.90))
			draw_rect(rect, Color(0.75, 0.77, 0.80), false, 1.5)
			var val := session.board.get_cell(Vector2i(x, y))
			if val > 0:
				var info := Pieces.get_by_id(val)
				CellRenderer.draw_cell(self, rect.grow(-3), info["color"], info["pattern"])
				if will_clear:
					draw_rect(rect.grow(-3), Color(0.10, 0.10, 0.10), false, 3.0)

	# Clear flash feedback
	if flash_timer > 0.0:
		var alpha := (flash_timer / 0.25) * 0.55
		for y in flash_rows:
			draw_rect(Rect2(BOARD_ORIGIN + Vector2(0, y * CELL_SIZE), Vector2(Board.SIZE * CELL_SIZE, CELL_SIZE)), Color(1.0, 1.0, 1.0, alpha))
		for x in flash_cols:
			draw_rect(Rect2(BOARD_ORIGIN + Vector2(x * CELL_SIZE, 0), Vector2(CELL_SIZE, Board.SIZE * CELL_SIZE)), Color(1.0, 1.0, 1.0, alpha))

	# Ghost preview
	var sel_piece := session.get_selected_piece()
	if not session.game_over and not sel_piece.is_empty() and session.board.is_inside(hover_cell):
		var ok: bool = preview["valid"]
		var ghost_col := Color(0.15, 0.65, 0.35, 0.45) if ok else Color(0.85, 0.20, 0.20, 0.40)
		for offset in sel_piece["cells"]:
			var p: Vector2i = hover_cell + offset
			if session.board.is_inside(p):
				var r := Rect2(BOARD_ORIGIN + Vector2(p.x * CELL_SIZE, p.y * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE)).grow(-4)
				draw_rect(r, ghost_col)
				draw_rect(r, Color(0.1, 0.1, 0.1), false, 2.0)

				if not ok and session.board.get_cell(p) > 0:
					for d in [Vector2(16, 16), Vector2(16, -16)]:
						draw_line(r.get_center() - d, r.get_center() + d, Color.WHITE, 10.0, true)
						draw_line(r.get_center() - d, r.get_center() + d, Color.BLACK, 5.0, true)

	# 3-piece tray
	for i in range(3):
		var slot_rect := Rect2(Vector2(TRAY_ORIGIN.x - 16, TRAY_ORIGIN.y + i * TRAY_STEP_Y - 16), Vector2(230, 120))
		var is_sel := (i == session.selected_index)
		draw_rect(slot_rect, Color(0.88, 0.93, 0.98) if is_sel else Color(0.91, 0.91, 0.89))
		draw_rect(slot_rect, Color(0.15, 0.35, 0.65) if is_sel else Color(0.70, 0.72, 0.75), false, 2.5 if is_sel else 1.5)
		draw_string(font, slot_rect.position + Vector2(8, 20), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.4, 0.42, 0.46))
		if session.tray[i] != null:
			var piece: Dictionary = session.tray[i]
			var max_x := 0
			var max_y := 0
			for offset in piece["cells"]:
				max_x = maxi(max_x, offset.x)
				max_y = maxi(max_y, offset.y)
			var pw := (max_x + 1) * TRAY_CELL
			var ph := (max_y + 1) * TRAY_CELL
			var base := slot_rect.position + Vector2((slot_rect.size.x - pw) * 0.5, (slot_rect.size.y - ph) * 0.5)
			for offset in piece["cells"]:
				var r := Rect2(base + Vector2(offset.x * TRAY_CELL, offset.y * TRAY_CELL), Vector2(TRAY_CELL, TRAY_CELL)).grow(-2)
				CellRenderer.draw_cell(self, r, piece["color"], piece["pattern"])

	# Subtle controls hint under board
	draw_string(font, Vector2(64, 678), "Controls: Click or [1-3] Select + [Arrows] Move + [Space] Place + [R] Restart", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.38, 0.40, 0.44))

	# Score popups
	for pop in popups:
		draw_string_outline(font, pop["pos"], pop["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color.WHITE)
		draw_string(font, pop["pos"], pop["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.10, 0.12, 0.16))

	# Restart button
	var restart_rect := Rect2(Vector2(644, 620), Vector2(230, 52))
	draw_rect(restart_rect, Color(0.18, 0.22, 0.28))
	draw_string(font, Vector2(692, 654), "RESTART (R)", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.98, 0.98, 0.98))

	if session.game_over:
		draw_rect(Rect2(BOARD_ORIGIN, board_px), Color(0.08, 0.10, 0.14, 0.78))
		draw_string(font, BOARD_ORIGIN + Vector2(150, 250), "GAME OVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color(1, 1, 1))
		draw_string(font, BOARD_ORIGIN + Vector2(125, 300), "Press R or click RESTART", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.9, 0.9, 0.9))
