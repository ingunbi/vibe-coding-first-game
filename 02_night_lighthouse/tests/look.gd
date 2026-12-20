extends SceneTree

var root_game
var out: String
func _init():
	call_deferred("go")

func frame(label: String):
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label+".png"))
	print(label)

func go():
	if OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name()=="headless":
		printerr("Provide a screenshot directory after -- and run with a display.")
		quit(1)
		return
	out=OS.get_cmdline_user_args()[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		printerr("Cannot create directory")
		quit(1)
		return
	root_game=load("res://watch.tscn").instantiate()
	root_game.use_input=false
	root_game.audio.playback_enabled=false
	root.add_child(root_game)
	var s=root_game.sim
	await frame("title")
	root_game.turn_key(KEY_ENTER)
	await frame("start")
	s.p=s.camp
	s.camera=s.p.x-157
	s.message_t=0
	await frame("camp")
	root_game.turn_key(KEY_E)
	s.p=s.tower
	s.camera=s.limit-480
	root_game.turn_key(KEY_E)
	s.dial=0.4
	await frame("lens")
	root_game.turn_key(KEY_ESCAPE)
	await frame("pause")
	s.build(1)
	s.p=Vector2(283,202)
	s.t=0.34
	s.camera=126
	s.tick(0,0,false)
	await frame("sea")
	s.build(2)
	s.p=Vector2(1060,164)
	s.camera=918
	s.t=3.25
	s.tick(0,0,false)
	await frame("storm")
	s.camera=s.limit-480
	s.p=s.tower
	s.mode="clear"
	s.rescued=9
	s.rescued_here=3
	await frame("clear")
	root_game.action("next")
	await frame("finish")
	root_game.queue_free()
	await process_frame
	quit()