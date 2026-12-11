extends SceneTree

var _passed := 0
var _failed := 0

func _assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		printerr("  [FAIL] ", label, " (expected=", expected, ", actual=", actual, ")")

func _init() -> void:
	print("=== Block Puzzle Board Tests ===")
	_test_empty_and_bounds()
	_test_overlap_rejection()
	_test_single_row_clear()
	_test_cross_clear_bonus()
	_test_game_over_detection()
	print("Summary: passed=", _passed, " failed=", _failed)
	quit(0 if _failed == 0 else 1)

func _test_empty_and_bounds() -> void:
	var board := Board.new()
	var bar3 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	_assert_eq(board.can_place(bar3, Vector2i(0, 0)), true, "place inside top-left")
	_assert_eq(board.can_place(bar3, Vector2i(5, 0)), true, "place flush at right edge")
	_assert_eq(board.can_place(bar3, Vector2i(6, 0)), false, "reject out of right edge")
	_assert_eq(board.can_place(bar3, Vector2i(-1, 0)), false, "reject negative x")

func _test_overlap_rejection() -> void:
	var board := Board.new()
	var sq2 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	var r1 := board.place_piece(sq2, Vector2i(2, 2), 6)
	_assert_eq(r1["ok"], true, "first placement succeeds")
	_assert_eq(board.score, 4, "4 cells give +4 score")
	_assert_eq(board.can_place(sq2, Vector2i(3, 3)), false, "reject overlapping cell")

func _test_single_row_clear() -> void:
	var board := Board.new()
	for x in range(7):
		board.place_piece([Vector2i(0, 0)], Vector2i(x, 0), 1)
	var res := board.place_piece([Vector2i(0, 0)], Vector2i(7, 0), 1)
	_assert_eq(res["cleared_lines"], 1, "row 0 clears")
	_assert_eq(res["gained"], 11, "1 cell + 10 line bonus = 11")
	_assert_eq(board.get_cell(Vector2i(0, 0)), 0, "cleared row cell is empty")

func _test_cross_clear_bonus() -> void:
	var board := Board.new()
	for x in range(7):
		board.place_piece([Vector2i(0, 0)], Vector2i(x, 4), 1)
	for y in range(8):
		if y != 4:
			board.place_piece([Vector2i(0, 0)], Vector2i(7, y), 1)
	var res := board.place_piece([Vector2i(0, 0)], Vector2i(7, 4), 1)
	_assert_eq(res["cleared_lines"], 2, "row 4 and col 7 clear together")
	_assert_eq(res["gained"], 41, "1 cell + 10*2*2 bonus = 41")
	_assert_eq(board.get_cell(Vector2i(7, 4)), 0, "intersection cleared")

func _test_game_over_detection() -> void:
	var board := Board.new()
	# Fill every cell except (7, 7)
	for y in range(Board.SIZE):
		for x in range(Board.SIZE):
			if x == 7 and y == 7:
				continue
			board.grid[y][x] = 1
	var sq2_piece := Pieces.get_by_id(6)
	var dot_piece := Pieces.get_by_id(1)
	_assert_eq(board.has_any_valid_move([sq2_piece]), false, "2x2 cannot fit in 1x1 gap")
	_assert_eq(board.has_any_valid_move([sq2_piece, dot_piece]), true, "1x1 fits in remaining cell")
