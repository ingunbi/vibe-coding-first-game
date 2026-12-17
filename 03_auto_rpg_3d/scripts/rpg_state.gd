class_name RpgState
extends RefCounted

var data := RpgData.new()
var rng := RandomNumberGenerator.new()

var level: int = 1
var exp: int = 0
var gold: int = 0
var stage: int = 1
var cleared_all: bool = false
var auto_battle: bool = true
var lang: String = "en"

var upgrade_levels: Dictionary = {"atk": 0, "hp": 0, "spd": 0, "crit": 0, "weapon": 0}

var hero_pos: Vector2 = Vector2(0.0, 1.8)
var hero_hp: float = 120.0
var hero_atk_cd: float = 0.0
var hero_state: String = "Idle"

var hero_target: Dictionary = {} # Same target for movement, attacks and the 3D model.
var enemies: Array = [] # [{id, type, model, pos, hp, max_hp, atk, speed, gold, exp, atk_cd, scale, is_boss, state, hit_flash}]
var _next_enemy_id: int = 1
var total_kills: int = 0
var elapsed_time: float = 0.0

func _init(seed_val: int = -1) -> void:
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	if data.validation_error().is_empty():
		start_stage(1)

func get_max_hp() -> float:
	return 120.0 + (level - 1) * 18.0 + upgrade_levels["hp"] * 25.0

func get_atk() -> float:
	return 14.0 + (level - 1) * 3.0 + upgrade_levels["atk"] * 4.0 + upgrade_levels["weapon"] * 12.0

func get_atk_speed() -> float:
	return 1.05 + upgrade_levels["spd"] * 0.12

func get_crit_chance() -> float:
	return minf(0.75, 0.08 + upgrade_levels["crit"] * 0.05 + upgrade_levels["weapon"] * 0.05)

func get_exp_needed() -> int:
	return 35 + (level - 1) * 28

func get_upgrade_cost(uid: String) -> int:
	var def := data.get_upgrade_def(uid)
	if def.is_empty():
		return 999999
	var lv: int = upgrade_levels.get(uid, 0)
	return int(round(float(def["base_cost"]) * pow(float(def["growth"]), lv)))

func can_buy_upgrade(uid: String) -> bool:
	var def := data.get_upgrade_def(uid)
	if def.is_empty():
		return false
	var lv: int = upgrade_levels.get(uid, 0)
	if lv >= int(def["max_level"]):
		return false
	return gold >= get_upgrade_cost(uid)

func buy_upgrade(uid: String) -> bool:
	if not can_buy_upgrade(uid):
		return false
	gold -= get_upgrade_cost(uid)
	upgrade_levels[uid] += 1
	if uid == "hp":
		hero_hp = minf(get_max_hp(), hero_hp + 25.0)
	return true

func start_stage(stage_num: int) -> void:
	stage = clampi(stage_num, 1, data.stages.size())
	hero_pos = Vector2(0.0, 2.2)
	hero_hp = get_max_hp()
	hero_atk_cd = 0.0
	hero_state = "Idle"
	hero_target = {}
	enemies.clear()
	# Loading a completed run restores the victory screen without spawning enemies.
	if cleared_all:
		return

	var sdef: Dictionary = data.stages[stage - 1]
	var mult: float = float(sdef["mult"])
	var spawns: Array = sdef["spawns"]
	var count := spawns.size()
	for i in range(count):
		var mkey: String = spawns[i]
		var mdef: Dictionary = data.monsters[mkey]
		var spread_x := (float(i) - float(count - 1) * 0.5) * 2.1
		var z_pos := -2.2 - (0.6 if i % 2 == 1 else 0.0)
		var max_hp := roundf(float(mdef["hp"]) * mult)
		enemies.append({
			"id": _next_enemy_id,
			"type": mkey,
			"model": mdef["model"],
			"pos": Vector2(spread_x, z_pos),
			"hp": max_hp,
			"max_hp": max_hp,
			"atk": roundf(float(mdef["atk"]) * mult),
			"speed": float(mdef["speed"]),
			"gold": int(round(float(mdef["gold"]) * mult)),
			"exp": int(round(float(mdef["exp"]) * mult)),
			"atk_cd": rng.randf_range(0.3, 0.8),
			"scale": float(mdef.get("scale", 1.0)),
			"is_boss": bool(mdef.get("is_boss", false)),
			"state": "Idle",
			"hit_flash": 0.0,
		})
		_next_enemy_id += 1

