extends SceneTree
# Test game state and the actual action dispatcher together, with a private checkpoint.
var g
var s
var dest:String
var errors:=0
var slow:=false
func _init() -> void:call_deferred("start")
func check(ok:bool,desc:String) -> void:
	if not ok:
		printerr("FAIL ",desc)
		errors+=1
func press(key:Key) -> void:
	var ev:=InputEventKey.new()
	ev.physical_keycode=key
	ev.pressed=true
	g._unhandled_input(ev)
func frames(n:int) -> void:
	for k in n:await process_frame
	await RenderingServer.frame_post_draw
func shot(tag:String) -> void:
	await frames(3)
	check(root.get_texture().get_image().save_png(dest.path_join("run_"+tag+".png"))==OK,"capture "+tag)
func open_game(path:String) -> void:
	g=load("res://main.tscn").instantiate()
	g.save_path=path
	# Replays advance faster than wall time. Keep the live mixer for manual play.
	g.music.playback_enabled=false
	g.set_physics_process(false)
	root.add_child(g)
	g.set_process_unhandled_input(false)
	g.set_physics_process(false)
	s=g.sim
func start() -> void:
	if OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name()=="headless":
		printerr("Provide a screenshot directory after -- and run with a display.")
		quit(1)
		return
	dest=OS.get_cmdline_user_args()[0]
	if DirAccess.make_dir_recursive_absolute(dest)!=OK:
		printerr("Cannot create directory")
		quit(1)
		return
	var shield:=false
	var counter:=false
	var rage:=false
	var alert:=false
	var file:=dest.path_join("test_%d_%d.cfg"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
	open_game(file)
	await frames(6)
	await shot("title")
	check(g.hud.hit(Vector2(211,660))=="enter","start hit box")
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	check(s.mode=="pause","pause")
	press(KEY_ESCAPE)
	check(s.mode=="fight","resume")
	press(KEY_TAB)
	check(s.speed==2,"fast")
	press(KEY_TAB)
	await shot("opening")
	for floor_num in range(1,11):
		var next:=0.0
		var step:=0
		check(s.floor_num==floor_num and s.mode=="fight","floor %d"%floor_num)
		while s.mode=="fight" and step<7800:
			step+=1
			if s.active>=next and s.changing<=0:
				var warning=s.threat()
				if not warning.is_empty() and warning.timer<=0.42:press(KEY_SPACE)
				if s.chosen==-1:
					for e in s.enemies:
						if e.kind=="mage" and e.hp>0:
							if g.pick(g.screen(e.pos,1.1))==e.uid:
								s.select(e.uid)
								break
				if s.hp<s.maxhp()*0.55 and s.food>0:press(KEY_E)
				if s.q_cd<=0:press(KEY_Q)
				next=s.active+0.1
			g._physics_process(1.0/60)
			if not slow and g.tempo<1.0:
				slow=true
				await shot("practice")
			if floor_num in [2,3,4,5,8,10] and step==1:await shot("floor"+str(floor_num))
			if floor_num==1 and step==7:await shot("slash")
			if floor_num==1 and s.block>0.80 and s.parries==0 and not shield:
				shield=true
				await shot("guard")
			if floor_num==1 and s.parries>0 and not counter:
				counter=true
				await shot("parry")
			if floor_num==10 and s.enraged and not rage:
				rage=true
				await shot("rage")
			if floor_num==8 and not s.threat().is_empty() and not alert:
				alert=true
				await shot("alert")
			if floor_num==10 and step==24:await shot("king")
			if floor_num==8 and step==45:await shot("mobs")
			if step%50==0:await process_frame
		print("floor ",s.floor_num," ",s.mode,"  hp ",s.hp,"  time ",s.time,"  parries ",s.parries)
		if s.mode=="reward":
			await frames(2)
			check(g.hud.hit(Vector2(300,400))=="gift0","choice hit area")
			check(g.hud.hit(Vector2(620,707))=="buy0","buy hit area")
			if s.floor_num==1:await shot("blessing")
			if s.gold>=s.price(0):press(KEY_Z)
			if floor_num==1:
				await shot("bought")
				check(s.blade==1 and s.gold==8,"shop purchase")
				await g.wind_down()
				g.queue_free()
				await frames(2)
				open_game(file)
				await shot("continue")
				press(KEY_ENTER)
				check(s.mode=="reward" and s.gold==8 and s.blade==1 and s.kills==2,"reload reward after purchase")
			press(KEY_1)
			if floor_num==3:
				check(DirAccess.copy_absolute(file,dest.path_join("floor4-copy.cfg"))==OK,"save copy")
			if floor_num==4:
				check(DirAccess.copy_absolute(file,dest.path_join("floor5-copy.cfg"))==OK,"save copy")
				var gp=s.gold
				press(KEY_ESCAPE)
				g.perform("title")
				press(KEY_ENTER)
				check(s.mode=="fight" and s.floor_num==5 and s.gold==gp,"reload floor")
		elif s.mode!="win":break
	check(slow and s.parries>0,"tutorial")
	check(s.mode=="win" and s.floor_num==10 and s.enraged,"kill enraged king")
	check(g.saved.is_empty() and g.best>0,"clear checkpoint on win")
	await shot("dawn")
	press(KEY_ENTER)
	await shot("unlocked")
	g.perform("hard")
	check(s.hard and s.floor_num==1,"challenge mode")
	print("integration errors ",errors)
	await g.wind_down()
	quit(1 if errors>0 else 0)