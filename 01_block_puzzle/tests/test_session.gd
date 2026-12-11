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

func _assert_true(cond: bool, label: String) -> void:
	_assert_eq(cond, true, label)

func _init() -> void:
	print("=== Block Puzzle Session Tests ===")
	_test_deterministic_seed()
	_test_tray_refill_after_three_moves()
	_test_preview_does_not_mutate_board()
	_test_streak_bonus_and_reset()
	_test_full_bot_playthrough_and_restart()
	print("Summary: passed=", _passed, " failed=", _failed)
	quit(0 if _failed == 0 else 1)

func _test_deterministic_seed() -> void:
	var s1 := GameSession.new(2026)
	var s2 := GameSession.new(2026)
	_assert_eq(s1.tray[0]["id"], s2.tray[0]["id"], "seed 2026 slot 0 identical")
	_assert_eq(s1.tray[1]["id"], s2.tray[1]["id"], "seed 2026 slot 1 identical")
	_assert_eq(s1.tray[2]["id"], s2.tray[2]["id"], "seed 2026 slot 2 identical")

func _test_tray_refill_after_three_moves() -> void:
	var s := GameSession.new(42)
	s.tray = [Pieces.get_by_id(1), Pieces.get_by_id(1), Pieces.get_by_id(1)]
	s.selected_index = 0
	s.try_place_selected(Vector2i(0, 0))
	_assert_eq(s.tray[0], null, "slot 0 emptied after placement")
	_assert_eq(s.selected_index, 1, "auto-selected next slot 1")
	s.try_place_selected(Vector2i(1, 0))
	s.try_place_selected(Vector2i(2, 0))
	_assert_true(s.tray[0] != null and s.tray[1] != null and s.tray[2] != null, "tray refilled with 3 pieces")
	_assert_eq(s.selected_index, 0, "selection reset to slot 0 after refill")

func _test_preview_does_not_mutate_board() -> void:
	var s := GameSession.new(7)
	for x in range(7):
		s.board.grid[0][x] = 1
	s.tray = [Pieces.get_by_id(1), Pieces.get_by_id(1), Pieces.get_by_id(1)]
	s.selected_index = 0
	var p := s.preview_clear_lines(Vector2i(7, 0))
	_assert_eq(p["valid"], true, "preview reports valid placement")
	_assert_eq(p["rows"], [0], "preview detects row 0 will clear")
	_assert_eq(s.board.get_cell(Vector2i(7, 0)), 0, "preview did not mutate target cell")
	_assert_eq(s.board.get_cell(Vector2i(0, 0)), 1, "preview did not clear existing cells")

func _test_streak_bonus_and_reset() -> void:
	var s := GameSession.new(99)
	# Prepare row 0 and row 1 with 7 cells filled
	for x in range(7):
		s.board.grid[0][x] = 1
		s.board.grid[1][x] = 1
	s.tray = [Pieces.get_by_id(1), Pieces.get_by_id(1), Pieces.get_by_id(1)]
	s.selected_index = 0
	var r1 := s.try_place_selected(Vector2i(7, 0))
	_assert_eq(r1["streak"], 1, "first clear sets streak=1")
	_assert_eq(r1["streak_bonus"], 0, "streak 1 gives 0 extra bonus")
	var r2 := s.try_place_selected(Vector2i(7, 1))
	_assert_eq(r2["streak"], 2, "second consecutive clear sets streak=2")
	_assert_eq(r2["streak_bonus"], 5, "streak 2 gives +5 bonus")
	var r3 := s.try_place_selected(Vector2i(0, 5))
	_assert_eq(r3["streak"], 0, "non-clearing move resets streak to 0")

func _test_full_bot_playthrough_and_restart() -> void:
	var s := GameSession.new(12345)
	var safety := 0
	while not s.game_over and safety < 2000:
		safety += 1
		var placed := false
		for slot in range(3):
			if s.tray[slot] == null:
				continue
			s.select_slot(slot)
			var piece := s.get_selected_piece()
			for y in range(Board.SIZE):
				for x in range(Board.SIZE):
					if s.board.can_place(piece["cells"], Vector2i(x, y)):
						s.try_place_selected(Vector2i(x, y))
						placed = true
						break
				if placed:
					break
			if placed:
				break
		if not placed:
			break
	_assert_eq(s.game_over, true, "bot reaches game over naturally")
	_assert_true(s.moves_count > 5, "bot played multiple moves (" + str(s.moves_count) + ")")
	_assert_true(s.board.score > 0, "bot scored points (" + str(s.board.score) + ")")
	var prev_best := s.best_score
	s.start_new_game()
	_assert_eq(s.game_over, false, "restart clears game_over")
	_assert_eq(s.board.score, 0, "restart resets score to 0")
	_assert_eq(s.best_score, prev_best, "restart preserves best_score")
