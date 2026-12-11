class_name GameSession
extends RefCounted

var board := Board.new()
var rng := RandomNumberGenerator.new()
var tray: Array = []
var selected_index: int = -1
var best_score: int = 0
var streak: int = 0
var moves_count: int = 0
var game_over: bool = false

func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	start_new_game()

func start_new_game() -> void:
	board.reset()
	streak = 0
	moves_count = 0
	game_over = false
	_refill_tray()
	if not board.has_any_valid_move(tray):
		game_over = true

func select_slot(index: int) -> bool:
	if game_over or index < 0 or index >= tray.size():
		return false
	if tray[index] == null:
		return false
	selected_index = index
	return true

func get_selected_piece() -> Dictionary:
	if selected_index < 0 or selected_index >= tray.size():
		return {}
	if tray[selected_index] == null:
		return {}
	return tray[selected_index]

func preview_clear_lines(origin: Vector2i) -> Dictionary:
	var piece := get_selected_piece()
	if piece.is_empty() or not board.can_place(piece["cells"], origin):
		return {"valid": false, "rows": [], "cols": []}

	# Simulate filled cells without mutating board
	var placed_set := {}
	for offset in piece["cells"]:
		placed_set[origin + offset] = true

	var rows: Array[int] = []
	for y in range(Board.SIZE):
		var full := true
		for x in range(Board.SIZE):
			var p := Vector2i(x, y)
			if board.get_cell(p) == 0 and not placed_set.has(p):
				full = false
				break
		if full:
			rows.append(y)

	var cols: Array[int] = []
	for x in range(Board.SIZE):
		var full := true
		for y in range(Board.SIZE):
			var p := Vector2i(x, y)
			if board.get_cell(p) == 0 and not placed_set.has(p):
				full = false
				break
		if full:
			cols.append(x)

	return {"valid": true, "rows": rows, "cols": cols}

func try_place_selected(origin: Vector2i) -> Dictionary:
	if game_over:
		return {"ok": false}
	var piece := get_selected_piece()
	if piece.is_empty():
		return {"ok": false}

	var res := board.place_piece(piece["cells"], origin, piece["id"])
	if not res["ok"]:
		return res

	moves_count += 1
	if res["cleared_lines"] > 0:
		streak += 1
		if streak >= 2:
			var streak_bonus := (streak - 1) * 5
			board.score += streak_bonus
			res["gained"] += streak_bonus
			res["streak_bonus"] = streak_bonus
		else:
			res["streak_bonus"] = 0
	else:
		streak = 0
		res["streak_bonus"] = 0

	res["streak"] = streak

	if board.score > best_score:
		best_score = board.score

	tray[selected_index] = null
	selected_index = _find_next_available_slot()

	if _is_tray_empty():
		_refill_tray()

	if not board.has_any_valid_move(tray):
		game_over = true
	res["game_over"] = game_over
	return res

func _refill_tray() -> void:
	tray = [
		Pieces.random_piece(rng),
		Pieces.random_piece(rng),
		Pieces.random_piece(rng),
	]
	selected_index = 0

func _is_tray_empty() -> bool:
	for item in tray:
		if item != null:
			return false
	return true

func _find_next_available_slot() -> int:
	for i in range(tray.size()):
		if tray[i] != null:
			return i
	return -1
