extends Node3D

const SAVE_PATH := "user://auto_rpg_save.json"

var state := RpgState.new()
var model_scenes: Dictionary = {}
var sfx_players: Dictionary = {}

var camera: Camera3D
var camera_base_pos := Vector3(0.0, 8.8, 8.8)
var shake_timer: float = 0.0

var hero_node: Node3D
var hero_anim: AnimationPlayer
var enemy_nodes: Dictionary = {} # enemy_id -> {root, anim}
var popups: Array = [] # [{world_pos, text, color, timer}]

var hud_draw: Control

func _ready() -> void:
	var reason := state.data.validation_error()
	if not reason.is_empty():
		push_error(reason)
		set_process(false)
		set_process_unhandled_input(false)
		get_tree().quit(1)
		return
	_setup_environment_and_camera()
	_load_assets()
	_spawn_dungeon()
	_spawn_hero()
	_setup_hud()
	_sync_enemy_nodes()

func _setup_environment_and_camera() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.09, 0.13)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.45, 0.56)
	e.ambient_light_energy = 0.72
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.light_energy = 0.92
	sun.light_color = Color(1.0, 0.94, 0.86)
	sun.shadow_enabled = true
	add_child(sun)

	var torch := OmniLight3D.new()
	torch.position = Vector3(0.0, 3.2, -1.5)
	torch.light_color = Color(1.0, 0.68, 0.34)
	torch.light_energy = 2.6
	torch.omni_range = 12.0
	add_child(torch)

	camera = Camera3D.new()
	camera.fov = 38.0
	camera.position = camera_base_pos
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.6, -0.3), Vector3.UP)

func _load_assets() -> void:
	for key in ModelCatalog.MODELS:
		model_scenes[key] = load(ModelCatalog.MODELS[key])
	for key in ModelCatalog.AUDIO:
		var player := AudioStreamPlayer.new()
		player.stream = load(ModelCatalog.AUDIO[key])
		player.volume_db = -6.0
		add_child(player)
		sfx_players[key] = player

func _spawn_dungeon() -> void:
	if model_scenes.has("dungeon_props") and model_scenes["dungeon_props"] != null:
		var room: Node3D = model_scenes["dungeon_props"].instantiate()
		room.position = Vector3(0.0, 0.0, 0.0)
		add_child(room)

func _spawn_hero() -> void:
	hero_node = model_scenes["hero"].instantiate()
	add_child(hero_node)
	hero_anim = ModelCatalog.find_animation_player(hero_node)
	_play_anim(hero_anim, "Idle")

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_draw = Control.new()
	hud_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_draw.draw.connect(_draw_hud)
	layer.add_child(hud_draw)

func _play_sfx(key: String) -> void:
	var player: AudioStreamPlayer = sfx_players.get(key)
	if player != null and player.stream != null:
		player.play()

func _play_anim(anim: AnimationPlayer, anim_name: String) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	if anim.current_animation != anim_name:
		anim.play(anim_name)

func _sync_enemy_nodes() -> void:
	var alive_ids := {}
	for e in state.enemies:
		alive_ids[e["id"]] = true
		if not enemy_nodes.has(e["id"]):
			var packed: PackedScene = model_scenes[e["model"]]
			var node: Node3D = packed.instantiate()
			node.scale = Vector3.ONE * float(e["scale"])
			add_child(node)
			var anim := ModelCatalog.find_animation_player(node)
			_play_anim(anim, "Idle")
			enemy_nodes[e["id"]] = {"root": node, "anim": anim}
		var entry: Dictionary = enemy_nodes[e["id"]]
		var n: Node3D = entry["root"]
		n.position = Vector3(e["pos"].x, 0.0, e["pos"].y)
		if e["hp"] > 0.0:
			var look_target := Vector3(state.hero_pos.x, 0.0, state.hero_pos.y)
			if n.position.distance_to(look_target) > 0.05:
				n.look_at(look_target, Vector3.UP, true)
		_play_anim(entry["anim"], e["state"])

	for eid in enemy_nodes.keys():
		if not alive_ids.has(eid):
			enemy_nodes[eid]["root"].queue_free()
			enemy_nodes.erase(eid)

