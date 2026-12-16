class_name RpgData
extends RefCounted

var monsters: Dictionary = {}
var upgrades: Array = []
var weapon_names_ko: Array = []
var weapon_names_en: Array = []
var stages: Array = []

func _init() -> void:
	load_all()

func load_all() -> void:
	var m_json = JSON.parse_string(FileAccess.get_file_as_string("res://data/monsters.json"))
	if typeof(m_json) == TYPE_DICTIONARY:
		monsters = m_json.get("monsters", {})

	var u_json = JSON.parse_string(FileAccess.get_file_as_string("res://data/upgrades.json"))
	if typeof(u_json) == TYPE_DICTIONARY:
		upgrades = u_json.get("upgrades", [])
		weapon_names_ko = u_json.get("weapon_names_ko", [])
		weapon_names_en = u_json.get("weapon_names_en", [])

	var s_json = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json"))
	if typeof(s_json) == TYPE_DICTIONARY:
		stages = s_json.get("stages", [])

# Check the values needed by the combat loop and both HUD languages before starting.
func validation_error() -> String:
	if monsters.is_empty():
		return "monsters.json: missing monsters"
	for key in monsters:
		var m = monsters[key]
		if not m is Dictionary or not m.has_all(["hp", "atk", "speed", "gold", "exp", "model"]):
			return "monsters.json: incomplete monster " + str(key)
		if not ModelCatalog.MODELS.has(m["model"]):
			return "monsters.json: unknown model for " + str(key)
	if stages.is_empty():
		return "stages.json: missing stages"
	for s in stages:
		if not s is Dictionary or not s.has_all(["name_en", "name_ko", "spawns", "mult"]):
			return "stages.json: check name_en, name_ko, spawns and mult"
		if not s["spawns"] is Array or s["spawns"].is_empty():
			return "stages.json: empty spawns"
		for key in s["spawns"]:
			if not monsters.has(key):
				return "stages.json: unknown monster " + str(key)
	var ids := {}
	for u in upgrades:
		if not u is Dictionary or not u.has_all(["id", "name_en", "name_ko", "growth", "base_cost", "max_level"]):
			return "upgrades.json: check id, name_en, name_ko, growth, base_cost and max_level"
		ids[u["id"]] = true
	if not ids.has_all(["atk", "hp", "spd", "crit", "weapon"]):
		return "upgrades.json: missing upgrade id"
	if weapon_names_ko.size() != 6 or weapon_names_en.size() != 6:
		return "upgrades.json: check weapon_names_en and weapon_names_ko"
	return ""

func get_upgrade_def(uid: String) -> Dictionary:
	for u in upgrades:
		if u["id"] == uid:
			return u
	return {}
