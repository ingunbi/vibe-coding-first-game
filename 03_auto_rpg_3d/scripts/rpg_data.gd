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

func get_upgrade_def(uid: String) -> Dictionary:
	for u in upgrades:
		if u["id"] == uid:
			return u
	return {}