func _process(delta: float) -> void:
	var events := state.step(delta)
	for ev in events:
		match ev["type"]:
			"hero_hit":
				_play_sfx("slash")
				var txt := ("CRIT -%d!" if ev["crit"] else "-%d") % ev["dmg"]
				var col := Color(1.0, 0.85, 0.25) if ev["crit"] else Color(1.0, 0.96, 0.92)
				popups.append({"world_pos": Vector3(ev["pos"].x, 1.8, ev["pos"].y), "text": txt, "color": col, "timer": 0.75})
				if ev["crit"]:
					shake_timer = 0.14
			"enemy_hit":
				_play_sfx("hit")
				popups.append({"world_pos": Vector3(ev["pos"].x, 1.8, ev["pos"].y), "text": "-%d" % ev["dmg"], "color": Color(1.0, 0.35, 0.35), "timer": 0.65})
			"enemy_die":
				_play_sfx("coin")
				popups.append({"world_pos": Vector3(ev["pos"].x, 2.2, ev["pos"].y), "text": "+%dG" % ev["gold"], "color": Color(0.98, 0.82, 0.28), "timer": 0.95})
			"level_up":
				_play_sfx("levelup")
				popups.append({"world_pos": Vector3(state.hero_pos.x, 2.5, state.hero_pos.y), "text": "LEVEL UP! Lv.%d" % ev["level"], "color": Color(0.45, 0.95, 0.65), "timer": 1.2})
			"stage_clear":
				_play_sfx("stage_clear")

	# Update hero transform & animation
	hero_node.position = Vector3(state.hero_pos.x, 0.0, state.hero_pos.y)
	if not state.hero_target.is_empty():
		var pos: Vector2 = state.hero_target["pos"]
		var t := Vector3(pos.x, 0.0, pos.y)
		if hero_node.position.distance_to(t) > 0.05:
			hero_node.look_at(t, Vector3.UP, true)
	_play_anim(hero_anim, state.hero_state)
	_sync_enemy_nodes()

	# Camera shake
	if shake_timer > 0.0:
		shake_timer = maxf(0.0, shake_timer - delta)
		camera.position = camera_base_pos + Vector3(randf_range(-0.12, 0.12), randf_range(-0.08, 0.08), 0.0)
	else:
		camera.position = camera_base_pos

	for i in range(popups.size() - 1, -1, -1):
		popups[i]["timer"] -= delta
		popups[i]["world_pos"].y += 0.8 * delta
		if popups[i]["timer"] <= 0.0:
			popups.remove_at(i)

	hud_draw.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var map := {KEY_1: "atk", KEY_2: "hp", KEY_3: "spd", KEY_4: "crit", KEY_5: "weapon"}
		if map.has(event.keycode):
			if state.buy_upgrade(map[event.keycode]):
				_play_sfx("coin")
		elif event.keycode == KEY_A:
			state.auto_battle = not state.auto_battle
		elif event.keycode == KEY_L:
			state.lang = "ko" if state.lang == "en" else "en"
		elif event.keycode == KEY_R:
			for entry in enemy_nodes.values():
				entry["root"].queue_free()
			enemy_nodes.clear()
			popups.clear()
			shake_timer = 0.0
			state = RpgState.new()
			_sync_enemy_nodes()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		var keys := ["atk", "hp", "spd", "crit", "weapon"]
		for i in range(keys.size()):
			var rect := Rect2(400 + i * 172, 636, 164, 68)
			if rect.has_point(pos):
				if state.buy_upgrade(keys[i]):
					_play_sfx("coin")
				return
		if Rect2(1045, 18, 210, 48).has_point(pos):
			state.auto_battle = not state.auto_battle

