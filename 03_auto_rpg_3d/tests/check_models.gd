extends SceneTree
# Run after --import. Append -- Attak to check a misspelled extra clip on the hero.
const KINDS = ["hero", "minion", "rogue", "warrior", "mage", "captain", "boss"]
const CLIPS = ["Idle", "Run", "Attack", "Hit", "Death", "Cast"]
var problems := 0
var clips_checked := 0

func fail(kind:String, detail:String) -> void:
	printerr("FAIL ", kind, " / ", detail)
	problems += 1

func require_clip(kind:String, player:AnimationPlayer, clip:String) -> void:
	if not player.has_animation(clip):
		fail(kind, "missing clip " + clip)
		return
	var anim := player.get_animation(clip)
	if anim.length <= 0.0 or anim.get_track_count() == 0:
		fail(kind, "empty clip " + clip)
		return
	clips_checked += 1

func inspect(kind:String) -> void:
	var file := "res://models/dawn_%s.glb" % kind
	if not ResourceLoader.exists(file):
		fail(kind, "missing resource " + file)
		return
	var scene := load(file) as PackedScene
	if scene == null:
		fail(kind, "not a PackedScene " + file)
		return
	var actor := scene.instantiate()
	if actor == null:
		fail(kind, "could not instantiate " + file)
		return
	var baseline := problems
	var bones := actor.find_children("*", "Skeleton3D", true, false)
	var players := actor.find_children("*", "AnimationPlayer", true, false)
	var bodies := actor.find_children("*", "MeshInstance3D", true, false)
	if bones.size() != 1:
		fail(kind, "expected one Skeleton3D")
	else:
		var rig := bones[0] as Skeleton3D
		if rig.get_bone_count() != 13 or rig.find_bone("head") == -1:
			fail(kind, "expected 13 bones including head")
	if players.size() != 1:
		fail(kind, "expected one AnimationPlayer")
	else:
		var player := players[0] as AnimationPlayer
		for clip in CLIPS:
			require_clip(kind, player, clip)
		for extra in OS.get_cmdline_user_args():
			if kind == "hero":
				require_clip(kind, player, extra)
	if bodies.size() != 1 or bodies[0].mesh == null:
		fail(kind, "expected one mesh")
	elif kind == "hero":
		var hero_mesh:Mesh = bodies[0].mesh
		for prefix in ["dawn_core", "dawn_edge"]:
			var found := false
			for i in hero_mesh.get_surface_count():
				var mat := hero_mesh.surface_get_material(i)
				if mat is StandardMaterial3D and mat.resource_name.begins_with(prefix):
					found = true
			if not found:
				fail(kind, "missing material " + prefix)
	actor.free()
	if baseline == problems:
		print("OK ", kind, " / 13 bones / 6 required clips")

func _initialize() -> void:
	for kind in KINDS:
		inspect(kind)
	print("models=", KINDS.size(), " clips=", clips_checked, " errors=", problems)
	quit(1 if problems else 0)