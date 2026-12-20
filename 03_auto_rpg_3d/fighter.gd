extends Node3D

const HEIGHT_SCALE := {
	"hero": 0.90, "minion": 0.86, "rogue": 0.87, "warrior": 0.86,
	"mage": 0.77, "captain": 1.04, "boss": 1.03,
}
const BLADE_LIGHT := [Color("27dcff"), Color("27ffc4"), Color("cf88ff"), Color("ffb22b")]

var kind: String
var _player: AnimationPlayer
var _body: MeshInstance3D
var _gems: StandardMaterial3D
var _edge: StandardMaterial3D
var _flash: StandardMaterial3D
var _fade: Tween
var _dead := false

func setup(which: String) -> void:
	kind = which
	var scene := load("res://models/dawn_%s.glb" % kind) as PackedScene
	var model := scene.instantiate() as Node3D
	model.scale = Vector3.ONE * float(HEIGHT_SCALE[kind])
	add_child(model)
	_player = model.find_children("*", "AnimationPlayer", true, false)[0]
	_body = model.find_children("*", "MeshInstance3D", true, false)[0]
	_player.animation_finished.connect(_finished)
	for action in ["Idle", "Run"]:
		_player.get_animation(action).loop_mode = Animation.LOOP_LINEAR
	_flash = StandardMaterial3D.new()
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if kind == "hero":
		# Equipment belongs to this instance, even with a second hero in the title scene.
		for i in _body.mesh.get_surface_count():
			var mat := _body.mesh.surface_get_material(i)
			if mat.resource_name.begins_with("dawn_core"):
				_gems = mat.duplicate()
				_body.set_surface_override_material(i, _gems)
			elif mat.resource_name.begins_with("dawn_edge"):
				_edge = mat.duplicate()
				_body.set_surface_override_material(i, _edge)
		empower(0)
	animate("Idle")
	_player.advance(0.0)

func animate(action: String) -> void:
	if _dead:
		return
	if action == "Attack" and kind == "mage":
		action = "Cast"
	if action == "Death":
		_dead = true
	if action == "Idle" or action == "Run":
		if _player.is_playing() and _player.current_animation == action:
			return
		if action == "Idle" and _player.is_playing() and _player.current_animation in ["Hit", "Cast", "Attack"]:
			return
	var speed := 1.24 if action in ["Attack", "Cast", "Hit"] else 1.0
	_player.play(action, 0.085, speed)
	if action not in ["Idle", "Run"]:
		_player.seek(0.0, true)

func _finished(_action: StringName) -> void:
	if not _dead:
		_player.play("Idle", 0.12)

func hurt() -> void:
	if _fade:
		_fade.kill()
	_flash.albedo_color = Color(1.0, 0.68, 0.45, 0.92)
	_body.material_overlay = _flash
	_fade = create_tween()
	_fade.tween_property(_flash, "albedo_color:a", 0.0, 0.18)
	_fade.tween_callback(func(): _body.material_overlay = null)

func empower(rank: int) -> void:
	if kind != "hero":
		return
	var level := clampi(rank, 0, 3)
	var light: Color = BLADE_LIGHT[level]
	_gems.albedo_color = light
	_gems.emission_enabled = true
	_gems.emission = light
	_gems.emission_energy_multiplier = 1.05 + level * 0.42
	_edge.albedo_color = light.lerp(Color.WHITE, 0.52)
	_edge.emission_enabled = true
	_edge.emission = light
	_edge.emission_energy_multiplier = 0.48 + level * 0.27
