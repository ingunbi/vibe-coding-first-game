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
	print("=== 3D Quarter-View Auto RPG Tests & Balance Simulation ===")
	_test_models_and_animations()
	if _test_json_data():
		_test_upgrades_and_offline_save()
		_test_10_stage_balance_simulation()
	print("Summary: passed=", _passed, " failed=", _failed)
	quit(0 if _failed == 0 else 1)

func _test_models_and_animations() -> void:
	var errors := ModelCatalog.verify_all()
	for err in errors:
		printerr("  [CATALOG ERR] ", err)
	_assert_eq(errors.size(), 0, "all 6 GLB models, 6 animations per character, 5 WAV SFX, and LICENSES.md verified")

func _test_json_data() -> bool:
	var d := RpgData.new()
	_assert_eq(d.monsters.size(), 5, "5 monster types loaded from monsters.json")
	_assert_eq(d.upgrades.size(), 5, "5 upgrade tracks loaded from upgrades.json")
	var reason := d.validation_error()
	if not reason.is_empty():
		printerr("  [DATA ERR] ", reason)
	_assert_true(d.stages.size() == 10 and reason.is_empty(), "10 stages loaded from stages.json and data fields verified")
	return reason.is_empty() and d.stages.size() == 10

func _test_upgrades_and_offline_save() -> void:
	var st := RpgState.new(100)
	st.gold = 200
	var before_atk := st.get_atk()
	_assert_eq(st.buy_upgrade("atk"), true, "buy atk upgrade succeeds")
	_assert_true(st.get_atk() > before_atk, "atk increased after upgrade")
	var reward := st.calculate_offline_reward(600) # 10 minutes
	_assert_true(reward > 0, "10-minute offline reward is positive (" + str(reward) + "G)")
	var saved := st.to_save_dict()
	var st2 := RpgState.new(100)
	st2.load_save_dict(saved)
	_assert_true(st2.upgrade_levels["atk"] == 1 and not st2.enemies.is_empty(), "save/load preserves upgrades and restores enemies in an unfinished run")

func _test_10_stage_balance_simulation() -> void:
	# Simulate an auto-player buying affordable upgrades in priority order until clearing Stage 10
	var st := RpgState.new(2026)
	var defeats := 0
	var dt := 0.2
	var stage5_secs := 0.0
	var stage5_defeats := 0
	var max_steps := 12000 # up to 40 minutes simulated time
	for _i in range(max_steps):
		if st.cleared_all:
			break
		if st.stage == 5:
			stage5_secs += dt
		var evs := st.step(dt)
		for ev in evs:
			if ev["type"] == "hero_defeat":
				defeats += 1
				if ev["stage"] == 5:
					stage5_defeats += 1
				print("  [DEFEAT] stage=", ev["stage"], " seconds=", snappedf(st.elapsed_time, 0.1))
		# Smart auto-upgrade policy: buy affordable upgrades prioritizing weapon -> atk -> hp -> spd -> crit
		for uid in ["weapon", "atk", "hp", "spd", "crit"]:
			if st.can_buy_upgrade(uid):
				st.buy_upgrade(uid)
	print("  [SPLIT] stage5_seconds=", snappedf(stage5_secs, 0.1), " stage5_defeats=", stage5_defeats, " total_seconds=", snappedf(st.elapsed_time, 0.1))
	var mins := st.elapsed_time / 60.0
	print("  [BALANCE] cleared=", st.cleared_all, " time=", snappedf(mins, 0.1), "min kills=", st.total_kills, " lv=", st.level, " defeats=", defeats)
	var restored := RpgState.new(2026)
	restored.load_save_dict(st.to_save_dict())
	var still_cleared := restored.cleared_all and restored.stage == 10 and restored.enemies.is_empty()
	_assert_true(st.cleared_all and still_cleared, "balance sim clears all 10 stages including Dungeon Lord")
	_assert_true(mins >= 1.0 and mins <= 35.0, "clear time within target range (" + str(snappedf(mins, 0.1)) + " min)")
