extends SceneTree

var _frames := 0
var _main: Node3D = null

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		# Stage 4 active combat moment with hero swordman vs skeletons + floating damage popup
		_main.state = RpgState.new(2026)
		_main.state.level = 5
		_main.state.gold = 148
		_main.state.upgrade_levels = {"atk": 3, "hp": 2, "spd": 1, "crit": 1, "weapon": 1}
		_main.state.start_stage(4)
		_main.state.hero_pos = Vector2(-0.2, 0.4)
		_main.state.hero_state = "Attack"
		for i in range(6):
			_main.state.step(0.15)
		_main.popups.append({"world_pos": Vector3(0.0, 2.1, -1.6), "text": "CRIT -68!", "color": Color(1.0, 0.85, 0.25), "timer": 1.0})
		_main._sync_enemy_nodes()
	elif _frames == 6:
		var img := root.get_texture().get_image()
		var out_path := ProjectSettings.globalize_path("res://tests/preview_3d_capture.png")
		img.save_png(out_path)
		print("[PASS] captured 3D ", img.get_width(), "x", img.get_height(), " -> ", out_path)
		# Capture Stage 10 Boss Battle!
		_main.state.level = 12
		_main.state.gold = 420
		_main.state.upgrade_levels = {"atk": 8, "hp": 6, "spd": 4, "crit": 4, "weapon": 4}
		_main.state.start_stage(10)
		_main.state.hero_pos = Vector2(0.0, 0.3)
		_main.state.hero_state = "Attack"
		for i in range(4):
			_main.state.step(0.15)
		_main.popups = [{"world_pos": Vector3(0.4, 2.8, -1.8), "text": "CRIT -162!", "color": Color(1.0, 0.85, 0.25), "timer": 1.0}]
		_main._sync_enemy_nodes()
	elif _frames == 11:
		var img2 := root.get_texture().get_image()
		var out_path2 := ProjectSettings.globalize_path("res://tests/preview_3d_boss.png")
		img2.save_png(out_path2)
		print("[PASS] captured 3D Boss ", img2.get_width(), "x", img2.get_height(), " -> ", out_path2)
		_main.set_process(false)
		for player in _main.sfx_players.values():
			player.stop()
	elif _frames >= 17:
		quit(0)
		return true
	return false
