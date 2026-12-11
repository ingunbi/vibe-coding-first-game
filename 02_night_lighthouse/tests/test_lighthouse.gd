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
	print("=== Night Sea Lighthouse Tests ===")
	_test_resource_catalog()
	_test_movement_and_match_pickup()
	_test_use_match_and_blackout()
	_test_read_note_and_light_beacon()
	print("Summary: passed=", _passed, " failed=", _failed)
	quit(0 if _failed == 0 else 1)

func _test_resource_catalog() -> void:
	var errors := ResourceCatalog.verify_all()
	_assert_eq(errors.size(), 0, "all 2D sprites, WAV audio, palette, and LICENSES.md verified")
	var pal := ResourceCatalog.load_palette()
	_assert_eq(pal.size(), 5, "palette loads exact 5 colors")

func _test_movement_and_match_pickup() -> void:
	var st := LighthouseState.new()
	var start_x := st.player_dist
	var picked := false
	for _i in range(25):
		var ev := st.step(1.0, 0.05)
		if ev["picked_match"]:
			picked = true
	_assert_true(st.player_dist > start_x, "keeper climbs stairs to the right")
	_assert_eq(picked, true, "keeper picks up match at 24m")
	_assert_eq(st.matches, 3, "match count increased to 3")

func _test_use_match_and_blackout() -> void:
	var st := LighthouseState.new()
	st.fuel = 20.0
	var used := st.use_match()
	_assert_eq(used, true, "striking a match succeeds")
	_assert_eq(st.fuel, 60.0, "fuel refilled by +40")
	_assert_eq(st.matches, 1, "matches decremented")
	# Force blackout
	st.player_dist = 40.0
	st.checkpoint_dist = 18.0
	st.fuel = 0.1
	var ev := st.step(0.0, 1.0)
	_assert_eq(ev["blackout"], true, "fuel 0 triggers blackout")
	_assert_eq(st.player_dist, 18.0, "blackout returns keeper to last safe checkpoint")

func _test_read_note_and_light_beacon() -> void:
	var st := LighthouseState.new()
	st.player_dist = 18.0
	_assert_eq(st.interact(), "note", "reads note 1 at 18m")
	_assert_eq(st.notes[0]["read"], true, "note 1 marked read")
	st.player_dist = 95.0
	_assert_eq(st.interact(), "beacon_lit", "lights lighthouse beacon at top")
	_assert_eq(st.beacon_lit, true, "beacon_lit is true")
	_assert_eq(st.fuel, LighthouseState.FUEL_MAX, "fuel maximized on victory")