func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var sdef: Dictionary = state.data.stages[state.stage - 1]
	var stage_title: String = sdef["name_en"] if state.lang == "en" else sdef["name_ko"]

	# Top bar
	hud_draw.draw_rect(Rect2(16, 14, 1248, 56), Color(0.06, 0.08, 0.12, 0.84))
	hud_draw.draw_rect(Rect2(16, 14, 1248, 56), Color(0.42, 0.48, 0.62), false, 1.5)
	hud_draw.draw_string(font, Vector2(32, 48), "STAGE %d/10  %s" % [state.stage, stage_title], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.95, 0.96, 0.98))
	hud_draw.draw_string(font, Vector2(560, 48), "Lv.%d  ATK %d  GOLD %dG" % [state.level, int(state.get_atk()), state.gold], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.98, 0.84, 0.36))
	hud_draw.draw_string(font, Vector2(1060, 48), "AUTO: %s [A]" % ("ON" if state.auto_battle else "OFF"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.45, 0.92, 0.62) if state.auto_battle else Color(0.85, 0.5, 0.5))

	# Hero HP bar (bottom-left)
	hud_draw.draw_rect(Rect2(16, 636, 360, 68), Color(0.06, 0.08, 0.12, 0.86))
	hud_draw.draw_rect(Rect2(16, 636, 360, 68), Color(0.42, 0.48, 0.62), false, 1.5)
	var hp_ratio := clampf(state.hero_hp / state.get_max_hp(), 0.0, 1.0)
	hud_draw.draw_string(font, Vector2(30, 658), "HERO Lv.%d   HP %d / %d" % [state.level, int(state.hero_hp), int(state.get_max_hp())], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.96, 0.96, 0.98))
	hud_draw.draw_rect(Rect2(30, 668, 330, 16), Color(0.20, 0.22, 0.28))
	hud_draw.draw_rect(Rect2(30, 668, 330 * hp_ratio, 16), Color(0.24, 0.76, 0.44))

	# Enemy overhead HP bars
	for e in state.enemies:
		if e["hp"] <= 0.0:
			continue
		var world_p := Vector3(e["pos"].x, 2.0 * float(e["scale"]), e["pos"].y)
		if not camera.is_position_behind(world_p):
			var sp := camera.unproject_position(world_p)
			var w := 88.0 if e["is_boss"] else 54.0
			var r := clampf(float(e["hp"]) / float(e["max_hp"]), 0.0, 1.0)
			hud_draw.draw_rect(Rect2(sp.x - w * 0.5, sp.y - 8, w, 8), Color(0.1, 0.1, 0.12, 0.85))
			hud_draw.draw_rect(Rect2(sp.x - w * 0.5 + 1, sp.y - 7, (w - 2) * r, 6), Color(0.88, 0.26, 0.26))

	# Floating damage/gold popups (with dark drop shadow for readability)
	for pop in popups:
		if not camera.is_position_behind(pop["world_pos"]):
			var sp := camera.unproject_position(pop["world_pos"])
			var shadow := Color(0.05, 0.05, 0.08, 0.95)
			var text: String = pop["text"]
			var align := HORIZONTAL_ALIGNMENT_LEFT
			hud_draw.draw_string(font, sp + Vector2(2, 2),
					text, align, -1, 24, shadow)
			hud_draw.draw_string(font, sp, text, align,
					-1, 24, pop["color"])

	# Upgrades bar (bottom-right)
	var keys := ["atk", "hp", "spd", "crit", "weapon"]
	for i in range(keys.size()):
		var uid: String = keys[i]
		var def := state.data.get_upgrade_def(uid)
		var rect := Rect2(400 + i * 172, 636, 164, 68)
		var affordable := state.can_buy_upgrade(uid)
		hud_draw.draw_rect(rect, Color(0.14, 0.22, 0.30, 0.92) if affordable else Color(0.08, 0.09, 0.13, 0.85))
		hud_draw.draw_rect(rect, Color(0.95, 0.80, 0.32) if affordable else Color(0.35, 0.38, 0.46), false, 2.0 if affordable else 1.2)
		var nm: String = def["name_en"] if state.lang == "en" else def["name_ko"]
		hud_draw.draw_string(font, rect.position + Vector2(10, 22), "[%d] %s" % [i + 1, nm], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.96, 0.98))
		var level: int = state.upgrade_levels[uid]
		var price := "Lv.%d  MAX" % level
		if level < int(def["max_level"]):
			price = "Lv.%d  Cost %dG" % [level, state.get_upgrade_cost(uid)]
		var ink := Color(0.98, 0.84, 0.36) if affordable else Color(0.62, 0.65, 0.72)
		hud_draw.draw_string(font, rect.position + Vector2(10, 44),
				price, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)

	if state.cleared_all:
		hud_draw.draw_rect(Rect2(360, 260, 560, 140), Color(0.05, 0.07, 0.12, 0.92))
		hud_draw.draw_rect(Rect2(360, 260, 560, 140), Color(0.98, 0.84, 0.36), false, 3.0)
		hud_draw.draw_string(font, Vector2(455, 325), "DUNGEON CLEARED!", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(0.98, 0.84, 0.36))
		hud_draw.draw_string(font, Vector2(465, 365), "All 10 Stages Complete  [R] Restart", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.92, 0.94, 0.98))
