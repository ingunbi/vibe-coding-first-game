extends "res://tests/playthrough.gd"
## Replay the game's movement inputs and save PNGs. No record.cfg writes.
## Godot --path . --resolution 1440x810 --script res://tests/capture.gd -- <folder>
var game
var out: String
var saved := 0

func _initialize() -> void:
	call_deferred("go")

func shot(label: String) -> void:
	game.clock = run.t
	game.world.queue_redraw()
	game.ui.queue_redraw()
	for k in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var code := root.get_texture().get_image().save_png(out.path_join(label + ".png"))
	if code != OK:
		printerr("PNG failed ", label, " ", code)
		failed = true
	else:
		saved += 1
		print(label, "  x=", snappedf(run.p.x, .1), " fuel=", ceili(run.fuel),
			" sticks=", run.sticks, " t=", snappedf(run.elapsed, .01))

func focus_lens(index: int) -> void:
	walk_to(run.tower.x)
	run.interact()
	if not check(run.mode == "focus", "focus"): return
	for frame in 600:
		tick()
		if run.lock_cooldown <= 0 and absf(run.cursor() - run.target()) < 0.03:
			if run.locks == 0: await shot("lens" + str(index+1))
			run.interact()
		if run.mode == "clear": break
	tick()
	check(run.mode=="clear" and run.rescued_here==3,"three rescues and light")
	await shot("clear" + str(index+1))

func go() -> void:
	var args := OS.get_cmdline_user_args()
	out = ProjectSettings.globalize_path(args[0] if args.size() else "user://captures")
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		printerr("Cannot create ",out)
		quit(1)
		return
	print(out)
	game = load("res://watch.tscn").instantiate()
	game.use_input = false
	game.audio.playback_enabled = false
	game.sim = run
	root.add_child(game)
	game.set_process(false)
	game.best_time = 0
	game.best_birds = 0
	game.muted = false
	await shot("title")
	run.start()
	await shot("start")
	run.jump()
	for k in 22: tick(0.0,true)
	await shot("jump")
	run.jump()
	for k in 6: tick(0.0,true)
	await shot("double")
	rest(80)
	await shot("before_f")
	run.match_light()
	await shot("after_f")
	run.pause_toggle()
	await shot("pause")
	run.pause_toggle()
	for k in 3900:
		tick()
		if run.recover>0: break
	await shot("blackout")
	rest(45)
	await shot("return")
	run.start()
	var route := [
		[[[1,265,0],[8,302,1],[2,418,0],[3,532,0]],
		 [[9,706,1],[4,760,0],[5,860,0],[10,935,1],[6,1010,0],[7,1186,0]]],
		[[[10,202,1],[1,267,0],[2,382,0],[3,495,0],[11,525,1,90],[4,638,0]],
		 [[5,834,0],[6,979,0],[12,1036,1],[7,1139,0],[8,1254,1],[9,1388,0]]],
		[[[1,224,0],[12,271,1],[2,355,0],[3,483,0],[13,506,1],[4,606,0,70],[5,737,1]],
		 [[6,928,1],[7,1060,1],[14,1141,1],[8,1199,0],[9,1324,1,83],[10,1434,1],[11,1565,1,70]]]]
	for leg in 3:
		if leg>0: game.action("next")
		for hop in route[leg][0]:
			cross(hop)
			if failed: break
			if leg==0 and hop[0]==1: await shot("rock")
			if leg==0 and hop[0]==8: await shot("bird")
			if leg==0 and hop[0]==2: await shot("box")
			if leg==1 and hop[0]==3: await shot("lift")
			if leg==2 and hop[0]==3: await shot("storm")
		if failed: break
		walk_to(run.camp.x)
		if leg==0: await shot("camp")
		run.interact()
		if not check(run.camp_on,"camp"): break
		if leg==0: await shot("fire")
		for hop in route[leg][1]:
			cross(hop)
			if failed: break
		if failed: break
		await focus_lens(leg)
		if failed: break
	if not failed:
		check(run.rescued==9 and run.resets==0,"clean finish")
		game.best_time=run.elapsed
		game.best_birds=run.rescued
		game.action("next")
		await shot("finish")
		run.start()
		await shot("restart")
		run.build(1)
		for i in 300:
			tick()
			if run.spout(run.jets[0])<0: break
		await shot("warning")
		rest(85)
		await shot("jet")
	if not failed: print("PASS: saved ", saved, " PNGs")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)