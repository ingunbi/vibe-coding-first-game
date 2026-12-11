extends SceneTree

var _frames := 0
var _main: Node2D = null

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		# Sample mid-climb moment reading Note 2 with warm lantern glow
		_main.state.player_dist = 50.0
		_main.state.fuel = 68.0
		_main.state.matches = 3
		_main.state.interact()
		_main.queue_redraw()
	elif _frames == 4:
		var img := root.get_texture().get_image()
		var out_path := ProjectSettings.globalize_path("res://tests/preview_capture.png")
		img.save_png(out_path)
		print("[PASS] captured ", img.get_width(), "x", img.get_height(), " -> ", out_path)
		# Also capture victory (lit lighthouse) shot!
		_main.state.player_dist = 94.0
		_main.state.interact()
		_main.queue_redraw()
	elif _frames == 7:
		var img2 := root.get_texture().get_image()
		var out_path2 := ProjectSettings.globalize_path("res://tests/preview_lit.png")
		img2.save_png(out_path2)
		print("[PASS] captured ", img2.get_width(), "x", img2.get_height(), " -> ", out_path2)
		quit(0)
		return true
	return false
