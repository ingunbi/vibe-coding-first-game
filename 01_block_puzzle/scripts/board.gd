class_name Board
extends RefCounted

const SIZE := 8

var grid: Array = []
var score: int = 0

func _init() -> void:
	reset()

func reset() -> void:
	grid.clear()
	for y in range(SIZE):
		var row: Array = []
		row.resize(SIZE)
		row.fill(0)
		grid.append(row)
	score = 0

func is_inside(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < SIZE and pos.y >= 0 and pos.y < SIZE

func get_cell(pos: Vector2i) -> int:
	if not is_inside(pos):
		return -1
	return grid[pos.y][pos.x]

func can_place(cells: Array, origin: Vector2i) -> bool:
	if cells.is_empty():
		return false
	for offset in cells:
		var pos: Vector2i = origin + offset
		if not is_inside(pos):
			return false
		if grid[pos.y][pos.x] != 0:
			return false
	return true

func place_piece(cells: Array, origin: Vector2i, style_id: int) -> Dictionary:
	if not can_place(cells, origin):
		return {"ok": false, "placed": 0, "cleared_lines": 0, "gained": 0, "rows": [], "cols": []}

	for offset in cells:
		var pos: Vector2i = origin + offset
		grid[pos.y][pos.x] = style_id

	var full_rows: Array[int] = []
	for y in range(SIZE):
		var full := true
		for x in range(SIZE):
			if grid[y][x] == 0:
				full = false
				break
		if full:
			full_rows.append(y)

	var full_cols: Array[int] = []
	for x in range(SIZE):
		var full := true
		for y in range(SIZE):
			if grid[y][x] == 0:
				full = false
				break
		if full:
			full_cols.append(x)

	# 가로와 세로 목록을 모두 만든 뒤에 칸을 비운다.
	for y in full_rows:
		for x in range(SIZE):
			grid[y][x] = 0
	for x in full_cols:
		for y in range(SIZE):
			grid[y][x] = 0

	var cleared := full_rows.size() + full_cols.size()
	var line_bonus := 10 * cleared * cleared if cleared > 0 else 0
	var gained := cells.size() + line_bonus
	score += gained

	return {
		"ok": true,
		"placed": cells.size(),
		"cleared_lines": cleared,
		"gained": gained,
		"rows": full_rows,
		"cols": full_cols,
	}

func has_any_valid_move(piece_list: Array) -> bool:
	for piece in piece_list:
		if piece == null or piece.is_empty():
			continue
		var cells: Array = piece["cells"]
		for y in range(SIZE):
			for x in range(SIZE):
				if can_place(cells, Vector2i(x, y)):
					return true
	return false
