class_name ResourceCatalog
extends RefCounted

const PALETTE_PATH := "res://assets/palette.json"

const SPRITES := {
	"keeper": {"path": "res://assets/sprites/keeper_sheet.png", "size": Vector2i(64, 24)},
	"lighthouse": {"path": "res://assets/sprites/lighthouse_sheet.png", "size": Vector2i(96, 96)},
	"props": {"path": "res://assets/sprites/props_sheet.png", "size": Vector2i(64, 16)},
	"moon_waves": {"path": "res://assets/sprites/moon_waves.png", "size": Vector2i(64, 32)},
}

const AUDIO := {
	"step": "res://assets/audio/step.wav",
	"match": "res://assets/audio/match.wav",
	"note": "res://assets/audio/note.wav",
	"beacon_lit": "res://assets/audio/beacon_lit.wav",
}

static func load_palette() -> Dictionary:
	var txt := FileAccess.get_file_as_string(PALETTE_PATH)
	var parsed = JSON.parse_string(txt)
	var colors := {}
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("colors"):
		for k in parsed["colors"]:
			colors[k] = Color.html(parsed["colors"][k])
	return colors

static func verify_all() -> Array[String]:
	var errors: Array[String] = []
	if not FileAccess.file_exists(PALETTE_PATH):
		errors.append("Missing palette: " + PALETTE_PATH)
	if not FileAccess.file_exists("res://assets/LICENSES.md"):
		errors.append("Missing license ledger: res://assets/LICENSES.md")

	for key in SPRITES:
		var info: Dictionary = SPRITES[key]
		var path: String = info["path"]
		if not FileAccess.file_exists(path):
			errors.append("Missing sprite: " + path)
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null or img.get_size() != info["size"]:
			errors.append("Sprite size mismatch for %s: expected %s" % [key, str(info["size"])])

	for key in AUDIO:
		var path: String = AUDIO[key]
		if not FileAccess.file_exists(path):
			errors.append("Missing audio: " + path)

	return errors
