extends SceneTree

func _init() -> void:
	_capture.call_deferred()

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Screenshots need a display. Run without --headless.")
		quit(1)
		return
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	# Follow the actual path so each pickup and checkpoint is reflected in the HUD.
	for distance in [50.0, 94.0]:
		for _metre in range(int(main.state.player_dist), int(distance)):
			main.state.step(1.0, 1.0 / LighthouseState.MOVE_SPEED)
		main.state.step(0.0, 0.0)
		var expected := "note" if distance == 50.0 else "beacon_lit"
		if main.state.interact() != expected:
			printerr("Unexpected result at ", distance, "m")
			quit(1)
			return
		main.queue_redraw()
		await RenderingServer.frame_post_draw
		var name := "preview_capture" if distance == 50.0 else "preview_lit"
		var path := ProjectSettings.globalize_path("res://tests/%s.png" % name)
		var img := root.get_texture().get_image()
		if img == null or img.save_png(path) != OK:
			printerr("Could not save ", path)
			quit(1)
			return
		print("[PASS] captured ", img.get_width(), "x", img.get_height(), " -> ", path)
	quit(0)