func step(delta: float) -> Array:
	var events: Array = []
	elapsed_time += delta
	if cleared_all:
		hero_state = "Idle"
		return events

	# Tick hit flash
	for e in enemies:
		if e["hit_flash"] > 0.0:
			e["hit_flash"] = maxf(0.0, e["hit_flash"] - delta)

	# Find nearest living enemy
	var target: Dictionary = {}
	var best_d := 99999.0
	for e in enemies:
		if e["hp"] <= 0.0:
			continue
		var d := hero_pos.distance_to(e["pos"])
		if d < best_d:
			best_d = d
			target = e

	hero_target = target
	if target.is_empty():
		# Stage cleared!
		events.append({"type": "stage_clear", "stage": stage})
		if stage >= data.stages.size():
			cleared_all = true
			hero_state = "Idle"
		else:
			start_stage(stage + 1)
		return events

	# Hero auto-move & attack
	hero_atk_cd = maxf(0.0, hero_atk_cd - delta)
	if auto_battle:
		if best_d > 1.45:
			var dir: Vector2 = (target["pos"] - hero_pos).normalized()
			hero_pos += dir * 3.2 * delta
			hero_state = "Run"
		else:
			if hero_atk_cd <= 0.0:
				hero_state = "Attack"
				hero_atk_cd = 1.0 / get_atk_speed()
				var is_crit := rng.randf() < get_crit_chance()
				var dmg := roundf(get_atk() * (1.8 if is_crit else 1.0))
				target["hp"] = maxf(0.0, target["hp"] - dmg)
				target["hit_flash"] = 0.14
				events.append({"type": "hero_hit", "target_id": target["id"], "pos": target["pos"], "dmg": int(dmg), "crit": is_crit})
				if target["hp"] <= 0.0:
					target["state"] = "Death"
					total_kills += 1
					gold += int(target["gold"])
					exp += int(target["exp"])
					events.append({"type": "enemy_die", "target_id": target["id"], "gold": int(target["gold"]), "pos": target["pos"]})
					while exp >= get_exp_needed():
						exp -= get_exp_needed()
						level += 1
						hero_hp = get_max_hp()
						events.append({"type": "level_up", "level": level})

	# Enemy AI: move toward hero and attack
	for e in enemies:
		if e["hp"] <= 0.0:
			continue
		var d: float = e["pos"].distance_to(hero_pos)
		e["atk_cd"] = maxf(0.0, e["atk_cd"] - delta)
		if d > 1.55:
			var dir: Vector2 = (hero_pos - e["pos"]).normalized()
			e["pos"] += dir * float(e["speed"]) * 0.85 * delta
			e["state"] = "Run"
		else:
			if e["atk_cd"] <= 0.0:
				e["atk_cd"] = 1.35
				e["state"] = "Attack"
				hero_hp = maxf(0.0, hero_hp - float(e["atk"]))
				events.append({"type": "enemy_hit", "dmg": int(e["atk"]), "pos": hero_pos})

	# Hero defeat -> retry current stage (or previous safe stage) keeping gold & upgrades!
	if hero_hp <= 0.0:
		events.append({"type": "hero_defeat", "stage": stage})
		start_stage(maxi(1, stage - 1))

	return events

func calculate_offline_reward(away_seconds: int) -> int:
	var capped := mini(away_seconds, 3600 * 8)
	if capped < 10:
		return 0
	var gold_per_min := 12 + stage * 8
	return int(floor((float(capped) / 60.0) * gold_per_min))

func to_save_dict() -> Dictionary:
	return {
		"level": level,
		"exp": exp,
		"gold": gold,
		"stage": stage,
		"cleared_all": cleared_all,
		"lang": lang,
		"upgrade_levels": upgrade_levels.duplicate(true),
		"saved_unix": int(Time.get_unix_time_from_system()),
	}

func load_save_dict(d: Dictionary) -> int:
	if d.is_empty():
		return 0
	level = int(d.get("level", 1))
	exp = int(d.get("exp", 0))
	gold = int(d.get("gold", 0))
	stage = int(d.get("stage", 1))
	cleared_all = bool(d.get("cleared_all", false))
	lang = str(d.get("lang", "en"))
	if d.has("upgrade_levels") and typeof(d["upgrade_levels"]) == TYPE_DICTIONARY:
		for k in upgrade_levels:
			upgrade_levels[k] = int(d["upgrade_levels"].get(k, 0))
	var saved_unix := int(d.get("saved_unix", 0))
	var now_unix := int(Time.get_unix_time_from_system())
	var offline_gold := calculate_offline_reward(maxi(0, now_unix - saved_unix)) if saved_unix > 0 else 0
	gold += offline_gold
	start_stage(stage)
	return offline_gold
