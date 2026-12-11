class_name ModelCatalog
extends RefCounted

const MODELS := {
	"hero": "res://assets/models/hero.glb",
	"skeleton_minion": "res://assets/models/skeleton_minion.glb",
	"skeleton_warrior": "res://assets/models/skeleton_warrior.glb",
	"skeleton_rogue": "res://assets/models/skeleton_rogue.glb",
	"skeleton_mage": "res://assets/models/skeleton_mage.glb",
	"dungeon_props": "res://assets/models/dungeon_props.glb",
}

const REQUIRED_ANIMS := ["Idle", "Run", "Attack", "Hit", "Death", "Cast"]

const AUDIO := {
	"slash": "res://assets/audio/slash.wav",
	"hit": "res://assets/audio/hit.wav",
	"coin": "res://assets/audio/coin.wav",
	"levelup": "res://assets/audio/levelup.wav",
	"stage_clear": "res://assets/audio/stage_clear.wav",
}

static func find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null

static func verify_all() -> Array[String]:
	var errors: Array[String] = []
	if not FileAccess.file_exists("res://assets/LICENSES.md"):
		errors.append("Missing assets/LICENSES.md")
	for key in MODELS:
		var path: String = MODELS[key]
		if not FileAccess.file_exists(path):
			errors.append("Missing GLB model: " + path)
			continue
		if key != "dungeon_props":
			var packed := load(path) as PackedScene
			if packed == null:
				errors.append("Failed to load GLB PackedScene: " + path)
				continue
			var inst := packed.instantiate()
			var anim := find_animation_player(inst)
			if anim == null:
				errors.append("No AnimationPlayer inside " + key)
			else:
				var avail := anim.get_animation_list()
				for req in REQUIRED_ANIMS:
					if not (req in avail):
						errors.append("%s missing animation '%s'" % [key, req])
			inst.free()
	for key in AUDIO:
		if not FileAccess.file_exists(AUDIO[key]):
			errors.append("Missing audio: " + AUDIO[key])
	return errors
